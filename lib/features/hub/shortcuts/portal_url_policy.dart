/// Whether [url] may be pinned to the Home Screen: https, no credentials, standard
/// port, on UniMAP's own domain.
///
/// Mirrors `PortalUrlPolicy.kt`, which enforces the same rule again at tap time. Keep
/// the two in sync; `hub_links_test.dart` fails if a link in the Hub stops passing.
bool isPinnablePortalUrl(String url) {
  final trimmed = url.trim();
  if (trimmed.isEmpty || trimmed.length > _maxUrlLength) return false;
  // Reject whitespace and RFC-2396 illegal characters that Dart's Uri.parse
  // would percent-encode but Kotlin's java.net.URI rejects.
  if (_illegalUrlChars.hasMatch(trimmed)) return false;

  // Reject empty or non-empty userinfo ("https://@unimap.edu.my/") before
  // Uri.parse, which strips a bare "@" from uri.authority.
  final schemeEnd = trimmed.indexOf('://');
  if (schemeEnd <= 0) return false;
  final afterScheme = trimmed.substring(schemeEnd + 3);
  final rawAuthorityEnd = afterScheme.indexOf(RegExp(r'[/?#]'));
  final rawAuthority = rawAuthorityEnd == -1
      ? afterScheme
      : afterScheme.substring(0, rawAuthorityEnd);
  if (rawAuthority.contains('@')) return false;

  final Uri uri;
  try {
    uri = Uri.parse(trimmed);
  } on FormatException {
    return false;
  }

  if (uri.scheme.toLowerCase() != 'https') return false;
  if (uri.authority.contains('@')) return false;
  if (uri.hasPort && uri.port != 443) return false;

  final host = uri.host.toLowerCase();
  if (!_dnsHost.hasMatch(host)) return false;
  return host == _root || host.endsWith('.$_root');
}

const String _root = 'unimap.edu.my';
const int _maxUrlLength = 2048;
final RegExp _illegalUrlChars = RegExp(r'[\s\[\]|{}<>^"`\\]');
final RegExp _dnsHost = RegExp(
  r'^[a-z0-9](?:[a-z0-9-]*[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]*[a-z0-9])?)*$',
);
