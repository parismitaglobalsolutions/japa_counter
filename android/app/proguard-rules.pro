# R8 / ProGuard keep rules. Without these, R8 strips classes our libraries
# look up via reflection — the app builds and installs fine but crashes
# the moment that feature runs in release mode.
#
# Test after any change by running:
#   ./scripts/build-release.ps1
# and exercising every feature on a real device.

# ── Flutter engine -------------------------------------------------------
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.plugins.** { *; }

# ── Firebase (Core / Analytics / Crashlytics / Messaging / Remote Config)
# Crashlytics needs the model classes preserved to deserialize stored crash
# reports; Messaging needs the FirebaseMessagingService subclass; Remote
# Config uses reflection on parameter types.
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.measurement.** { *; }
-dontwarn com.google.firebase.**

# ── AdMob / Google Mobile Ads -------------------------------------------
-keep class com.google.android.gms.ads.** { *; }
-dontwarn com.google.android.gms.ads.**

# ── Play Core (in_app_update + in_app_review) ----------------------------
# Hardest one — Play Core uses reflection across most of its API surface.
-keep class com.google.android.play.core.** { *; }
-keep interface com.google.android.play.core.** { *; }
-dontwarn com.google.android.play.core.**

# ── Local notifications (flutter_local_notifications) --------------------
# Plugin reflects to deserialize scheduled notifications across boots.
-keep class com.dexterous.** { *; }
-keep class androidx.core.app.NotificationCompat$** { *; }

# ── Gal (save to gallery) ------------------------------------------------
-keep class jp.wasabeef.gal.** { *; }

# ── share_plus, image_picker, path_provider, permission_handler ---------
# These plugins use generated channel/method names — keeping their
# packages is cheap insurance.
-keep class dev.fluttercommunity.plus.share.** { *; }
-keep class io.flutter.plugins.imagepicker.** { *; }
-keep class io.flutter.plugins.pathprovider.** { *; }
-keep class com.baseflow.permissionhandler.** { *; }

# ── Kotlin coroutines / metadata ----------------------------------------
-keepclassmembers class kotlin.Metadata { *; }
-keep class kotlin.coroutines.Continuation
-dontwarn kotlinx.coroutines.**

# ── Annotations / generic safety ----------------------------------------
-keepattributes Signature, InnerClasses, EnclosingMethod, *Annotation*
-keepattributes SourceFile, LineNumberTable
# Required by Crashlytics for readable stack traces.
-renamesourcefileattribute SourceFile
