# The speech engine's native code calls back into these by name
# (android/whisper/mt_whisper.cpp); renamed, the call finds nothing and
# the app is stopped.
-keep class com.yasir.metubesuper.SpeechNative { *; }
-keep interface com.yasir.metubesuper.SpeechNative$Listener { *; }
-keep class * implements com.yasir.metubesuper.SpeechNative$Listener { *; }
