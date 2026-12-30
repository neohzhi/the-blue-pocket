import 'package:the_blue_pocket/core/config/app_constants.dart';
import 'package:the_blue_pocket/features/legal/legal_model.dart';
import 'package:the_blue_pocket/l10n/app_localizations.dart';

/// Builds the localized Privacy Policy shown inside the app.
///
/// The canonical English source in `legal_content.dart` remains untouched so
/// `tool/generate_legal_docs.py` and `test/legal/legal_content_test.dart` stay
/// synchronized with the hosted legal documents in `docs/legal/`.
LegalDocument localizedPrivacyPolicy(AppLocalizations l10n) => LegalDocument(
  title: l10n.privacy_title(kAppName),
  intro: l10n.privacy_intro(kAppName),
  sections: [
    LegalSection(
      number: '1',
      title: l10n.privacy_s1_title,
      lines: [l10n.privacy_s1_l1],
    ),
    LegalSection(
      number: '1A',
      title: l10n.privacy_s1a_title,
      lines: [
        l10n.privacy_s1a_l1,
        l10n.privacy_s1a_l2,
        l10n.privacy_s1a_l3,
        l10n.privacy_s1a_l4,
        l10n.privacy_s1a_l5,
      ],
    ),
    LegalSection(
      number: '1B',
      title: l10n.privacy_s1b_title,
      lines: [l10n.privacy_s1b_l1, l10n.privacy_s1b_l2],
    ),
    LegalSection(
      number: '1B-1',
      title: l10n.privacy_s1b1_title,
      lines: [l10n.privacy_s1b1_l1, l10n.privacy_s1b1_l2],
    ),
    LegalSection(
      number: '1B-2',
      title: l10n.privacy_s1b2_title,
      lines: [l10n.privacy_s1b2_l1, l10n.privacy_s1b2_l2],
    ),
    LegalSection(
      number: '1C',
      title: l10n.privacy_s1c_title,
      lines: [l10n.privacy_s1c_l1, l10n.privacy_s1c_l2, l10n.privacy_s1c_l3],
    ),
    LegalSection(
      number: '2',
      title: l10n.privacy_s2_title,
      lines: [
        l10n.privacy_s2_l1(kAppName),
        l10n.privacy_s2_l2,
        l10n.privacy_s2_l3(kAppName),
        l10n.privacy_s2_l4,
      ],
    ),
    LegalSection(
      number: '2A',
      title: l10n.privacy_s2a_title,
      lines: [
        l10n.privacy_s2a_l1,
        l10n.privacy_s2a_l2,
        l10n.privacy_s2a_l3,
        l10n.privacy_s2a_l4,
      ],
    ),
    LegalSection(
      number: '3',
      title: l10n.privacy_s3_title,
      lines: [
        l10n.privacy_s3_l1,
        l10n.privacy_s3_l2,
        l10n.privacy_s3_l3,
        l10n.privacy_s3_l4,
        l10n.privacy_s3_l5,
      ],
    ),
    LegalSection(
      number: '4',
      title: l10n.privacy_s4_title,
      lines: [l10n.privacy_s4_l1, l10n.privacy_s4_l2],
    ),
    LegalSection(
      number: '5',
      title: l10n.privacy_s5_title,
      lines: [
        l10n.privacy_s5_l1,
        l10n.privacy_s5_l2,
        l10n.privacy_s5_l3,
        l10n.privacy_s5_l4,
        l10n.privacy_s5_l5,
        l10n.privacy_s5_l6,
      ],
    ),
    LegalSection(
      number: '6',
      title: l10n.privacy_s6_title,
      lines: [l10n.privacy_s6_l1, l10n.privacy_s6_l2],
    ),
    LegalSection(
      number: '7',
      title: l10n.privacy_s7_title,
      lines: [l10n.privacy_s7_l1, l10n.privacy_s7_l2, l10n.privacy_s7_l3],
    ),
    LegalSection(
      number: '8',
      title: l10n.privacy_s8_title,
      lines: [
        l10n.privacy_s8_l1,
        l10n.privacy_s8_l2,
        l10n.privacy_s8_l3(kSupportEmail),
      ],
    ),
  ],
);

/// Builds the localized Terms of Service shown inside the app.
LegalDocument localizedTermsOfService(AppLocalizations l10n) => LegalDocument(
  title: l10n.terms_title(kAppName),
  intro: l10n.terms_intro(kAppName),
  sections: [
    LegalSection(
      number: '1',
      title: l10n.terms_s1_title,
      lines: [
        l10n.terms_s1_l1(kAppName),
        l10n.terms_s1_l2(kAppName),
        l10n.terms_s1_l3,
        l10n.terms_s1_l4,
      ],
    ),
    LegalSection(
      number: '2',
      title: l10n.terms_s2_title,
      lines: [
        l10n.terms_s2_l1,
        l10n.terms_s2_l2(kAppName),
        l10n.terms_s2_l3,
        l10n.terms_s2_l4,
        l10n.terms_s2_l5,
        l10n.terms_s2_l6,
        l10n.terms_s2_l7,
        l10n.terms_s2_l8(kAppName),
        l10n.terms_s2_l9,
      ],
    ),
    LegalSection(
      number: '3',
      title: l10n.terms_s3_title,
      lines: [
        l10n.terms_s3_l1,
        l10n.terms_s3_l2,
        l10n.terms_s3_l3,
        l10n.terms_s3_l4,
        l10n.terms_s3_l5,
        l10n.terms_s3_l6,
        l10n.terms_s3_l7,
      ],
    ),
    LegalSection(
      number: '4',
      title: l10n.terms_s4_title,
      lines: [
        l10n.terms_s4_l1(kAppName),
        l10n.terms_s4_l2,
        l10n.terms_s4_l3,
        l10n.terms_s4_l4(kAppName),
        l10n.terms_s4_l5,
        l10n.terms_s4_l6,
      ],
    ),
    LegalSection(
      number: '5',
      title: l10n.terms_s5_title,
      lines: [l10n.terms_s5_l1, l10n.terms_s5_l2(kAppName), l10n.terms_s5_l3],
    ),
    LegalSection(
      number: '6',
      title: l10n.terms_s6_title,
      lines: [
        l10n.terms_s6_l1,
        l10n.terms_s6_l2,
        l10n.terms_s6_l3,
        l10n.terms_s6_l4,
      ],
    ),
    LegalSection(
      number: '7',
      title: l10n.terms_s7_title,
      lines: [
        l10n.terms_s7_l1(kAppName),
        l10n.terms_s7_l2,
        l10n.terms_s7_l3,
        l10n.terms_s7_l4,
        l10n.terms_s7_l5,
        l10n.terms_s7_l6,
        l10n.terms_s7_l7,
      ],
    ),
    LegalSection(
      number: '8',
      title: l10n.terms_s8_title,
      lines: [
        l10n.terms_s8_l1,
        l10n.terms_s8_l2,
        l10n.terms_s8_l3,
        l10n.terms_s8_l4,
        l10n.terms_s8_l5,
        l10n.terms_s8_l6,
        l10n.terms_s8_l7,
      ],
    ),
    LegalSection(
      number: '9',
      title: l10n.terms_s9_title,
      lines: [l10n.terms_s9_l1(kAppName), l10n.terms_s9_l2, l10n.terms_s9_l3],
    ),
    LegalSection(
      number: '10',
      title: l10n.terms_s10_title,
      lines: [
        l10n.terms_s10_l1,
        l10n.terms_s10_l2,
        l10n.terms_s10_l3,
        l10n.terms_s10_l4(kAppName),
      ],
    ),
    LegalSection(
      number: '11',
      title: l10n.terms_s11_title,
      lines: [l10n.terms_s11_l1, l10n.terms_s11_l2],
    ),
    LegalSection(
      number: '12',
      title: l10n.terms_s12_title,
      lines: [
        l10n.terms_s12_l1(kAppName),
        l10n.terms_s12_l2,
        l10n.terms_s12_l3(kSupportEmail),
      ],
    ),
  ],
);
