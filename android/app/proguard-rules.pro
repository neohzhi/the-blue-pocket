# ---------------------------------------------------------------------------
# The Blue Pocket — release R8/ProGuard rules
#
# Only add rules here for things that break under minification. Verify each
# of these against the installed plugin version's own README before relying
# on it long-term — these APIs occasionally rename their internal classes.
# ---------------------------------------------------------------------------

# mapbox_maps_flutter — the Mapbox Maps SDK ships its own consumer ProGuard
# rules bundled in the AAR (nothing to add here for the SDK itself), but
# those consumer rules pull in a broad `-keepclassmembers enum *` rule from
# mapbox-search's `base` artifact that applies app-wide, not just to Mapbox
# classes. That's expected/known upstream behavior (see
# https://github.com/mapbox/mapbox-maps-android/issues/2731), not something
# to "fix" here — it just means enum fields across the app keep their names.
# No extra -keep needed unless a specific Mapbox-related class shows up
# missing in a release-only crash.

# home_widget — HomeWidgetBackgroundReceiver / HomeWidgetBackgroundWorker
# and this app's own BusWidgetProvider (AppWidgetProvider, which itself
# extends BroadcastReceiver) are referenced by fully-qualified string from
# AndroidManifest.xml, which R8 can't see into.
-keep class * extends android.content.BroadcastReceiver
-keep class * extends android.app.Service

# workmanager — androidx.work.WorkManager instantiates the plugin's
# ListenableWorker implementation (dev.fluttercommunity.workmanager.
# BackgroundWorker) by class name via reflection when a scheduled task
# fires. Losing this class to R8 doesn't fail the build — it fails silently
# at runtime the next time a background task tries to run.
-keep class dev.fluttercommunity.workmanager.** { *; }
-keep class * extends androidx.work.ListenableWorker {
    public <init>(android.content.Context, androidx.work.WorkerParameters);
}

# geolocator — platform-channel plugin, no reflection-based (de)serialization
# of its own; relies on the general Flutter embedding + Parcelable rules
# below for the location Parcelables it hands to Android's location APIs.

# General Flutter engine embedding classes referenced by AndroidManifest.xml
# meta-data / the generated plugin registrant.
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep Parcelable CREATOR fields (needed by several platform-channel plugins
# that hand Android system APIs a Parcelable, e.g. geolocator's location
# results and the widget system's AppWidget data).
-keepclassmembers class * implements android.os.Parcelable {
    public static final ** CREATOR;
}

# Flutter's embedding ships FlutterPlayStoreSplitApplication /
# PlayStoreDeferredComponentManager for Play Feature Delivery (dynamic
# feature modules / split installs). This app doesn't use deferred
# components, so the actual com.google.android.play.core.* classes are
# never on the classpath — but R8's full-mode shrinker still errors on
# every reference to a class it can't resolve, even in this dead code
# path. Safe to silence rather than keep, since nothing calls it at
# runtime. See https://github.com/flutter/flutter/issues/165646.
-dontwarn com.google.android.play.core.**
-dontwarn io.flutter.embedding.engine.deferredcomponents.**

# Keep line numbers so crash stack traces from Play Console stay readable.
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile

