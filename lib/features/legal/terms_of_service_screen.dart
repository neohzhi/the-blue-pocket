import 'package:flutter/material.dart';

import 'package:the_blue_pocket/features/legal/legal_content.dart';
import 'package:the_blue_pocket/features/legal/legal_document.dart';

class TermsOfServiceScreen extends StatelessWidget {
  const TermsOfServiceScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const LegalDocumentScreen(document: kTermsOfService);
}
