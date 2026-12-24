# R8 / ProGuard rules for the coach app (release build).
#
# R8 removes anything it cannot see being used. Flutter's engine AAR ships its
# own consumer rules, and most plugins do too, but the entry points below are
# reached by name from Dart or by reflection from the platform side, so they
# have to stay. Without these the release APK builds and then crashes or
# silently loses a feature (recording, the pose analysis, picking, playback).

# --- Flutter engine / embedding -------------------------------------------
-keep class io.flutter.** { *; }
-keepattributes *Annotation*, Signature, InnerClasses, EnclosingMethod

# --- record (form-check answers recorded as voice) ------------------------
-keep class com.llfbandit.record.** { *; }
-dontwarn com.llfbandit.record.**

# --- video_player / video_frames (the client's clip) ----------------------
-keep class io.flutter.plugins.videoplayer.** { *; }
-keep class com.allmonty.video_frames.** { *; }

# --- mediapipe_vision (pose landmarks on the phone) -----------------------
-keep class com.google.mediapipe.** { *; }
-dontwarn com.google.mediapipe.**

# --- file_picker ----------------------------------------------------------
-keep class com.mr.flutter.plugin.filepicker.** { *; }

# --- flutter_secure_storage (tokens in the keystore) ----------------------
-keep class com.it_nomads.fluttersecurestorage.** { *; }
-dontwarn com.it_nomads.fluttersecurestorage.**

# --- image_picker / flutter_image_compress --------------------------------
-keep class io.flutter.plugins.imagepicker.** { *; }
-keep class com.fluttercandies.flutter_image_compress.** { *; }

# --- just_audio (voice note playback) -------------------------------------
-keep class com.ryanheise.just_audio.** { *; }

# --- path_provider / shared_preferences ----------------------------------
-keep class io.flutter.plugins.pathprovider.** { *; }
-keep class io.flutter.plugins.sharedpreferences.** { *; }

# --- optional dependencies some plugins reference but we do not ship ------
-dontwarn org.jetbrains.annotations.**
-dontwarn com.google.android.play.core.**
-dontwarn javax.annotation.**
