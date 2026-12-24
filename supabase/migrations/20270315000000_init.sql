-- Dishes are shared and read-only. Meals belong to whoever is cooking them.

create table dishes (
  id text primary key check (id ~ '^[a-z][a-z0-9-]*$'),
  position int not null unique,
  name text not null,
  blurb text not null,
  tint text not null check (tint ~ '^[0-9A-F]{6}$')
);

create table dish_steps (
  dish_id text not null references dishes on delete cascade,
  position int not null,
  text text not null,
  minutes int not null check (minutes > 0),
  hands boolean not null default false,
  fire boolean not null default false,
  primary key (dish_id, position)
);

create table dish_ingredients (
  dish_id text not null references dishes on delete cascade,
  position int not null,
  name text not null,
  per_person numeric not null check (per_person > 0),
  unit text not null default '',
  primary key (dish_id, position)
);

create table meals (
  id uuid primary key default gen_random_uuid(),
  cook_id uuid not null default auth.uid() references auth.users on delete cascade,
  name text not null check (length(trim(name)) between 1 and 60),
  people int not null check (people between 1 and 12),
  serve_at timestamptz not null,
  served_at timestamptz,
  created_at timestamptz not null default now()
);
create index on meals (cook_id, served_at desc);

create table meal_dishes (
  meal_id uuid not null references meals on delete cascade,
  dish_id text not null references dishes,
  position int not null,
  primary key (meal_id, dish_id),
  unique (meal_id, position)
);
create index on meal_dishes (dish_id);

alter table dishes enable row level security;
alter table dish_steps enable row level security;
alter table dish_ingredients enable row level security;
alter table meals enable row level security;
alter table meal_dishes enable row level security;

create policy "anyone cooking can read dishes" on dishes for select to authenticated using (true);
create policy "anyone cooking can read steps" on dish_steps for select to authenticated using (true);
create policy "anyone cooking can read ingredients" on dish_ingredients for select to authenticated using (true);

create policy "your own meals" on meals for all to authenticated
  using (cook_id = (select auth.uid())) with check (cook_id = (select auth.uid()));
create policy "dishes on your own meals" on meal_dishes for all to authenticated
  using (exists (select 1 from meals m where m.id = meal_id and m.cook_id = (select auth.uid())))
  with check (exists (select 1 from meals m where m.id = meal_id and m.cook_id = (select auth.uid())));

revoke all on dishes, dish_steps, dish_ingredients, meals, meal_dishes from anon, authenticated;
grant select on dishes, dish_steps, dish_ingredients to authenticated;
grant select, insert, update, delete on meals, meal_dishes to authenticated;

-- Saves the meal and what's on the table in one go, so a dropped connection
-- never leaves half a menu behind. Runs as the caller: RLS still applies.
create function save_meal(
  p_id uuid, p_name text, p_people int, p_serve_at timestamptz, p_dishes text[]
) returns uuid
language plpgsql security invoker set search_path = public as $$
declare v_id uuid := p_id;
begin
  if cardinality(p_dishes) > 5 then raise exception 'table_full'; end if;
  if (select count(distinct dish_id) from dish_steps where fire and dish_id = any (p_dishes)) > 4 then
    raise exception 'burners_taken';
  end if;

  if v_id is null then
    insert into meals (name, people, serve_at) values (trim(p_name), p_people, p_serve_at)
    returning id into v_id;
  else
    update meals set name = trim(p_name), people = p_people, serve_at = p_serve_at
    where id = v_id and served_at is null;
    if not found then raise exception 'meal_missing'; end if;
    delete from meal_dishes where meal_id = v_id;
  end if;

  insert into meal_dishes (meal_id, dish_id, position)
  select v_id, d, i from unnest(p_dishes) with ordinality as t (d, i);
  return v_id;
end $$;

revoke execute on function save_meal from public, anon;
grant execute on function save_meal to authenticated;
