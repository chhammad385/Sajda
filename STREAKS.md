# Daily consistency streaks

Home shows seven independent current/best counters: Fajr, Dhuhr, Asr,
Maghrib, Isha, Quran, and all five prayers completed on the same day.
Prayer records must be marked prayed; lateness does not disqualify them.
Quran requires a completed recitation record. Future records are ignored.
An unfinished today retains yesterday's streak until midnight in the configured
timezone. Missing dates break consecutive recorded days; this does not assert
that an unrecorded prayer was missed. Editing historical records recalculates
current and best streaks. Milestones appear at 3, 7 and 30 completed days.

Counters are derived from the account's SQLite records, not separately uploaded.
Firebase downloads invalidate those records and recalculate streaks and reminders.
This avoids diverging counters or duplicate counts during offline replay.
The reminder preference remains device-local, like notification permissions.

Enable Streak reminders on Home and grant Android notification permission.
For an active, unfinished streak, schedule a one-shot reminder at 23:30 before
the daily midnight deadline. If today is complete, schedule tomorrow instead.
No reminder is scheduled for a zero streak, past reminder time, or hypothetical
completion beyond tomorrow. New records extend the schedule; clearing, importing,
remote changes and account sign-out refresh/cancel it. These are daily consistency
reminders, not religious rulings on prayer-time deadlines.

Android handles the scheduled alarms after app closure and while locked.
Exact-alarms permission allows precise delivery; otherwise timing is best effort.
Force-stop, blocked notification channels and vendor battery policies can prevent
delivery. Data changed on another device cannot cancel this phone's pending
reminder until this phone receives the sync; reminder copy is conditional.

Tests cover gaps, future dates, corrections, leap dates, all-five qualification,
late prayers, Quran completion, reminder rollover and daylight-saving transitions.
Real-device locked-screen delivery and live two-device sync need device testing.
