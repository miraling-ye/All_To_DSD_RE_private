#include <jni.h>
#include <memory>
#include <mutex>
#include <sstream>
#include <string>
#include <vector>

#include "realtime_dsp.h"
#include "uac2_usb_dsd.h"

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

} // extern "C"
