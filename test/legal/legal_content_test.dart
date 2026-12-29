import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/core/config/app_constants.dart';
import 'package:the_blue_pocket/features/consent/providers/consent_provider.dart';
import 'package:the_blue_pocket/features/legal/legal_content.dart';
import 'package:the_blue_pocket/features/legal/legal_model.dart';

void main() {
  final documents = {
    'privacy-policy': kPrivacyPolicy,
    'terms-of-service': kTermsOfService,
  };

  test('the consent version follows the legal version', () {
    expect(kTermsVersion, kLegalVersion);
    expect(kLegalVersion, greaterThanOrEqualTo(1));
  });

  for (final entry in documents.entries) {
    group(entry.key, () {
      final doc = entry.value;
      final lastUpdated = formatLegalLastUpdated(kLegalLastUpdatedDate);
      final text = doc.toPlainText(lastUpdated: lastUpdated);

      test('has content in every section', () {
        expect(doc.sections, isNotEmpty);
        for (final section in doc.sections) {
          expect(section.title.trim(), isNotEmpty);
          expect(section.lines, isNotEmpty, reason: section.title);
        }
      });

      test('leaves no bracketed placeholders or markers', () {
        expect(RegExp(r'\[[^\]]*\]').hasMatch(text), isFalse);
        expect(text.contains('**'), isFalse);
        expect(text.contains(r'$k'), isFalse, reason: 'unresolved constant');
      });

      test('names the publisher and the support address', () {
        expect(text, contains('Neoh Kai Zhi'));
        expect(text, contains(kSupportEmail));
      });

      test('hosted copy carries the same version and date', () {
        final md = File('docs/legal/${entry.key}.md').readAsStringSync();
        expect(
          md,
          contains('Last updated: $lastUpdated (version $kLegalVersion)'),
          reason: 'Run: python3 tool/generate_legal_docs.py',
        );
        expect(File('docs/legal/${entry.key}.html').existsSync(), isTrue);
      });
    });
  }

  test('the terms state the minimum age and the policy says how to reset', () {
    final lastUpdated = formatLegalLastUpdated(kLegalLastUpdatedDate);
    final terms = kTermsOfService.toPlainText(lastUpdated: lastUpdated);
    final privacy = kPrivacyPolicy.toPlainText(lastUpdated: lastUpdated);
    expect(terms, contains('at least 13 years old'));
    expect(privacy, contains('Reset app data'));
  });

  test('toPlainText strips bold markers and keeps bullets', () {
    const doc = LegalDocument(
      title: 'T',
      intro: 'Hello **there**',
      sections: [
        LegalSection(number: '1', title: 'A', lines: ['• **Bold:** item']),
      ],
    );
    final out = doc.toPlainText(lastUpdated: 'X');
    expect(out, contains('Hello there'));
    expect(out, contains('• Bold: item'));
  });
}
