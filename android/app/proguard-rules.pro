# R8 rules for the release build (isMinifyEnabled / isShrinkResources in
# build.gradle.kts). Flutter's own rules are added by the Flutter Gradle plugin;
# Gson ships consumer rules.

# ---------------------------------------------------------------------------
# Privacy: strip verbose/debug/info/warning logs from release builds.
# receive_sharing_intent logs the name of every shared file with Log.i
# ("File name: ..."); plugin logs like that must not reach logcat in release.
# Log.e (errors) is kept. Our Dart code logs nothing in release (AppLogger).
# ---------------------------------------------------------------------------
-assumenosideeffects class android.util.Log {
    public static *** d(...);
    public static *** v(...);
    public static *** i(...);
    public static *** w(...);
}

# ---------------------------------------------------------------------------
# flutter_local_notifications: scheduled notifications are stored as JSON
# (Gson, reflection) and read back by its boot / alarm receivers, so its
# model classes must keep their fields. Gson itself ships rules (v19+ docs).
# ---------------------------------------------------------------------------
-keep class com.dexterous.** { *; }
-keepattributes Signature
-keepattributes *Annotation*
-keepattributes EnclosingMethod
-keepattributes InnerClasses

# receive_sharing_intent ("Share -> MedRecords"): small, keep as is.
-keep class com.kasem.receive_sharing_intent.** { *; }

# local_auth (app lock): androidx.biometric is AndroidX (has its own rules).
-keep class io.flutter.plugins.localauth.** { *; }

# url_launcher (privacy policy / support links).
-keep class io.flutter.plugins.urllauncher.** { *; }

# flutter_secure_storage (database key in Android Keystore).
-keep class com.it_nomads.fluttersecurestorage.** { *; }

# sqlite3 / SQLCipher: loaded through Dart FFI as a native .so (build hook),
# no Java/Kotlin classes involved, so no keep rules are needed. Native
# libraries are not touched by R8.

# ML Kit text recognition (on-device OCR). ML Kit registers its components
# and loads its models by reflection; without these rules R8 strips or renames
# them and every recognizer call fails with a NullPointerException in release
# builds only ("Text recognition failed or is not available on this device").
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_text_common.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_text_bundled_common.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_common.** { *; }
-keep class com.google.android.gms.internal.mlkit_common.** { *; }
-keep class com.google_mlkit_text_recognition.** { *; }
-keep class com.google_mlkit_commons.** { *; }

# ---------------------------------------------------------------------------
# Classes referenced but not shipped (optional features we do not use).
# ---------------------------------------------------------------------------
# Flutter deferred components (Play Core) - not used.
-dontwarn com.google.android.play.core.**
# ML Kit: only the Latin text recognizer is bundled.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
