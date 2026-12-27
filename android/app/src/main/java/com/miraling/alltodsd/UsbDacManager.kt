package com.miraling.alltodsd

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.hardware.usb.UsbConstants
import android.hardware.usb.UsbDevice
import android.hardware.usb.UsbDeviceConnection
import android.hardware.usb.UsbInterface
import android.hardware.usb.UsbManager
import android.os.Build

/**
 * Discovers external USB Audio Class (UAC1/UAC2) DACs, requests user permission,
 * claims exclusive access to the AudioStreaming interfaces (detaching Android's
 * kernel snd-usb-audio driver so native system audio will not mix into the DAC),
 * and exposes the authorized usbdevfs fd + raw descriptors to the native C++ driver.
 */
object UsbDacManager {

    const val ACTION_USB_PERMISSION = "com.miraling.alltodsd.USB_PERMISSION"

    data class OpenedDac(
        val device: UsbDevice,
        val connection: UsbDeviceConnection,
        val claimedInterfaces: List<UsbInterface>,
        val fd: Int,
        val rawDescriptors: ByteArray
    ) {
        fun close() {
            for (intf in claimedInterfaces) {
                try { connection.releaseInterface(intf) } catch (_: Exception) {}
            }
            try { connection.close() } catch (_: Exception) {}
        }
    }

    fun findAudioDacs(context: Context): List<UsbDevice> {
        val mgr = context.getSystemService(Context.USB_SERVICE) as UsbManager
        return mgr.deviceList.values.filter { isUsbAudioDevice(it) }
    }

    fun isUsbAudioDevice(dev: UsbDevice): Boolean {
        if (dev.deviceClass == UsbConstants.USB_CLASS_AUDIO) return true
        for (i in 0 until dev.interfaceCount) {
            if (dev.getInterface(i).interfaceClass == UsbConstants.USB_CLASS_AUDIO) return true
        }
        return false
    }

    fun deviceLabel(dev: UsbDevice): String {
        val mfg = dev.manufacturerName?.trim().orEmpty()
        val prod = dev.productName?.trim().orEmpty()
        val name = listOf(mfg, prod).filter { it.isNotEmpty() }.joinToString(" ")
        val vidPid = String.format("%04X:%04X", dev.vendorId, dev.productId)
        return if (name.isNotEmpty()) "$name ($vidPid)" else "USB DAC ($vidPid)"
    }

    fun hasPermission(context: Context, dev: UsbDevice): Boolean {
        val mgr = context.getSystemService(Context.USB_SERVICE) as UsbManager
        return mgr.hasPermission(dev)
    }

    fun requestPermission(context: Context, dev: UsbDevice) {
        val mgr = context.getSystemService(Context.USB_SERVICE) as UsbManager
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        val pi = PendingIntent.getBroadcast(
            context, 0, Intent(ACTION_USB_PERMISSION).setPackage(context.packageName), flags
        )
        mgr.requestPermission(dev, pi)
    }

    fun openExclusive(context: Context, dev: UsbDevice): OpenedDac? {
        val mgr = context.getSystemService(Context.USB_SERVICE) as UsbManager
        if (!mgr.hasPermission(dev)) return null
        val conn = mgr.openDevice(dev) ?: return null
        val raw = conn.rawDescriptors ?: run { conn.close(); return null }

        // Force-claim AudioControl & AudioStreaming interfaces so Android's kernel audio driver
        // releases the DAC exclusively to our UAC2 Native DSD driver.
        val claimed = mutableListOf<UsbInterface>()
        for (i in 0 until dev.interfaceCount) {
            val intf = dev.getInterface(i)
            if (intf.interfaceClass == UsbConstants.USB_CLASS_AUDIO) {
                if (conn.claimInterface(intf, true)) {
                    claimed.add(intf)
                }
            }
        }
        return OpenedDac(dev, conn, claimed, conn.fileDescriptor, raw)
    }

    fun probeDeviceSummary(context: Context, dev: UsbDevice): String {
        val mgr = context.getSystemService(Context.USB_SERVICE) as UsbManager
        if (!mgr.hasPermission(dev)) return "尚未授予 USB 权限，请先点击授权。"
        val conn = mgr.openDevice(dev) ?: return "无法打开 USB 设备连接。"
        return try {
            val raw = conn.rawDescriptors ?: return "无法读取 USB 描述符。"
            NativeAudioBridge.nativeProbeUsbDac(raw)
        } finally {
            conn.close()
        }
    }
}
