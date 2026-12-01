# The speech engine's native code calls back into these by name
# (android/whisper/mt_whisper.cpp); renamed, the call finds nothing and
# the app is stopped.
-keep class com.yasir.metubesuper.SpeechNative { *; }
-keep interface com.yasir.metubesuper.SpeechNative$Listener { *; }
-keep class * implements com.yasir.metubesuper.SpeechNative$Listener { *; }

# The on-device text reader (screen text) finds its parts in a registry by
# their classes at run time; shrunk and merged by R8 in full mode, a part
# goes missing and every reading stops at the first call.
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_text_common.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_common.** { *; }
