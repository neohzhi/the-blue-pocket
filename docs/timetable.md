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
- **Switching asks about the added classes.** Choosing a different group or
  semester than the one the saved changes belong to (`switchImpact`) shows a
  "Keep my added classes (N)" checkbox, ticked by default, when any were added;
  with edits to delete, it is the same dialog with the deletion line added.
- **Start blank** is for a student whose group is not in the data: a timetable
  with no official group, where every class is one the person added. It is the
  choice `kBlankSelection` (`blank|blank|blank`), so it saves, shares and
  imports like any other and nothing about the storage changed. Its official
  group, `kBlankGroup`, is empty and needs no bundled data, so it works even if
  the index cannot be read. Because nothing is official, the screen drops the
  "based on the official timetable" notice, the "Added by you" marks and the
  My changes entry, and an empty one shows a prompt to add the first class.
  It is offered on the picker's first step (also when the data fails to load,
  and when a programme search finds nothing) and next to Import when nothing is
  chosen. `chooseTimetable` is the one place a choice is made, so going to or
  from blank asks the same questions as any switch. Importing a blank file
  needs no group lookup, but refuses one that edits or removes official
  classes. Builds without this feature report such a file as an unknown group.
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
  bump `timetableOpenRequestProvider`, and `TimetableOpenRequestHandler` acts on
  it only once the app itself is showing, so first run and re-consent are never
  skipped.
- Riverpod 3 pauses what a widget `watch`es while another screen covers it, and
  a provider nobody active listens to stops running its own `ref.listen`s. The
  shell is covered whenever the person is in the timetable or Settings, so it
  holds `reminderSyncProvider` and `widgetSyncProvider` with `listenManual`
  (never paused), and both handlers above listen the same way. A new
  side-effect provider, or a handler that must act while a screen is open,
  needs the same.
- Permission is requested only when the person turns reminders on.
- "Pause reminders" skips classes through a chosen date. It stands in for a
  semester calendar (holidays, exam weeks), which the XML does not contain.

## Sharing a timetable between students

The timetable screen's bar has two buttons, each opening the shared option
sheet (text rows with a one-line explanation, no icons):

- **Share** (share icon): everything that sends the timetable out. *Send to a
  friend*, *Add to calendar* and *Save a copy*.
- **More** (⋮): bringing one in, and settings. *Class reminders*, *Import
  timetable* and *Change group*.

With no group chosen yet, the setup screen offers **Import timetable** under
"Choose group".

- **Send to a friend** sends `blue-pocket-timetable.json` through the system share sheet
  (`share_plus`): the chosen official group plus the person's changes to it
  (edits, removed classes, added classes). Nothing about the person is in it.
  Format and checks: `timetable_share.dart`; marker `app`/`kind`, version `v`
  (a newer file is refused, never misread).
- **Save a copy** writes the same file where the person chooses
  (`file_picker`'s `saveFile`: the system "create document" dialog on Android,
  "Save to Files" on iOS), because many Android share sheets have no save entry.
- **Import** (`file_selector`, any file type) reads the file, checks it, and
  shows the group, semester and counts in a confirmation. Confirming replaces
  the current timetable and every change to it. The group and its changes are
  set in the same turn (`replaceTimetable`), so no screen or reminder ever sees
  half of it, and the old changes cannot come back. If the app is killed between
  the two disk writes, the next start has the old group and changes that belong
  to another group, which the app already ignores (added classes aside). It never changes
  anything unless every check passes:
  - at most 256 KB, valid UTF-8, JSON, our marker, a version this app knows;
  - the semester, programme and group exist in this app's data (otherwise
    "update the app");
  - strict limits on counts, text lengths, weekdays and times; added classes
    must carry the added-class key prefix, so a file cannot collide with an
    official class; edit keys cannot look like added ones;
  - after applying the changes to the official group, every class must still
    be showable (an edit that sets only an end time before the start is
    refused).
- **Add to calendar** is separate: it builds a `.ics` file (MIME `text/calendar`)
  for a calendar app. Android writes it to the app cache and opens it straight
  in the calendar app (`open_file`); if no app takes it, the person saves it
  with the system file dialog. iOS uses the share sheet (`share_plus`), which
  lists Calendar. Each class repeats weekly from its next occurrence with no
  end, so it is right whenever a student joins or adds a class; the person ends
  the series, or skips a break week, in their calendar app.
  `buildTimetableCalendar` keeps one stable UID per class, so importing a newer
  file updates the older events.

- **Open with Blue Pocket**: tapping a shared timetable file in a chat app or
  Files offers the app for JSON files, then runs the same Import checks and
  confirmation. Nothing changes unless the person confirms.
  - Android: a `content://` + `application/json` VIEW filter, not BROWSABLE, so
    web pages cannot start the app. `MainActivity` is `singleTask`, so the file
    reaches the running app instead of starting a second copy.
    `SharedTimetableChannel.kt` reads it off the main thread, once per intent
    (Recents and restarts are ignored, as are the app's own providers).
  - iOS: a `public.json` document type at Alternate rank.
    `SharedTimetablePlugin.swift` is a scene-lifecycle delegate (cold start and
    already running); it reads the file off the main thread and removes the
    Inbox copy iOS made, never the person's own file.
  - Both cap the read one byte over 256 KB, so Dart can say "too big", and send
    empty bytes for a file they could not read, which Dart reports as a failed
    read.
  - `IncomingTimetableFileHandler` wraps the app shell, so a file waits through
    first run and re-consent. It listens with `listenManual`: a widget that
    `watch`es a provider stops hearing it while another screen covers it, which
    left the confirmation hidden until the person pressed back. It opens the
    timetable and handles one file at a time: a newer file waits for the open
    confirmation to close, and if several arrive first the newest is used.
  - The app is offered for any JSON file; one that is not a timetable gets "not
    a Blue Pocket timetable".

## Not built yet

Week grid, per-class reminder times, quiet hours, room-to-map links, and a
next-class home widget.

## Testing

Runs in CI (`.github/workflows/timetable-data.yml`): converter tests and
validation of the bundled JSON.

Runs with `flutter test`:

- `test/features/timetable/`: models, schedule, edits, planner and scheduler
  (plain Dart), plus accessibility checks of the pill bar and class tile in
  both themes.
- `test/features/timetable/timetable_blank_test.dart`: the blank choice (no
  bundled data needed, sharing, picker entry points, screen states, import).
- `test/core/option_sheet_test.dart`: the shared choice sheet (selection,
  dismissal, radio semantics, 200% text) and the sheet's colour contrast.
- `test/core/glass_card_focus_test.dart`: keyboard focus on cards.
- `test/settings/app_data_reset_test.dart`: reset wipes timetable data.

Not automated, check on a real device before a release:

- Tap a reminder with the app closed, in the background and open on another
  screen: each opens the timetable once (Android and iOS).
- Add to calendar: Android opens Google or Samsung Calendar directly, and with
  no calendar app offers to save the file; iOS lists Calendar in the share
  sheet. Check the right days and times, weekly repeat, and no duplicates on a
  second import.
- Share the timetable file through WhatsApp or Telegram to a second phone, save
  it, and import it there (Android and iOS); also try a file that is not a
  timetable, and one shared from a newer or older build.
- Tap the received file in WhatsApp or Telegram and choose Blue Pocket (Android
  and iOS). Try it with the app closed, in the background, with the app already
  open in Recents (there must be one copy of the app, not two), and during first
  run (the confirmation waits until the app is on screen). Also a JSON file that
  is not a timetable, an empty file, and a second file while the first
  confirmation is open. Cancelling changes nothing. On iOS check cold start
  especially, and that the Inbox copy is gone afterwards.
- Widget tap, reminder tap and the portal shortcut still open the right screen
  now that `MainActivity` is `singleTask`.

- Turn reminders on: the permission prompt appears once, and a test class
  reminder arrives at the chosen lead time on Android and iOS.
- Deny the permission, then use the button that opens the phone's settings.
- Edit a class, then confirm its reminder moves; pause and resume.
- Restart the phone; Android reminders should still fire.
- TalkBack or VoiceOver: each class card is read once, with its time and room.
- Dark and light themes, and a 12-hour and 24-hour clock.
- Reset app data cancels pending reminders.
