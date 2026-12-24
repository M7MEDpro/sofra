import { test, before } from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync, readdirSync } from 'node:fs'
import { PGlite } from '@electric-sql/pglite'

const here = (p) => new URL(p, import.meta.url)
const [cook, guest] = [1, 2].map((n) => `00000000-0000-0000-0000-00000000000${n}`)

let db
const as = (uid, sql, params) =>
  db.transaction(async (tx) => {
    await tx.query(`select set_config('request.uid', $1, true)`, [uid ?? ''])
    await tx.exec(`set local role ${uid ? 'authenticated' : 'anon'}`)
    return (await tx.query(sql, params)).rows
  })
const fails = (p, code) => assert.rejects(p, (e) => (assert.match(e.message, new RegExp(code)), true))
const save = (uid, dishes, id = null, people = 6) =>
  as(uid, `select save_meal($1, 'Friday lunch', $2, now() + interval '1 hour', $3) as id`, [id, people, dishes])
    .then((r) => r[0].id)
const onTable = (uid, id) =>
  as(uid, 'select dish_id from meal_dishes where meal_id = $1 order by position', [id]).then((r) => r.map((x) => x.dish_id))

before(async () => {
  db = new PGlite()
  await db.exec(readFileSync(here('auth_stub.sql'), 'utf8'))
  for (const f of readdirSync(here('../migrations')).sort())
    await db.exec(readFileSync(here(`../migrations/${f}`), 'utf8'))
  await db.exec(readFileSync(here('../seed.sql'), 'utf8'))
  for (const u of [cook, guest]) await db.query('insert into auth.users values ($1)', [u])
})

test('every seeded dish has steps and ingredients', async () => {
  const rows = await as(cook, `select id from dishes d
    where not exists (select 1 from dish_steps where dish_id = d.id)
       or not exists (select 1 from dish_ingredients where dish_id = d.id)`)
  assert.deepEqual(rows, [])
})

test('saving again replaces the table and keeps the order', async () => {
  const id = await save(cook, ['rice', 'bamia', 'salad'])
  assert.deepEqual(await onTable(cook, id), ['rice', 'bamia', 'salad'])
  assert.equal(await save(cook, ['salad', 'rice'], id), id)
  assert.deepEqual(await onTable(cook, id), ['salad', 'rice'])
})

test('a refused save leaves the old table standing', async () => {
  const id = await save(cook, ['rice', 'bamia'])
  await fails(save(cook, ['rice', 'nothing'], id), 'foreign key')
  await fails(save(cook, ['rice', 'rice'], id), 'duplicate key')
  await fails(save(cook, ['rice'], id, 0), 'check constraint')
  assert.deepEqual(await onTable(cook, id), ['rice', 'bamia'])
})

test('four burners, five plates', async () => {
  await save(cook, ['molokhia', 'rice', 'bamia', 'kofta', 'salad'])
  await fails(save(cook, ['molokhia', 'rice', 'bamia', 'kofta', 'lentil']), 'burners_taken')
  await fails(save(cook, ['molokhia', 'rice', 'bamia', 'kofta', 'salad', 'lentil']), 'table_full')
})

test('nobody sees or touches another cook\'s meal', async () => {
  const id = await save(cook, ['rice'])
  assert.deepEqual(await as(guest, 'select id from meals'), [])
  assert.deepEqual(await onTable(guest, id), [])
  await fails(save(guest, ['bamia'], id), 'meal_missing')
  await fails(as(guest, `insert into meal_dishes values ($1, 'bamia', 9)`, [id]), 'row-level security')
  await fails(as(null, 'select * from dishes'), 'permission denied')
  await fails(save(null, ['rice']), 'permission denied')
})

test('the cookbook is read-only and a served meal is closed', async () => {
  await fails(as(cook, `delete from dishes where id = 'rice'`), 'permission denied')
  const id = await save(cook, ['rice'])
  await as(cook, 'update meals set served_at = now() where id = $1', [id])
  await fails(save(cook, ['bamia'], id), 'meal_missing')
})
