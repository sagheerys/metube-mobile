// The phone's speech engine: whisper.cpp behind three JNI calls, so the
// app hears a clip's sound without sending it anywhere. Built once into
// prebuilt libraries (see README.md); the Kotlin side is SpeechNative.kt.

#include <jni.h>

#include <atomic>
#include <cstdint>
#include <cstdio>
#include <string>
#include <vector>

#include "whisper.h"

namespace {

std::atomic<bool> g_stop{false};

struct Listener {
    JNIEnv* env;
    jobject target;
    jmethodID onProgress;
};

// A listener that cannot be reached is skipped, never called: a call with
// a missing method stops the whole app, and progress is not worth that.
void on_progress(whisper_context*, whisper_state*, int progress, void* data) {
    auto* l = static_cast<Listener*>(data);
    if (l->onProgress == nullptr) return;
    l->env->CallVoidMethod(l->target, l->onProgress, progress);
    if (l->env->ExceptionCheck()) l->env->ExceptionClear();
}

bool should_stop(void*) { return g_stop.load(); }

// 16 kHz mono 16-bit little-endian samples, as the app's reader writes
// them, turned into the floats the model takes.
bool read_pcm(const char* path, std::vector<float>& out) {
    FILE* f = std::fopen(path, "rb");
    if (f == nullptr) return false;
    std::fseek(f, 0, SEEK_END);
    const long size = std::ftell(f);
    std::fseek(f, 0, SEEK_SET);
    if (size > 0) out.reserve(static_cast<size_t>(size) / sizeof(int16_t));
    std::vector<int16_t> chunk(1 << 16);
    size_t n;
    while ((n = std::fread(chunk.data(), sizeof(int16_t), chunk.size(), f)) > 0) {
        for (size_t i = 0; i < n; i++) out.push_back(chunk[i] / 32768.0f);
    }
    std::fclose(f);
    return true;
}

// The JSON whisper.cpp's own command line writes with -oj, the parts the
// app reads, so one reader serves the desktop's engine and this one.
void put_escaped(std::string& out, const char* text) {
    for (const char* p = text; *p != '\0'; p++) {
        const unsigned char c = static_cast<unsigned char>(*p);
        switch (c) {
            case '"': out += "\\\""; break;
            case '\\': out += "\\\\"; break;
            case '\n': out += "\\n"; break;
            case '\r': out += "\\r"; break;
            case '\t': out += "\\t"; break;
            default:
                if (c < 0x20) {
                    char hex[8];
                    std::snprintf(hex, sizeof hex, "\\u%04x", c);
                    out += hex;
                } else {
                    out += static_cast<char>(c);
                }
        }
    }
}

std::string result_json(whisper_context* ctx, const char* language) {
    std::string out = "{\"result\":{\"language\":\"";
    put_escaped(out, language);
    out += "\"},\"transcription\":[";
    const int n = whisper_full_n_segments(ctx);
    for (int i = 0; i < n; i++) {
        // Segment times come in hundredths of a second.
        const long long from = whisper_full_get_segment_t0(ctx, i) * 10;
        const long long to = whisper_full_get_segment_t1(ctx, i) * 10;
        if (i > 0) out += ',';
        out += "{\"offsets\":{\"from\":" + std::to_string(from) +
               ",\"to\":" + std::to_string(to) + "},\"text\":\"";
        put_escaped(out, whisper_full_get_segment_text(ctx, i));
        out += "\"}";
    }
    out += "]}";
    return out;
}

jbyteArray bytes_of(JNIEnv* env, const std::string& s) {
    jbyteArray out = env->NewByteArray(static_cast<jsize>(s.size()));
    env->SetByteArrayRegion(out, 0, static_cast<jsize>(s.size()),
                            reinterpret_cast<const jbyte*>(s.data()));
    return out;
}

}  // namespace

extern "C" {

// Hears the sound in [pcm] with [model], the voice detector [vad] keeping
// silence and music away from it. Returns the result as UTF-8 JSON bytes:
// bytes rather than a string, since JNI's strings are not quite UTF-8 and
// a model's text can hold anything. An error is "error:<why>".
JNIEXPORT jbyteArray JNICALL
Java_com_yasir_metubesuper_SpeechNative_hear(JNIEnv* env, jclass, jstring model,
                                             jstring vad, jstring pcm,
                                             jstring language, jint threads,
                                             jobject listener) {
    const char* model_path = env->GetStringUTFChars(model, nullptr);
    const char* vad_path = env->GetStringUTFChars(vad, nullptr);
    const char* pcm_path = env->GetStringUTFChars(pcm, nullptr);
    const char* lang = env->GetStringUTFChars(language, nullptr);
    std::string answer;

    std::vector<float> samples;
    whisper_context* ctx = nullptr;
    if (!read_pcm(pcm_path, samples)) {
        answer = "error:audio";
    } else if ((ctx = whisper_init_from_file_with_params(
                    model_path, whisper_context_default_params())) == nullptr) {
        answer = "error:model";
    } else {
        // The command line's defaults, which were measured on the phone:
        // beam search of five, with its fallback to sampling.
        whisper_full_params p = whisper_full_default_params(WHISPER_SAMPLING_BEAM_SEARCH);
        p.greedy.best_of = 5;
        p.beam_search.beam_size = 5;
        p.n_threads = threads;
        p.language = lang;
        p.translate = false;
        p.print_progress = false;
        p.print_realtime = false;
        p.print_timestamps = false;
        p.vad = true;
        p.vad_model_path = vad_path;
        p.vad_params = whisper_vad_default_params();
        jmethodID on = env->GetMethodID(env->GetObjectClass(listener), "onProgress", "(I)V");
        // Looking up a missing method leaves an exception pending, which
        // must be cleared before any other JNI call.
        if (env->ExceptionCheck()) env->ExceptionClear();
        Listener l{env, listener, on};
        p.progress_callback = on_progress;
        p.progress_callback_user_data = &l;
        p.abort_callback = should_stop;
        p.abort_callback_user_data = nullptr;
        const int code = whisper_full(ctx, p, samples.data(), static_cast<int>(samples.size()));
        if (g_stop.load()) {
            answer = "error:cancelled";
        } else if (code != 0) {
            answer = "error:failed";
        } else {
            answer = result_json(ctx, lang);
        }
        whisper_free(ctx);
    }

    env->ReleaseStringUTFChars(model, model_path);
    env->ReleaseStringUTFChars(vad, vad_path);
    env->ReleaseStringUTFChars(pcm, pcm_path);
    env->ReleaseStringUTFChars(language, lang);
    return bytes_of(env, answer);
}

// Clears a stop asked for before: called as a hearing begins, so a stop
// asked for while its sound is still being read is not lost.
JNIEXPORT void JNICALL
Java_com_yasir_metubesuper_SpeechNative_reset(JNIEnv*, jclass) {
    g_stop = false;
}

// Asks a hearing under way to end; it returns "error:cancelled".
JNIEXPORT void JNICALL
Java_com_yasir_metubesuper_SpeechNative_stop(JNIEnv*, jclass) {
    g_stop = true;
}

}  // extern "C"
