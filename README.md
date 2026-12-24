# Sofra

Pick the dishes and the time you want to eat. Sofra works out when to start each one, then runs the stove with you. Flutter and Supabase.

[![Watch the promo](media/preview.webp)](media/promo.mp4)

[Watch the full promo, with sound](media/promo.mp4)

![Sofra](media/cover.png)

## Why it exists

Recipe apps handle one dish at a time. The hard part of a family lunch is four dishes, four burners and two hands, all finishing together. Sofra plans the meal backwards from the moment you sit down.

## What's in it

- A table you fill with dishes. The plan underneath redraws as you add one, move lunch, or change how many are coming.
- A planner that knows which steps need your hands, which need a burner, and which can wait. It never asks you to do two things at once.
- Turn a plate to change how many it feeds. The quantities follow.
- Cooking mode: four burners seen from above with flames, a countdown on each pot, knobs you can turn, and one next step at a time.
- When everything is ready the lids go on, and you take the pots to the table.

## Running it

```
flutter pub get
flutter run
```

That starts the demo build: the app keeps its data in memory and needs no account or keys.

To put a real backend behind it, create a Supabase project, run `supabase/migrations` and then `supabase/seed.sql` against it, and pass the project's address and publishable key:

```
flutter run \
  --dart-define=SUPABASE_URL=https://your-project.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=your-key
```

`lib/main.dart` picks the repository. Both sides implement the same interface, so no screen knows which one it is talking to.

In cooking mode, hold "Hold to skip" to run the clock fast.

## The planner

`lib/plan/planner.dart` is plain Dart with no Flutter widgets in it. It schedules every step back from serving time under two limits, one cook and four burners, and slides hands-on steps earlier until none overlap. `test/planner_test.dart` checks those rules.

## Tests

```
flutter test test
cd supabase/tests && npm install && npm test
```

The SQL tests run the real migration on PGlite, so they need no server.

## Good to know

- Timers run while the app is open. There are no background notifications yet.
- The Supabase side is covered by the SQL tests. It has not been run against a hosted project.

`film/` holds the scripts that recorded the promo from the real app, frame by frame. The typeface is Gabarito, under the Open Font License.
