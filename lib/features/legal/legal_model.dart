const _englishMonths = <String>[
  '',
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// Formats a legal [DateTime] in canonical English (e.g. "December 10, 2026").
String formatLegalLastUpdated(DateTime date) =>
    '${_englishMonths[date.month]} ${date.day}, ${date.year}';

/// One numbered section of a legal document.
class LegalSection {
  final String number;
  final String title;

  /// Each entry is one paragraph or bullet line.
  /// Prefix a line with "• " to render it as a bullet. Wrap a phrase in
  /// double asterisks to show it in bold.
  final List<String> lines;

  const LegalSection({
    required this.number,
    required this.title,
    required this.lines,
  });
}

/// A legal document as plain data (no Flutter types), so both the in-app viewer
/// and the document generator can read it.
class LegalDocument {
  final String title;
  final String intro;
  final List<LegalSection> sections;

  const LegalDocument({
    required this.title,
    required this.intro,
    required this.sections,
  });

  /// The whole document as plain text, for copying. `**` bold markers are
  /// removed and bullets keep their "• ".
  String toPlainText({required String lastUpdated}) {
    String clean(String s) => s.replaceAll('**', '');

    final out = StringBuffer()
      ..writeln(title)
      ..writeln('Last Updated: $lastUpdated')
      ..writeln()
      ..writeln(clean(intro));

    for (final section in sections) {
      out
        ..writeln()
        ..writeln('${section.number}. ${section.title}');
      for (final line in section.lines) {
        out.writeln(clean(line));
      }
    }
    return out.toString().trimRight();
  }
}
