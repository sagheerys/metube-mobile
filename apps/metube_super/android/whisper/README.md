# The phone's speech engine

MeTube Super can hear an English clip on the phone itself: no audio leaves
the device. This folder holds the source of that engine. It is
[whisper.cpp](https://github.com/ggml-org/whisper.cpp) (MIT), plus a small
JNI wrapper, `mt_whisper.cpp`.

The libraries it builds are kept, already built, in
`app/src/main/jniLibs/arm64-v8a/`:

| Library | Used on | Built for |
|---|---|---|
| `libmt_whisper_v82.so` | phones whose every core has dot-product and half-precision instructions, which covers most phones since 2018 | `armv8.2-a+dotprod+fp16` |
| `libmt_whisper.so` | any other 64-bit ARM phone | `armv8-a` |

The engine is built by hand rather than in every Gradle build. Compiling
whisper.cpp and ggml would add minutes to each build and require CMake and
the NDK on every machine, for code that changes only when the engine is
updated.

The speech model itself (about 60 MB) is never bundled. The app fetches it
when the user turns on "Hear on this phone", from an address pinned to a
commit, and checks its SHA-256 before using it. The model's pin is in
`lib/features/ai/phone_speech_files.dart`.

## Building

You need:

- whisper.cpp at commit `bdcbc08e4ba295d71852df983998414d42d8e78f`
- Android NDK `28.2.13676358`
- the CMake (3.22.1) and Ninja that ship with the Android SDK

Build each variant into its own folder:

```sh
cmake -S . -B build-v82 -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE=$NDK/build/cmake/android.toolchain.cmake \
  -DANDROID_ABI=arm64-v8a -DANDROID_PLATFORM=android-24 \
  -DANDROID_STL=c++_static -DCMAKE_BUILD_TYPE=Release \
  -DWHISPER_SOURCE=/path/to/whisper.cpp \
  -DMT_WHISPER_NAME=mt_whisper_v82 \
  -DGGML_CPU_ARM_ARCH=armv8.2-a+dotprod+fp16
cmake --build build-v82 --target mt_whisper_v82
llvm-strip -o ../app/src/main/jniLibs/arm64-v8a/libmt_whisper_v82.so \
  build-v82/libmt_whisper_v82.so
```

Build the plain variant the same way, with `MT_WHISPER_NAME=mt_whisper` and
`GGML_CPU_ARM_ARCH=armv8-a`.

`SpeechNative.kt` picks the variant when it loads, by reading
`/proc/cpuinfo`. A phone that is not 64-bit ARM has neither library, so the
option to hear on the phone is not shown there.
