import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/features/legal/legal_document.dart';
import 'package:the_blue_pocket/features/legal/localized_legal_content.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      LegalDocumentScreen(document: localizedPrivacyPolicy(context.l10n));
}
