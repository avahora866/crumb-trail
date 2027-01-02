# Daily meal plan notification: design

Status: approved 2026-12-31, to build in the same session.

**Intent:** know what to make and eat each day without opening the app.

**Behaviour**
- One notification per day with something planned, at 8:00 by default. Title: the
  weekday and what to make. Body: each make with its servings and what it is for,
  then each meal. Ticked makes are not listed as something to make.
- Settings: a "Daily meal plan" switch (on by default) and a time.
- Permission is asked for when a plan is first applied or the switch is turned on.
  Settings says so when notifications are not allowed.
- Normal sound, in its own channel, separate from cooking timers.
- Tapping opens the Schedule on today.
- Every change to the schedule or settings replaces the upcoming notifications.
- Nothing on empty days or with no plan.

**Non-goals:** separate reminders per meal, evening-before reminders, buttons on the
notification.

**Approaches**
1. **Hand the phone a notification for each day already laid out (picked).** Uses the
   scheduling cooking timers already use; survives restarts and app updates.
2. Wake the app each morning to write it. Android can delay or block that.

**Limit:** if the app is not opened for about four weeks, a repeating plan runs out of
laid-out days and notifications stop until it is opened. Opening the app (not only the
Meal plan screen) lays out more.

**Build order:** wording and day selection (pure, tested) → settings → shared
notification plugin set-up and scheduling → app-level sync, permission and tap →
Settings rows → README.
