# ML Kit text recognition (on-device receipt OCR).
# ML Kit finds its components by class name (registrars listed in the merged manifest) and through reflection.
# R8 full mode renamed/stripped them in the 0.7.0 release APK -> TextRecognition.getClient() got a null component
# and the app failed with "NullPointerException: ... getClass() on a null object reference" when scanning.
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_text_common.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_common.** { *; }
-keep class com.google.android.gms.internal.mlkit_common.** { *; }
-keep class com.google.android.odml.** { *; }
-keep class com.google.firebase.components.** { *; }
-keep class * implements com.google.firebase.components.ComponentRegistrar { *; }
-keep class com.google_mlkit_commons.** { *; }
-keep class com.google_mlkit_text_recognition.** { *; }

# Only the Latin-script model is bundled; the plugin references the other recognisers as compile-only classes.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# Google sign-in (Credential Manager), used for the optional Google Drive backup.
-if class androidx.credentials.CredentialManager
-keep class androidx.credentials.playservices.** { *; }
-keep class com.google.android.libraries.identity.googleid.** { *; }

# Barcode scanner (mobile_scanner, bundled ML Kit barcode model).
-keep class com.google.mlkit.vision.barcode.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_barcode.** { *; }
# Local notifications (scheduled expiry reminders use Gson for persisted schedules).
-keep class com.dexterous.** { *; }
-keepattributes Signature
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
