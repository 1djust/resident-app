# Flutter Wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }

# Supabase
-keep class io.supabase.** { *; }
-keep class com.supabase.** { *; }

# Animate Do
-keep class com.animate_do.** { *; }

# Prevent obfuscation of data classes if using reflection (common in JSON serialization)
-keepattributes Signature
-keepattributes *Annotation*
-keep class com.justin.just_in.data.** { *; }
