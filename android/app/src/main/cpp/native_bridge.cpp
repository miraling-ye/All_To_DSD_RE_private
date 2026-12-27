#include <chrono>
#include <jni.h>
#include <memory>
#include <mutex>
#include <sstream>
#include <string>
#include <vector>

#include "realtime_dsp.h"
#include "uac2_usb_dsd.h"
#include "direct_player.h"

namespace {

struct NativeSession {
    RealtimeDsdEngine dsp;
    UsbNativeDsdOut usbOut;
    std::vector<uint8_t> leftBuf;
    std::vector<uint8_t> rightBuf;
    bool usbActive = false;
    std::string lastError;
};

std::mutex gSessionMu;
std::unique_ptr<NativeSession> gSession;
std::unique_ptr<DirectUsbPlayer> gDirectPlayer;

} // namespace

extern "C" {

JNIEXPORT jstring JNICALL
Java_com_miraling_alltodsd_NativeAudioBridge_nativeProbeUsbDac(
    JNIEnv* env, jobject, jbyteArray rawDescriptors)
{
    if (!rawDescriptors) return env->NewStringUTF("无 USB 描述符数据");
    jsize len = env->GetArrayLength(rawDescriptors);
    jbyte* ptr = env->GetByteArrayElements(rawDescriptors, nullptr);
    Uac2DeviceInfo info = parseUac2Descriptors(reinterpret_cast<const uint8_t*>(ptr), (size_t)len);
    env->ReleaseByteArrayElements(rawDescriptors, ptr, JNI_ABORT);
    return env->NewStringUTF(info.summary.c_str());
}

JNIEXPORT jstring JNICALL
Java_com_miraling_alltodsd_NativeAudioBridge_nativeStartRealtime(
    JNIEnv* env, jobject,
    jint usbFd, jbyteArray rawDescriptors,
    jint inRate, jint channels,
    jint dsdMult, jint jm21Mode, jboolean useJm21, jint wireFmt)
{
    std::lock_guard<std::mutex> lk(gSessionMu);
    if (gSession) {
        gSession->usbOut.stop();
        gSession.reset();
    }

    auto sess = std::make_unique<NativeSession>();
    sess->dsp.init(inRate, channels, dsdMult, jm21Mode, useJm21 != JNI_FALSE);

    if (!rawDescriptors || usbFd < 0) {
        return env->NewStringUTF("ERROR: 未检测到已授权的外置 USB 解码器");
    }

    jsize len = env->GetArrayLength(rawDescriptors);
    jbyte* ptr = env->GetByteArrayElements(rawDescriptors, nullptr);

    UsbDsdWireFormat fmt = UsbDsdWireFormat::NativeU32BE;
    if (wireFmt == 1) fmt = UsbDsdWireFormat::NativeU32LE;
    else if (wireFmt == 2) fmt = UsbDsdWireFormat::DoP_v11;

    std::string err;
    bool ok = sess->usbOut.start(
        usbFd, reinterpret_cast<const uint8_t*>(ptr), (size_t)len,
        dsdMult, fmt, sess->dsp.isMsbFirst(), &err);
    env->ReleaseByteArrayElements(rawDescriptors, ptr, JNI_ABORT);

    if (!ok) {
        return env->NewStringUTF(("ERROR: " + err).c_str());
    }

    sess->usbActive = true;
    std::string activeInfo = sess->usbOut.activeInfo();
    gSession = std::move(sess);
    return env->NewStringUTF(activeInfo.c_str());
}

JNIEXPORT jint JNICALL
Java_com_miraling_alltodsd_NativeAudioBridge_nativeFeedPcmFloat(
    JNIEnv* env, jobject, jfloatArray pcm, jint frames)
{
    if (!pcm || frames <= 0) return 0;
    std::lock_guard<std::mutex> lk(gSessionMu);
    if (!gSession || !gSession->usbActive) return -1;

    jfloat* ptr = env->GetFloatArrayElements(pcm, nullptr);
    size_t bytesPerCh = gSession->dsp.process(ptr, (size_t)frames, gSession->leftBuf, gSession->rightBuf);
    env->ReleaseFloatArrayElements(pcm, ptr, JNI_ABORT);

    if (bytesPerCh > 0) {
        gSession->usbOut.pushDsd(gSession->leftBuf.data(), gSession->rightBuf.data(), bytesPerCh);
    }
    return (jint)bytesPerCh;
}

JNIEXPORT jstring JNICALL
Java_com_miraling_alltodsd_NativeAudioBridge_nativeGetStats(JNIEnv* env, jobject) {
    std::lock_guard<std::mutex> lk(gSessionMu);
    if (!gSession || !gSession->usbActive) {
        return env->NewStringUTF("已停止");
    }
    std::ostringstream ss;
    double mb = (double)gSession->usbOut.bytesSent() / 1048576.0;
    double bufKb = (double)gSession->usbOut.bufferedBytes() / 1024.0;
    ss << gSession->usbOut.activeInfo()
       << "\n已推流: " << (int)(mb * 100) / 100.0 << " MiB"
       << " | 缓冲: " << (int)bufKb << " KiB"
       << " | 静音补帧: " << gSession->usbOut.underruns();
    return env->NewStringUTF(ss.str().c_str());
}

JNIEXPORT void JNICALL
Java_com_miraling_alltodsd_NativeAudioBridge_nativeStopRealtime(JNIEnv*, jobject) {
    std::lock_guard<std::mutex> lk(gSessionMu);
    if (gSession) {
        gSession->usbOut.stop();
        gSession.reset();
    }
}

JNIEXPORT jstring JNICALL
Java_com_miraling_alltodsd_NativeAudioBridge_nativeStartDirectPlay(
    JNIEnv* env, jobject,
    jint fileFd, jint usbFd, jbyteArray rawDescriptors,
    jint dsdMult, jint jm21Mode, jboolean useJm21, jint wireFmt)
{
    std::lock_guard<std::mutex> lk(gSessionMu);
    if (gSession) { gSession->usbOut.stop(); gSession.reset(); }
    if (gDirectPlayer) { gDirectPlayer->stop(); gDirectPlayer.reset(); }

    if (!rawDescriptors || usbFd < 0 || fileFd < 0) {
        return env->NewStringUTF("ERROR: 请先选择无损音频并授权外置 USB 解码器");
    }

    jsize len = env->GetArrayLength(rawDescriptors);
    jbyte* ptr = env->GetByteArrayElements(rawDescriptors, nullptr);
    UsbDsdWireFormat fmt = UsbDsdWireFormat::NativeU32BE;
    if (wireFmt == 1) fmt = UsbDsdWireFormat::NativeU32LE;
    else if (wireFmt == 2) fmt = UsbDsdWireFormat::DoP_v11;

    auto player = std::make_unique<DirectUsbPlayer>();
    std::string err;
    bool ok = player->start(fileFd, usbFd, reinterpret_cast<const uint8_t*>(ptr), (size_t)len,
                            dsdMult, jm21Mode, useJm21 != JNI_FALSE, fmt, &err);
    env->ReleaseByteArrayElements(rawDescriptors, ptr, JNI_ABORT);

    if (!ok) {
        return env->NewStringUTF(("ERROR: " + err).c_str());
    }
    std::string st = player->statsText();
    gDirectPlayer = std::move(player);
    return env->NewStringUTF(st.c_str());
}

JNIEXPORT jboolean JNICALL
Java_com_miraling_alltodsd_NativeAudioBridge_nativeToggleDirectPause(JNIEnv*, jobject) {
    std::lock_guard<std::mutex> lk(gSessionMu);
    if (!gDirectPlayer || !gDirectPlayer->isRunning()) return JNI_FALSE;
    bool next = !gDirectPlayer->isPaused();
    gDirectPlayer->setPaused(next);
    return next ? JNI_TRUE : JNI_FALSE;
}

JNIEXPORT jboolean JNICALL
Java_com_miraling_alltodsd_NativeAudioBridge_nativeIsDirectRunning(JNIEnv*, jobject) {
    std::lock_guard<std::mutex> lk(gSessionMu);
    return (gDirectPlayer && gDirectPlayer->isRunning()) ? JNI_TRUE : JNI_FALSE;
}

JNIEXPORT jstring JNICALL
Java_com_miraling_alltodsd_NativeAudioBridge_nativeGetDirectStats(JNIEnv* env, jobject) {
    std::lock_guard<std::mutex> lk(gSessionMu);
    if (!gDirectPlayer) return env->NewStringUTF("未启动零 SRC 直通播放");
    return env->NewStringUTF(gDirectPlayer->statsText().c_str());
}

JNIEXPORT jintArray JNICALL
Java_com_miraling_alltodsd_NativeAudioBridge_nativeGetDirectFormat(JNIEnv* env, jobject) {
    std::lock_guard<std::mutex> lk(gSessionMu);
    jint vals[2] = { 0, 0 };
    if (gDirectPlayer) {
        vals[0] = gDirectPlayer->srcRate();
        vals[1] = gDirectPlayer->srcBits();
    }
    jintArray arr = env->NewIntArray(2);
    env->SetIntArrayRegion(arr, 0, 2, vals);
    return arr;
}

JNIEXPORT void JNICALL
Java_com_miraling_alltodsd_NativeAudioBridge_nativeStopDirectPlay(JNIEnv*, jobject) {
    std::lock_guard<std::mutex> lk(gSessionMu);
    if (gDirectPlayer) {
        gDirectPlayer->stop();
        gDirectPlayer.reset();
    }
}

JNIEXPORT jstring JNICALL
Java_com_miraling_alltodsd_NativeAudioBridge_nativeBenchmarkDsp(JNIEnv* env, jobject, jint dsdMult) {
    RealtimeDsdEngine eng;
    eng.init(48000, 2, dsdMult, 0, true);
    const size_t chunk = 1024;
    const int iters = 94; // ~2.0 seconds of 48kHz stereo audio
    std::vector<float> pcm(chunk * 2, 0.125f);
    std::vector<uint8_t> outL, outR;
    auto t0 = std::chrono::steady_clock::now();
    size_t totalBytes = 0;
    for (int i = 0; i < iters; ++i) {
        totalBytes += eng.process(pcm.data(), chunk, outL, outR);
    }
    double dt = std::chrono::duration<double>(std::chrono::steady_clock::now() - t0).count();
    double audioSec = (double)(chunk * (size_t)iters) / 48000.0;
    char buf[192];
    std::snprintf(buf, sizeof(buf), "BENCH DSD%d (48k->JM21 NEON): %.3fs for %.2fs audio (%.2fx realtime, %zu B/ch)",
                  dsdMult, dt, audioSec, audioSec / (dt > 1e-6 ? dt : 1e-6), totalBytes);
    return env->NewStringUTF(buf);
}

} // extern "C"
