# Timetable and class reminders

Students pick their programme and group from the official UniMAP timetable,
see their classes, edit them, and get optional reminders. Everything runs on
the device: no accounts, no network, no analytics.

## How the pieces fit

```
FET *_subgroups.xml ──tool/timetable/convert_fet.py──▶ assets/timetable/*.json
                                                            │ (bundled in the app)
        timetable_providers ◀── timetable_catalogue ◀───────┘
               │
               ├─ selection (group)  ┐
               └─ official classes   ├─▶ effectiveClassesProvider ─▶ screens
        timetable_overrides_provider ┘   (official + the person's edits)
                                                   │
        reminder_providers ── reminder_planner ◀───┘  (pure: what to remind)
                    │
        reminder_scheduler (pure: make notifications match the plan)
                    │
        reminder_service ──▶ flutter_local_notifications
```

Logic that can be tested without Flutter is kept free of Flutter imports:
`data/timetable_models.dart`, `timetable_schedule.dart`, `timetable_overrides.dart`,
`reminder_planner.dart`, `reminder_scheduler.dart`.

## Shared building blocks

The screens reuse widgets that live in `core/` and are shared with the rest of
the app. Reuse them for new screens instead of writing look-alikes, and keep
features from importing each other's widgets.

| Need | Use |
| --- | --- |
| A row of one-of-several filters | `core/widgets/pill_bar.dart` (`PillBar`, also the transit zones) |
| "Choose one" from a short list | `SelectorRow` (`core/widgets/selector_row.dart`) opening `showOptionSheet` (`core/widgets/glass/option_sheet.dart`, also the language picker) |
| Grouped settings-style rows | `GroupedCard`, `SettingsSection`, `RowDivider`, `RowIconBadge` (`core/widgets/grouped_rows.dart`) |
| Confirm dialog | the glass dialogs in `core/widgets/glass/glass_overlays.dart` |
| Send the person to the phone's settings (blocked permission) | `openAppSystemSettings` (`core/utils/app_settings.dart`) |
| Clock times | `shared/campus/time_format.dart` (follows the phone's 12/24-hour setting) |

## Updating the data for a new semester

1. Get the `*_subgroups.xml` exports.
2. Regenerate (this replaces the folder, so list every semester to keep):

   ```bash
   python3 tool/timetable/convert_fet.py \
     --semester 2027-28-s1-bachelor "Bachelor, Semester 1" bachelor.xml \
     --semester 2027-28-s2-diploma  "Diploma, Semester 2"  diploma.xml
   python3 -m unittest discover -s tool/timetable
   ```
3. Later, `convert_fet.py --check ...` with the same arguments confirms the
   bundled JSON still matches an XML. `index.json` records each source's
   SHA-256, because the XML itself carries no date or version.
4. Release the app. A saved group that is missing from the new data makes the
   app ask the person to choose again. If an update removes a class the person
   had edited or removed, the timetable says how many of their changes no
   longer match and offers to discard them; nothing is dropped silently.

The converter stops with a list of problems on any unexpected shape. It never
reads lecturer names.

## Data rules worth keeping

- **Class identity** is `subject|weekday|start`. Never use FET's activity id
  (renumbered every export) or the derived `kind` (a heuristic that may be
  refined). The person's edits attach to this key.
- **Group ids** ignore the size in names like `Y1G1 (25)`, which changes between
  exports. Two groups that share a name keep their sizes (`Y2G2 (20)` and
  `(30)` are different groups).
- **JSON is additive.** Readers ignore unknown fields; a breaking change raises
  `schema` in `timetable_models.dart` and the converter together.
- **All times are campus time** (UTC+8, no daylight saving). Code passes campus
  wall-clock values as UTC-typed `DateTime`s so the phone's timezone cannot
  shift them.

## The person's changes

Edits, removed classes and added classes are stored apart from the official
data (`timetable_edits`), keyed by the chosen group's `selectionId`
(`semester|programme|group`).

- **Drift.** An edit remembers the official values it was made against (the
  optional `base` field, added without a version bump). If a later official
  update changes one of those fields, the day view says so and offers "Keep
  mine" or "Use official". Edits saved before `base` existed are never
  reported.
- **My changes** (`my_changes_screen.dart`) lists every edited class next to
  its official version, the removed classes (with Restore) and the added
  ones (with Remove and Undo), and holds "Reset all changes". The pure
  comparison is `summarizeChanges` in `timetable_overrides.dart`. Tiles in the
  day view carry an icon and a spoken "Edited" or "Added by you".
- **Choosing another group deletes the edits and removals**, because they
  describe the old group's classes. The classes the person added are their own
  work and stay (`TimetableOverrides.forSelection`). The picker asks first
  when there is something to lose, and deletes before saving the new group
  (`discardForSelection`), so old changes cannot come back. Added classes have
  no dates, so they keep reminding every week until removed; the My changes
  screen lists them for that. Reset all changes removes them too.
- **A different semester asks about the added classes.** The picker compares
  the new choice's semester id with the saved selection's (`switchImpact`);
  the saved selection is also what is left when an app update drops the old
  semester from the bundled data. When the semester differs and classes were
  added, the confirmation shows a "Keep the classes I added" checkbox, ticked
  by default; with edits to delete, it is the same dialog. Choosing another
  group in the same semester asks nothing about them.
- Anything that stores more must be covered by Reset app data.

## Colour

Text in the accent blue uses `ColorScheme.primaryText` (`core/theme/accent_text.dart`),
not `primary`: on the dark surfaces plain `primary` is 3.6:1 to 4.0:1, under
the 4.5:1 that text needs. Icons and borders keep `primary` (3:1 is enough).
`test/core/accent_text_test.dart` checks the ratios.

## Reminders

- Scheduled for the next 21 days as one-off local notifications; rebuilt when
  the app starts or resumes and after any change to the group, edits, settings
  or language. Android also restores them after a reboot.
- Android keeps up to 200; iOS keeps 64, so 56 are used, nearest first.
- A "reopen the app" notice sits at the end of the window (or the morning after
  a pause ends), so reminders cannot silently run out.
- **Timing.** Inexact alarms arrived 5 to 40 minutes late on a Samsung phone,
  which makes a "15 minutes before" reminder useless. So reminders use exact
  alarms (`exactAllowWhileIdle`) whenever Android allows it, and inexact ones
  otherwise. The manifest declares `SCHEDULE_EXACT_ALARM`, which the person
  grants under "Alarms & reminders"; the settings screen asks for it when it
  is missing. Do not switch to `USE_EXACT_ALARM`: Play limits it to alarm
  clock and calendar apps. Whether exact timing was available is part of the
  scheduling signature, so reminders are set again when it changes.
- Exact alarms still do not survive a phone that kills or "sleeps" the app, so
  the help card tells people to set battery use to Unrestricted.
- Declaring `SCHEDULE_EXACT_ALARM` needs the Play Console exact alarm
  declaration (see `docs/store-readiness.md`). The bus widget's minute tick
  uses the same access.
- Every reminder carries the payload `timetable`. Tapping one opens the
  timetable (`openTimetable`), unless it is already on top. A tap while the app
  runs arrives through `onDidReceiveNotificationResponse`; the tap that started
  the app is read once at start-up (`getNotificationAppLaunchDetails`). Both
  bump `timetableOpenRequestProvider`, and the app shell acts on it only once
  the app itself is showing, so first run and re-consent are never skipped.
- Permission is requested only when the person turns reminders on.
- "Pause reminders" skips classes through a chosen date. It stands in for a
  semester calendar (holidays, exam weeks), which the XML does not contain.

## Calendar export

The timetable screen's share button asks "Repeat until" (a date picker,
about 14 weeks ahead to start) and shares a `.ics` file through the system share
sheet (`share_plus`, MIME `text/calendar`). The timetable has no semester
dates, so the person picks the end. `buildTimetableCalendar` writes weekly
events with one stable UID per class, so importing a newer file updates the
older events; the repeat ends with `UNTIL` as the end of that campus day in UTC.
Classes with no occurrence by then are left out.

## Not built yet

Week grid, per-class reminder times, quiet hours, room-to-map links, a
next-class home widget, and a "start blank" timetable with no official group.

## Testing

Runs in CI (`.github/workflows/timetable-data.yml`): converter tests and
validation of the bundled JSON.

Runs with `flutter test`:

- `test/features/timetable/`: models, schedule, edits, planner and scheduler
  (plain Dart), plus accessibility checks of the pill bar and class tile in
  both themes.
- `test/core/option_sheet_test.dart`: the shared choice sheet (selection,
  dismissal, radio semantics, 200% text) and the sheet's colour contrast.
- `test/core/glass_card_focus_test.dart`: keyboard focus on cards.
- `test/settings/app_data_reset_test.dart`: reset wipes timetable data.

Not automated, check on a real device before a release:

- Tap a reminder with the app closed, in the background and open on another
  screen: each opens the timetable once (Android and iOS).
- Share the calendar file and open it in Google Calendar and Apple Calendar:
  right days, times and end date, no duplicates on a second import.

- Turn reminders on: the permission prompt appears once, and a test class
  reminder arrives at the chosen lead time on Android and iOS.
- Deny the permission, then use the button that opens the phone's settings.
- Edit a class, then confirm its reminder moves; pause and resume.
- Restart the phone; Android reminders should still fire.
- TalkBack or VoiceOver: each class card is read once, with its time and room.
- Dark and light themes, and a 12-hour and 24-hour clock.
- Reset app data cancels pending reminders.
