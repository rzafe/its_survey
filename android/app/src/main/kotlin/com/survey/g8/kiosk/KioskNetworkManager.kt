package com.survey.g8.kiosk

import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.net.wifi.WifiConfiguration
import android.net.wifi.WifiManager
import android.net.wifi.WifiNetworkSuggestion
import android.os.Build
import android.provider.Settings

object KioskNetworkManager {
    private const val TARGET_SSID = "G8 Converge 5G"
    private const val TARGET_PASSWORD = "@g8research2026!"

    // Not exposed as a public constant in android.provider.Settings.Global
    private const val GLOBAL_MOBILE_DATA = "mobile_data"

    fun applyManagedWifiPolicy(dpm: DevicePolicyManager, admin: ComponentName) {
        try {
            dpm.setGlobalSetting(admin, Settings.Global.WIFI_ON, "1")
            dpm.setGlobalSetting(admin, GLOBAL_MOBILE_DATA, "1")
            dpm.setGlobalSetting(admin, Settings.Global.AIRPLANE_MODE_ON, "0")
        } catch (_: SecurityException) {
            // Ignore on non-device-owner builds.
        } catch (_: IllegalArgumentException) {
            // Ignore invalid policy states on custom OEM ROMs.
        }
    }

    /** Re-enables mobile data and disables airplane mode via DPM (device-owner only). */
    fun forceMobileDataEnabled(context: Context) {
        val dpm = context.getSystemService(Context.DEVICE_POLICY_SERVICE) as? DevicePolicyManager
            ?: return

        val admin = SurveyDeviceAdminReceiver.getComponentName(context)

        try {
            if (dpm.isDeviceOwnerApp(context.packageName)) {
                dpm.setGlobalSetting(admin, GLOBAL_MOBILE_DATA, "1")
                dpm.setGlobalSetting(admin, Settings.Global.AIRPLANE_MODE_ON, "0")
            }
        } catch (_: SecurityException) {
            // Restricted on many builds.
        } catch (_: IllegalArgumentException) {
            // Some OEM ROMs may reject unsupported settings.
        }
    }

    fun forceConnectToManagedWifi(context: Context) {
        @Suppress("DEPRECATION")
        val wifiManager =
            context.applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager
                ?: return

        try {
            enableWifiIfNeeded(wifiManager)

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                connectUsingSuggestion(wifiManager)
            } else {
                connectUsingLegacyConfig(wifiManager)
            }

            @Suppress("DEPRECATION")
            wifiManager.reconnect()
        } catch (_: SecurityException) {
            // Missing permission or restricted by system policy.
        }
    }

    @Suppress("DEPRECATION")
    private fun enableWifiIfNeeded(wifiManager: WifiManager) {
        if (!wifiManager.isWifiEnabled) {
            wifiManager.isWifiEnabled = true
        }
    }

    private fun connectUsingSuggestion(wifiManager: WifiManager) {
        val suggestion = WifiNetworkSuggestion.Builder()
            .setSsid(TARGET_SSID)
            .setWpa2Passphrase(TARGET_PASSWORD)
            .setIsAppInteractionRequired(false)
            .setIsUserInteractionRequired(false)
            .build()

        // Best effort cleanup of prior suggestion(s)
        wifiManager.removeNetworkSuggestions(listOf(suggestion))

        val status = wifiManager.addNetworkSuggestions(listOf(suggestion))
        if (status != WifiManager.STATUS_NETWORK_SUGGESTIONS_SUCCESS &&
            status != WifiManager.STATUS_NETWORK_SUGGESTIONS_ERROR_ADD_DUPLICATE
        ) {
            return
        }

        @Suppress("DEPRECATION")
        wifiManager.disconnect()
    }

    @Suppress("DEPRECATION")
    private fun connectUsingLegacyConfig(wifiManager: WifiManager) {
        val quotedSsid = "\"$TARGET_SSID\""
        val quotedPassphrase = "\"$TARGET_PASSWORD\""

        val existingId = wifiManager.configuredNetworks
            ?.firstOrNull { it.SSID == quotedSsid }
            ?.networkId
            ?: -1

        val networkId = if (existingId >= 0) {
            existingId
        } else {
            val config = WifiConfiguration().apply {
                SSID = quotedSsid
                preSharedKey = quotedPassphrase
                allowedKeyManagement.set(WifiConfiguration.KeyMgmt.WPA_PSK)
                status = WifiConfiguration.Status.ENABLED
                priority = Int.MAX_VALUE
            }
            wifiManager.addNetwork(config)
        }

        if (networkId >= 0) {
            wifiManager.disconnect()
            wifiManager.enableNetwork(networkId, true)
        }
    }
}