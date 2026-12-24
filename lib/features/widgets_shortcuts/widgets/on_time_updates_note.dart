import 'dart:async' show unawaited;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/features/timetable/services/reminder_service.dart';
import 'package:the_blue_pocket/features/transit/services/bus_widget_service.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

/// Asks for the access that keeps the bus widget's countdown and next stop on
/// time. Android redraws the widget from an alarm, and without "Alarms &
/// reminders" it may hold that alarm back for minutes. Shows nothing where
/// that is not needed (iOS, or access already given).
class OnTimeUpdatesNote extends ConsumerStatefulWidget {
  const OnTimeUpdatesNote({super.key});

  @override
  ConsumerState<OnTimeUpdatesNote> createState() => _OnTimeUpdatesNoteState();
}

class _OnTimeUpdatesNoteState extends ConsumerState<OnTimeUpdatesNote>
    with WidgetsBindingObserver {
  late Future<bool> _allowed = ReminderService.exactTimingAllowed();
  bool _asking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// The person may have changed it in the phone's settings.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  void _refresh() => setState(() {
    _allowed = ReminderService.exactTimingAllowed();
  });

  Future<void> _allow() async {
    // A second request while the system screen is up would fail.
    if (_asking) return;
    _asking = true;
    try {
      await ReminderService.requestExactTiming();
    } finally {
      _asking = false;
    }
    if (!mounted) return;
    _refresh();
    // Redraw now, which also arms the next update with the new access.
    unawaited(BusWidgetService.refreshFromStorage());
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(translationProvider);
    final theme = Theme.of(context);
    return FutureBuilder<bool>(
      future: _allowed,
      builder: (context, snapshot) {
        if (snapshot.data != false) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t('ws_exact_note'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              TextButton(
                onPressed: _allow,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(48, 48),
                  alignment: AlignmentDirectional.centerStart,
                ),
                child: Text(t('ws_exact_allow')),
              ),
            ],
          ),
        );
      },
    );
  }
}
