import 'package:envied/envied.dart';

part 'env.g.dart';

/// Build-time secrets read from `.env` (see `.env.example`). Regenerate
/// `env.g.dart` with:
///
///   dart run build_runner build --delete-conflicting-outputs
///
/// [obfuscate] XORs values against a per-build key. This is not real secrecy:
/// the token still has to be in memory and sent with every tile request. It
/// only defeats bots that grep APK string tables for `pk.` tokens. The real
/// boundary is on Mapbox's side: scope the token to the products you use and
/// rotate it if it leaks.
///
/// `MAPBOX_DOWNLOADS_TOKEN` (the secret token Gradle uses to download the SDK)
/// is unrelated and must live only in `~/.gradle/gradle.properties`, never in
/// this repo.
@Envied(path: '.env', obfuscate: true)
abstract class Env {
  @EnviedField(varName: 'MAPBOX_ACCESS_TOKEN')
  static final String mapboxAccessToken = _Env.mapboxAccessToken;
}
