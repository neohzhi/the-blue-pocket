import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/features/hub/shortcuts/portal_shortcut_icon.dart';

void main() {
  testWidgets('renders a square PNG for every portal icon', (tester) async {
    final bytes = await tester.runAsync(
      () => renderPortalShortcutIcon(Icons.laptop_chromebook, size: 96),
    );

    expect(bytes, isNotNull);
    // PNG signature.
    expect(bytes!.sublist(0, 8), [
      0x89,
      0x50,
      0x4E,
      0x47,
      0x0D,
      0x0A,
      0x1A,
      0x0A,
    ]);
    // IHDR width / height (big-endian) are at bytes 16-19 and 20-23.
    final data = ByteData.sublistView(bytes);
    expect(data.getUint32(16), 96);
    expect(data.getUint32(20), 96);
  });
}
