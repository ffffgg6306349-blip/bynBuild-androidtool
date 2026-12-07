package com.salahiyati.salahiyati

import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.content.pm.PermissionInfo
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.salahiyati/control"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getApps" -> {
                        try {
                            result.success(readApps())
                        } catch (e: Exception) {
                            result.error("READ_FAILED", e.localizedMessage ?: "Unable to read apps", null)
                        }
                    }
                    "openSettings" -> {
                        val packageName = call.argument<String>("packageName")
                        if (packageName.isNullOrBlank()) {
                            result.error("BAD_ARGUMENT", "Missing package name", null)
                        } else {
                            try {
                                val intent = Intent(
                                    Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                    Uri.parse("package:$packageName")
                                )
                                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                startActivity(intent)
                                result.success(true)
                            } catch (e: Exception) {
                                result.error("SETTINGS_FAILED", e.localizedMessage, null)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    @Suppress("DEPRECATION")
    private fun readApps(): List<Map<String, Any>> {
        val pm = packageManager
        val installed = if (Build.VERSION.SDK_INT >= 33) {
            pm.getInstalledApplications(PackageManager.ApplicationInfoFlags.of(0))
        } else {
            pm.getInstalledApplications(0)
        }

        return installed
            .filter { (it.flags and android.content.pm.ApplicationInfo.FLAG_SYSTEM) == 0 }
            .mapNotNull { app ->
                try {
                    val info: PackageInfo = if (Build.VERSION.SDK_INT >= 33) {
                        pm.getPackageInfo(
                            app.packageName,
                            PackageManager.PackageInfoFlags.of(PackageManager.GET_PERMISSIONS.toLong())
                        )
                    } else {
                        pm.getPackageInfo(app.packageName, PackageManager.GET_PERMISSIONS)
                    }

                    val grantedSensitive = mutableListOf<String>()
                    val requested = info.requestedPermissions ?: emptyArray()
                    val flags = info.requestedPermissionsFlags ?: IntArray(requested.size)
                    requested.forEachIndexed { index, permission ->
                        val granted = index < flags.size &&
                            (flags[index] and PackageInfo.REQUESTED_PERMISSION_GRANTED) != 0
                        if (granted) {
                            try {
                                val permissionInfo = if (Build.VERSION.SDK_INT >= 33) {
                                    pm.getPermissionInfo(permission, PackageManager.PermissionInfoFlags.of(0))
                                } else {
                                    pm.getPermissionInfo(permission, 0)
                                }
                                if ((permissionInfo.protectionLevel and PermissionInfo.PROTECTION_DANGEROUS) != 0) {
                                    grantedSensitive.add(permission)
                                }
                            } catch (_: PackageManager.NameNotFoundException) {
                                // Permission may be provided by another package or unavailable on this OS.
                            }
                        }
                    }

                    mapOf(
                        "name" to (pm.getApplicationLabel(app).toString().ifBlank { app.packageName }),
                        "packageName" to app.packageName,
                        "permissions" to grantedSensitive.distinct().sorted()
                    )
                } catch (_: Exception) {
                    null
                }
            }
    }
}
