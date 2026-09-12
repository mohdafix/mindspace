# Flutter / Play Core deferred component classes (R8 safe-ignore)
-dontwarn com.google.android.play.core.splitcompat.SplitCompatApplication
-dontwarn com.google.android.play.core.splitinstall.**
-dontwarn com.google.android.play.core.tasks.**

# Firebase Auth — ensure token persistence classes survive R8.
# Without these, R8 strips/obfuscates the EncryptedSharedPreferences + Tink
# classes that Firebase Auth uses to persist the session, causing silent
# logout on app kill.
-keep class com.google.crypto.tink.** { *; }
-keep class androidx.security.crypto.** { *; }
-keep class com.google.firebase.auth.** { *; }
-keepattributes Signature