-keep class com.ryanheise.** { *; }
-keep class com.baseflow.** { *; }
-keep class io.flutter.** { *; }
-dontwarn org.slf4j.**
# Flutter references Play Store deferred component APIs that are optional at
# runtime. They are not bundled, so suppress R8's missing-class warnings.
-dontwarn com.google.android.play.core.**
