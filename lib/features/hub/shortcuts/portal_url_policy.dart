/// Whether [url] may be pinned to the Home Screen: https, no credentials, standard
/// port, on UniMAP's own domain.
///
/// Mirrors `PortalUrlPolicy.kt`, which enforces the same rule again at tap time. Keep
/// the two in sync; `hub_links_test.dart` fails if a link in the Hub stops passing.
bool isPinnablePortalUrl(String url) {
  final Uri uri;
  try {
    uri = Uri.parse(url.trim());
  } on FormatException {
    return false;
  }

  if (uri.scheme.toLowerCase() != 'https') return false;
  if (uri.userInfo.isNotEmpty) return false;
  if (uri.hasPort && uri.port != 443) return false;

  final host = uri.host.toLowerCase();
  return host == _root || host.endsWith('.$_root');
}

const String _root = 'unimap.edu.my';
