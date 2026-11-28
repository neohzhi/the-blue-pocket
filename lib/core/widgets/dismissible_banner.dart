import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';

/// Dismissible info note: glass card, info icon, small body text and a close button
/// in the top-right corner. This is the Student Hub's top banner, shared so any screen
/// can show the same note (see [PersistentBanner] to also remember the dismissal).
///
/// The close button is drawn exactly where it always was, but its tap area is a full
/// 48 dp (Material and iOS minimum), and the card is never shorter than that, so the
/// button can't hang outside a one-line note.
class DismissibleBanner extends StatelessWidget {
  final String message;

  /// Tooltip and spoken name of the close button.
  final String dismissLabel;
  final VoidCallback onDismiss;

  const DismissibleBanner({
    super.key,
    required this.message,
    required this.dismissLabel,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return GlassCard(
      borderRadius: 16,
      enableBlur: false,
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 40, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, size: 18, color: scheme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      message,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // 48 dp target whose icon sits 24 dp from the top and right edges: the same
          // spot as the original 44 dp button placed 2 dp in from the corner.
          Positioned(
            top: 0,
            right: 0,
            child: Tooltip(
              message: dismissLabel,
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: onDismiss,
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: Center(
                    child: Icon(
                      Icons.close,
                      size: 18,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A [DismissibleBanner] that remembers being dismissed, on this device, under
/// [prefsKey]. Drop it into any list; nothing else is needed.
///
/// It stays hidden until storage has been read, so a dismissed note never flashes
/// back. If storage can't be read the note is shown rather than hiding information,
/// and a dismissal then only lasts for the visit.
class PersistentBanner extends StatefulWidget {
  /// SharedPreferences key holding "dismissed". Unique per banner.
  final String prefsKey;
  final String message;
  final String dismissLabel;

  /// Space around the banner, applied only while it is visible (so a dismissed
  /// banner leaves no gap behind).
  final EdgeInsetsGeometry padding;

  const PersistentBanner({
    super.key,
    required this.prefsKey,
    required this.message,
    required this.dismissLabel,
    this.padding = EdgeInsets.zero,
  });

  @override
  State<PersistentBanner> createState() => _PersistentBannerState();
}

class _PersistentBannerState extends State<PersistentBanner> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var visible = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      visible = !(prefs.getBool(widget.prefsKey) ?? false);
    } catch (_) {
      // Keep the note visible if local storage is unavailable.
    }
    if (mounted) setState(() => _visible = visible);
  }

  Future<void> _dismiss() async {
    setState(() => _visible = false);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(widget.prefsKey, true);
    } catch (_) {
      // The dismissal still applies for this visit.
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();

    return Padding(
      padding: widget.padding,
      child: DismissibleBanner(
        message: widget.message,
        dismissLabel: widget.dismissLabel,
        onDismiss: _dismiss,
      ),
    );
  }
}
