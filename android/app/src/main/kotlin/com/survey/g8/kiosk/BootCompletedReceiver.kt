package com.survey.g8.kiosk

import android.app.admin.DevicePolicyManager
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.provider.Settings

class BootCompletedReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        if (action != Intent.ACTION_BOOT_COMPLETED &&
            action != Intent.ACTION_LOCKED_BOOT_COMPLETED &&
            action != Intent.ACTION_MY_PACKAGE_REPLACED
        ) {
            return
        }
        if (!KioskPreferenceStore.isEnabled(context)) {
            return
        }

        val dpm = context.getSystemService(Context.DEVICE_POLICY_SERVICE) as? DevicePolicyManager
        val admin = SurveyDeviceAdminReceiver.getComponentName(context)

        try {
            if (dpm?.isDeviceOwnerApp(context.packageName) == true) {
                dpm.setLockTaskPackages(admin, arrayOf(context.packageName))
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                    dpm.setLockTaskFeatures(admin, DevicePolicyManager.LOCK_TASK_FEATURE_NONE)
                }
                val filter = IntentFilter(Intent.ACTION_MAIN).apply {
                    addCategory(Intent.CATEGORY_HOME)
                    addCategory(Intent.CATEGORY_DEFAULT)
                }
                dpm.addPersistentPreferredActivity(
                    admin,
                    filter,
                    ComponentName(context, com.survey.g8.MainActivity::class.java),
                )
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    dpm.setStatusBarDisabled(admin, true)
                    dpm.setKeyguardDisabled(admin, true)
                }
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                    dpm.setSystemSetting(
                        admin,
                        Settings.System.SCREEN_BRIGHTNESS_MODE,
                        Settings.System.SCREEN_BRIGHTNESS_MODE_MANUAL.toString(),
                    )
                    dpm.setSystemSetting(admin, Settings.System.SCREEN_BRIGHTNESS, "255")
                }
                KioskNetworkManager.applyManagedWifiPolicy(dpm, admin)
            }
        } catch (_: SecurityException) {
            // Device owner not configured yet.
        } catch (_: IllegalArgumentException) {
            // Defensive catch for invalid admin component.
        }
        KioskNetworkManager.forceConnectToManagedWifi(context)
        KioskNetworkManager.forceMobileDataEnabled(context)

        val launchIntent = Intent(context, com.survey.g8.MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK)
            this.action = Intent.ACTION_MAIN
            addCategory(Intent.CATEGORY_HOME)
            addCategory(Intent.CATEGORY_DEFAULT)
        }
        context.startActivity(launchIntent)
    }
}
