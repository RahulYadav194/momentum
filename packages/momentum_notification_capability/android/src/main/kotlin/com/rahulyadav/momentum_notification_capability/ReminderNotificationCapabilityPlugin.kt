package com.rahulyadav.momentum_notification_capability

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodChannel

class ReminderNotificationCapabilityPlugin : FlutterPlugin {
    private var channel: MethodChannel? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(
            binding.binaryMessenger,
            CHANNEL_NAME,
        ).also { methodChannel ->
            methodChannel.setMethodCallHandler { call, result ->
                if (call.method != METHOD_GET_RUNTIME_INFO) {
                    result.notImplemented()
                    return@setMethodCallHandler
                }

                val context = binding.applicationContext
                val permissionGranted =
                    Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
                        context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
                        PackageManager.PERMISSION_GRANTED
                result.success(
                    mapOf(
                        "apiLevel" to Build.VERSION.SDK_INT,
                        "permissionGranted" to permissionGranted,
                    ),
                )
            }
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
    }

    private companion object {
        const val CHANNEL_NAME =
            "com.rahulyadav.momentum/notification_capability"
        const val METHOD_GET_RUNTIME_INFO = "getNotificationRuntimeInfo"
    }
}
