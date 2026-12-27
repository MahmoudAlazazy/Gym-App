# R8 / ProGuard rules for the client app (release build).
#
# R8 removes anything it cannot see being used. Flutter's engine AAR ships its
# own consumer rules, and most plugins do too, but the entry points below are
# reached by name from Dart or by reflection from the platform side, so they
# have to stay. Without these the release APK builds and then crashes or
# silently loses a feature (recording, playback, picking, notifications).

# --- Flutter engine / embedding -------------------------------------------
-keep class io.flutter.** { *; }
-keepattributes *Annotation*, Signature, InnerClasses, EnclosingMethod

# --- record (voice notes) --------------------------------------------------
-keep class com.llfbandit.record.** { *; }
-dontwarn com.llfbandit.record.**

# --- video_player / video_compress (clips and form-check clips) ------------
-keep class io.flutter.plugins.videoplayer.** { *; }
-keep class com.example.video_compress.** { *; }

# --- file_picker (documents, images, videos) -------------------------------
-keep class com.mr.flutter.plugin.filepicker.** { *; }

# --- flutter_secure_storage (tokens in the keystore) ----------------------
-keep class com.it_nomads.fluttersecurestorage.** { *; }
-dontwarn com.it_nomads.fluttersecurestorage.**

# --- image_picker (meal photos) -------------------------------------------
-keep class io.flutter.plugins.imagepicker.** { *; }

# --- just_audio (voice note playback) -------------------------------------
-keep class com.ryanheise.just_audio.** { *; }

# --- flutter_local_notifications (reminders) ------------------------------
-keep class com.dexterous.** { *; }
-keep class com.google.gson.** { *; }
-keepclassmembers class * {
    @com.google.gson.annotations.SerializedName <fields>;
}

# --- url_launcher / share_plus / path_provider / shared_preferences -------
-keep class io.flutter.plugins.urllauncher.** { *; }
-keep class dev.fluttercommunity.plus.share.** { *; }
-keep class io.flutter.plugins.pathprovider.** { *; }
-keep class io.flutter.plugins.sharedpreferences.** { *; }

# --- optional dependencies some plugins reference but we do not ship ------
-dontwarn org.jetbrains.annotations.**
-dontwarn com.google.android.play.core.**
-dontwarn javax.annotation.**
