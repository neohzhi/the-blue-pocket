import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/core/config/app_constants.dart';
import 'package:the_blue_pocket/features/consent/providers/consent_provider.dart';
import 'package:the_blue_pocket/features/legal/legal_content.dart';
import 'package:the_blue_pocket/features/legal/legal_model.dart';
import 'package:the_blue_pocket/features/legal/localized_legal_content.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';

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

  test('English ARB legal copy matches canonical kPrivacyPolicy and kTermsOfService verbatim', () {
    final en = AppLanguage.en.l10n;

    void checkMatch(LegalDocument actual, LegalDocument expected) {
      expect(actual.title, expected.title);
      expect(actual.intro, expected.intro);
      expect(actual.sections.length, expected.sections.length);
      for (var i = 0; i < actual.sections.length; i++) {
        expect(actual.sections[i].number, expected.sections[i].number);
        expect(actual.sections[i].title, expected.sections[i].title);
        expect(actual.sections[i].lines, expected.sections[i].lines);
      }
    }

    checkMatch(localizedPrivacyPolicy(en), kPrivacyPolicy);
    checkMatch(localizedTermsOfService(en), kTermsOfService);
  });

  test('all supported locales have non-empty distinct legal translations', () {
    for (final lang in AppLanguage.values) {
      final l10n = lang.l10n;
      for (final doc in [
        localizedPrivacyPolicy(l10n),
        localizedTermsOfService(l10n),
      ]) {
        expect(doc.title.trim(), isNotEmpty, reason: lang.name);
        expect(doc.intro.trim(), isNotEmpty, reason: lang.name);
        expect(doc.sections, isNotEmpty, reason: lang.name);
        for (final s in doc.sections) {
          expect(
            s.title.trim(),
            isNotEmpty,
            reason: '${lang.name} ${s.number}',
          );
          expect(s.lines, isNotEmpty, reason: '${lang.name} ${s.number}');
          for (final line in s.lines) {
            expect(line.trim(), isNotEmpty, reason: '${lang.name} ${s.number}');
            expect(
              line.contains(r'$k'),
              isFalse,
              reason: 'unresolved interpolation in ${lang.name}',
            );
          }
        }
      }
    }

    final zh = AppLanguage.zh.l10n;
    final zhHant = AppLanguage.zhHant.l10n;
    expect(
      localizedPrivacyPolicy(zh).intro,
      isNot(localizedPrivacyPolicy(zhHant).intro),
    );
    expect(
      localizedTermsOfService(zh).title,
      isNot(localizedTermsOfService(zhHant).title),
    );
  });
}
