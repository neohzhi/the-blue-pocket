import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/features/hub/hub_screen.dart';
import 'package:the_blue_pocket/features/hub/widgets/academic_links_grid.dart';
import 'package:the_blue_pocket/features/hub/widgets/emergency_card.dart';
import 'package:the_blue_pocket/features/hub/widgets/secure_banner.dart';
import 'package:the_blue_pocket/features/timetable/widgets/next_class_card.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';

import '../support/harness.dart';

void main() {
  testWidgets(
    'Hub renders SecureBanner, Timetable, and Emergency Contacts above AcademicLinksGrid',
    (tester) async {
      await pumpApp(tester, const HubScreen(), size: const Size(360, 1200));

      final bannerY = tester.getTopLeft(find.byType(SecureBanner)).dy;
      final timetableY = tester.getTopLeft(find.byType(NextClassCard)).dy;
      final emergencyY = tester.getTopLeft(find.byType(EmergencyCard).first).dy;
      final academicY = tester.getTopLeft(find.byType(AcademicLinksGrid)).dy;

      expect(bannerY, lessThan(timetableY));
      expect(timetableY, lessThan(emergencyY));
      expect(emergencyY, lessThan(academicY));
    },
  );

  group('Hub layouts cleanly at 2.0x text scale on 320dp phone', () {
    for (final language in AppLanguage.values) {
      testWidgets(language.name, (tester) async {
        await pumpApp(
          tester,
          const HubScreen(),
          language: language,
          textScale: 2.0,
          size: kSmallPhone,
        );
        await scrollThrough(tester);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
