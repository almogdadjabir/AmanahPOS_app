package com.amanapos

import android.os.Build
import android.provider.Settings
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private val channelName = "amana_pos/device_info"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // "Yes, close the app". SystemNavigator.pop() is not enough here: through
        // a FragmentActivity it only sends the launcher task to the background
        // on Android 12+.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "amana_pos/app"
        ).setMethodCallHandler { call, result ->
            if (call.method == "exit") {
                result.success(null)
                finishAndRemoveTask()
            } else {
                result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            channelName
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getDeviceId" -> {
                    result.success(getDeviceInfo())
                }

                "getAppVersion" -> {
                    result.success(getAppVersion())
                }

                "getBuildNumber" -> {
                    result.success(getBuildNumber())
                }

                "getSdkInt" -> {
                    result.success(Build.VERSION.SDK_INT)
                }

                "getDeviceMeta" -> {
                    result.success(
                        mapOf(
                            "deviceId" to getDeviceInfo(),
                            "appVersion" to getAppVersion(),
                            "buildNumber" to getBuildNumber(),
                            "platform" to "android",
                            "manufacturer" to Build.MANUFACTURER,
                            "model" to Build.MODEL,
                            "marketName" to getMarketName()
                        )
                    )
                }

                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    private fun getDeviceInfo(): String {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            try {
                Build.getSerial()
            } catch (e: SecurityException) {
                getAndroidId()
            } catch (e: Exception) {
                getAndroidId()
            }
        } else {
            @Suppress("DEPRECATION")
            val serial = Build.SERIAL
            if (serial.isNullOrBlank() || serial == Build.UNKNOWN) {
                getAndroidId()
            } else {
                serial
            }
        }
    }

    /// OEM marketing name ("Redmi Note 12", "HUAWEI P40"); Build.MODEL is a
    /// build code on Xiaomi / Huawei / Oppo. Empty when the phone has none.
    private fun getMarketName(): String {
        val keys = listOf(
            "ro.product.marketname",
            "ro.config.marketing_name",
            "ro.vendor.oplus.market.name",
            "ro.product.vendor.marketname",
            "ro.product.odm.marketname",
            "ro.product.system.marketname"
        )
        for (key in keys) {
            val v = readSystemProp(key)
            if (v.isNotBlank()) return v
        }
        return ""
    }

    private fun readSystemProp(key: String): String {
        return try {
            val cls = Class.forName("android.os.SystemProperties")
            (cls.getMethod("get", String::class.java, String::class.java)
                .invoke(null, key, "") as? String ?: "").trim()
        } catch (e: Throwable) {
            ""
        }
    }

    private fun getAndroidId(): String {
        return try {
            Settings.Secure.getString(
                contentResolver,
                Settings.Secure.ANDROID_ID
            ) ?: ""
        } catch (e: Exception) {
            ""
        }
    }

    private fun getAppVersion(): String {
        return try {
            val packageInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getPackageInfo(
                    packageName,
                    PackageManager.PackageInfoFlags.of(0)
                )
            } else {
                @Suppress("DEPRECATION")
                packageManager.getPackageInfo(packageName, 0)
            }

            packageInfo.versionName ?: ""
        } catch (e: Exception) {
            ""
        }
    }

    private fun getBuildNumber(): String {
        return try {
            val packageInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getPackageInfo(
                    packageName,
                    PackageManager.PackageInfoFlags.of(0)
                )
            } else {
                @Suppress("DEPRECATION")
                packageManager.getPackageInfo(packageName, 0)
            }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                packageInfo.longVersionCode.toString()
            } else {
                @Suppress("DEPRECATION")
                packageInfo.versionCode.toString()
            }
        } catch (e: Exception) {
            ""
        }
    }
}