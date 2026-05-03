package com.survey.g8

import android.Manifest
import android.app.ActivityManager
import android.app.Activity
import android.app.PendingIntent
import android.app.admin.DevicePolicyManager
import android.content.ActivityNotFoundException
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ActivityInfo
import android.content.pm.PackageManager
import android.content.pm.PackageInstaller
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.wifi.WifiManager
import android.net.wifi.WifiNetworkSuggestion
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.view.View
import android.view.WindowInsets
import android.view.WindowInsetsController
import com.survey.g8.kiosk.KioskNetworkManager
import com.survey.g8.kiosk.KioskPreferenceStore
import com.survey.g8.kiosk.SurveyDeviceAdminReceiver
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import androidx.core.content.ContextCompat

class MainActivity : FlutterActivity() {
    private val kioskChannel = "com.survey.g8/kiosk"
    private val wifiQrChannel = "wifi_qr_connector"
    private val addWifiNetworkRequestCode = 4107

    private var kioskEnabled = true
    private var wifiQrOnboardingActive = false
    private var allowWifiForceReconnect = true
    private var allowMobileDataForceReconnect = false
    private var pendingAddWifiResult: MethodChannel.Result? = null
    private var pendingAddWifiSsid: String? = null

    /** Re-enables WiFi the moment the system tries to turn it off. */
    private val wifiStateReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (!kioskEnabled || wifiQrOnboardingActive) return
            if (!allowWifiForceReconnect) return

            val state = intent.getIntExtra(
                WifiManager.EXTRA_WIFI_STATE,
                WifiManager.WIFI_STATE_UNKNOWN,
            )
            if (state == WifiManager.WIFI_STATE_DISABLED ||
                state == WifiManager.WIFI_STATE_DISABLING
            ) {
                KioskNetworkManager.forceConnectToManagedWifi(this@MainActivity)
            }
        }
    }

    /** Re-enables mobile data and turns off airplane mode if it gets activated. */
    private val airplaneModeReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (!kioskEnabled) return
            if (!allowMobileDataForceReconnect) return

            KioskNetworkManager.forceMobileDataEnabled(context)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_PORTRAIT

        kioskEnabled = KioskPreferenceStore.isEnabled(this)

        if (kioskEnabled) {
            applyImmersiveUi()
            ensureLockTaskIfPermitted()
        } else {
            restoreDefaultWindowState()
            stopKiosk()
        }
    }

    override fun onStart() {
        super.onStart()
        registerReceiver(
            wifiStateReceiver,
            IntentFilter(WifiManager.WIFI_STATE_CHANGED_ACTION),
        )
        registerReceiver(
            airplaneModeReceiver,
            IntentFilter(Intent.ACTION_AIRPLANE_MODE_CHANGED),
        )
    }

    override fun onStop() {
        super.onStop()
        try { unregisterReceiver(wifiStateReceiver) } catch (_: Exception) {}
        try { unregisterReceiver(airplaneModeReceiver) } catch (_: Exception) {}
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)

        if (requestCode != addWifiNetworkRequestCode) {
            return
        }

        val pendingResult = pendingAddWifiResult
        val pendingSsid = pendingAddWifiSsid

        pendingAddWifiResult = null
        pendingAddWifiSsid = null

        if (pendingResult == null || pendingSsid.isNullOrBlank()) {
            return
        }

        if (resultCode != Activity.RESULT_OK) {
            pendingResult.success(
                mapOf(
                    "status" to false,
                    "stage" to "user_cancelled_add_network",
                    "message" to "Wi-Fi setup was canceled"
                )
            )
            return
        }

        val addResults = data?.getIntegerArrayListExtra(Settings.EXTRA_WIFI_NETWORK_RESULT_LIST)
        val addResult = addResults?.firstOrNull()
        val networkSaved =
            addResult == null ||
                addResult == Settings.ADD_WIFI_RESULT_SUCCESS ||
                addResult == Settings.ADD_WIFI_RESULT_ALREADY_EXISTS

        if (!networkSaved) {
            pendingResult.success(
                mapOf(
                    "status" to false,
                    "stage" to "add_network_failed",
                    "message" to "Android could not save the Wi-Fi network"
                )
            )
            return
        }

        waitAndReportStatus(
            ssid = pendingSsid,
            result = pendingResult,
            notJoinedStage = "saved_network_not_joined",
            notJoinedMessage =
                "Wi-Fi network was saved. If Android does not switch automatically, open Wi-Fi settings and select \"$pendingSsid\"."
        )
    }

    @Suppress("DEPRECATION")
    override fun onBackPressed() {
        if (!kioskEnabled || !isLockTaskActive()) {
            super.onBackPressed()
        }
        // Ignore back press while kiosk is active.
    }

    override fun onResume() {
        super.onResume()
        if (kioskEnabled) {
            applyImmersiveUi()
            ensureLockTaskIfPermitted()
        } else {
            restoreDefaultWindowState()
            stopKiosk()
        }
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) {
            if (kioskEnabled) {
                applyImmersiveUi()
            } else {
                restoreDefaultWindowState()
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, kioskChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isDeviceOwner" -> result.success(isDeviceOwner())
                    "isDeviceAdminActive" -> result.success(isAdminActive())
                    "isKioskActive" -> result.success(isLockTaskActive())
                    "isKioskEnabled" -> result.success(kioskEnabled)
                    "setKioskEnabled" -> {
                        val enabled = call.argument<Boolean>("enabled")
                        if (enabled == null) {
                            result.error("ARGUMENT_ERROR", "Missing `enabled` boolean.", null)
                        } else {
                            kioskEnabled = enabled
                            KioskPreferenceStore.setEnabled(this, enabled)
                            if (enabled) {
                                result.success(startKiosk())
                            } else {
                                result.success(stopKiosk())
                            }
                        }
                    }
                    "startKiosk" -> result.success(startKiosk())
                    "stopKiosk" -> result.success(stopKiosk())
                    "openWifiQrScanner" -> result.success(openWifiQrScanner())
                    "openMobileDataSettings" -> result.success(openMobileDataSettings())
                    "setWifiEnabled" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        result.success(setWifiState(enabled))
                    }
                    "setMobileDataEnabled" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        result.success(setMobileDataState(enabled))
                    }
                    "isWifiEnabled" -> result.success(getWifiState())
                    "isMobileDataEnabled" -> result.success(getMobileDataState())
                    "hasSimCard" -> result.success(hasSimCard())
                    "installApk" -> {
                        val apkPath = call.argument<String>("apkPath") ?: ""
                        installApk(apkPath, result)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, wifiQrChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "connectWifiQr" -> {
                        val ssid = call.argument<String>("ssid").orEmpty()
                        val password = call.argument<String>("password").orEmpty()
                        val security = call.argument<String>("security").orEmpty()
                        val hidden = call.argument<Boolean>("hidden") ?: false

                        connectWifiQr(
                            ssid = ssid,
                            password = password,
                            security = security,
                            hidden = hidden,
                            result = result
                        )
                    }

                    "getWifiStatus" -> {
                        result.success(getCurrentWifiStatus())
                    }

                    "getAvailableWifiSsids" -> {
                        result.success(getAvailableWifiSsids())
                    }

                    "openWifiSettings" -> {
                        result.success(openWifiSettings())
                    }

                    "finishWifiQrOnboarding" -> {
                        val resumeManagedWifi = call.argument<Boolean>("resumeManagedWifi") ?: true
                        wifiQrOnboardingActive = false

                        if (resumeManagedWifi && kioskEnabled) {
                            forceWifiEnabledAndReconnect()
                        }

                        result.success(
                            mapOf(
                                "status" to true,
                                "message" to "Wi-Fi QR onboarding finished",
                                "resumeManagedWifi" to resumeManagedWifi
                            )
                        )
                    }

                    "isWifiQrOnboardingActive" -> {
                        result.success(wifiQrOnboardingActive)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun startKiosk(): Boolean {
        if (!kioskEnabled) {
            return false
        }

        val dpm = devicePolicyManager() ?: return false
        val admin = adminComponent()

        try {
            if (dpm.isDeviceOwnerApp(packageName)) {
                dpm.setLockTaskPackages(admin, arrayOf(packageName))
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                    dpm.setLockTaskFeatures(admin, DevicePolicyManager.LOCK_TASK_FEATURE_NONE)
                }
                pinAsHomeApp(dpm, admin)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    dpm.setStatusBarDisabled(admin, true)
                    dpm.setKeyguardDisabled(admin, true)
                }
                enforceManagedBrightnessAndWifi(dpm, admin)
            }

            if (dpm.isLockTaskPermitted(packageName) && !isLockTaskActive()) {
                startLockTask()
            }

            applyImmersiveUi()

            if (!wifiQrOnboardingActive) {
                forceWifiEnabledAndReconnect()
            }
        } catch (_: SecurityException) {
            return false
        } catch (_: IllegalArgumentException) {
            return false
        }

        return isLockTaskActive()
    }

    private fun stopKiosk(): Boolean {
        val dpm = devicePolicyManager()
        val admin = adminComponent()

        try {
            if (isLockTaskActive()) {
                stopLockTask()
            }

            if (dpm != null && dpm.isDeviceOwnerApp(packageName) && Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                dpm.setStatusBarDisabled(admin, false)
                dpm.setKeyguardDisabled(admin, false)

                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                    dpm.setLockTaskFeatures(
                        admin,
                        DevicePolicyManager.LOCK_TASK_FEATURE_HOME or
                                DevicePolicyManager.LOCK_TASK_FEATURE_OVERVIEW or
                                DevicePolicyManager.LOCK_TASK_FEATURE_NOTIFICATIONS or
                                DevicePolicyManager.LOCK_TASK_FEATURE_SYSTEM_INFO or
                                DevicePolicyManager.LOCK_TASK_FEATURE_GLOBAL_ACTIONS or
                                DevicePolicyManager.LOCK_TASK_FEATURE_KEYGUARD
                    )
                }

                dpm.clearPackagePersistentPreferredActivities(admin, packageName)
            }
        } catch (_: SecurityException) {
            return false
        }

        restoreDefaultWindowState()
        return !isLockTaskActive()
    }

    private fun ensureLockTaskIfPermitted() {
        if (!kioskEnabled) return

        val dpm = devicePolicyManager() ?: return
        val admin = adminComponent()

        try {
            if (dpm.isDeviceOwnerApp(packageName)) {
                dpm.setLockTaskPackages(admin, arrayOf(packageName))
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                    dpm.setLockTaskFeatures(admin, DevicePolicyManager.LOCK_TASK_FEATURE_NONE)
                }
                pinAsHomeApp(dpm, admin)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    dpm.setStatusBarDisabled(admin, true)
                    dpm.setKeyguardDisabled(admin, true)
                }
                enforceManagedBrightnessAndWifi(dpm, admin)
            }

            if (dpm.isLockTaskPermitted(packageName) && !isLockTaskActive()) {
                startLockTask()
            }

            if (!wifiQrOnboardingActive) {
                forceWifiEnabledAndReconnect()
            }
        } catch (_: SecurityException) {
            // Ignore on non-device-owner builds.
        } catch (_: IllegalArgumentException) {
            // Defensive guard for invalid admin component.
        }
    }

    private fun applyImmersiveUi() {
        // Disabled: keep status bar visible instead of immersive auto-hide.
        // if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
        //     window.setDecorFitsSystemWindows(false)
        //     window.insetsController?.let { controller ->
        //         controller.hide(WindowInsets.Type.statusBars() or WindowInsets.Type.navigationBars())
        //         controller.systemBarsBehavior =
        //             WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
        //     }
        //     return
        // }
        //
        // @Suppress("DEPRECATION")
        // window.decorView.systemUiVisibility =
        //     (View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
        //             or View.SYSTEM_UI_FLAG_LAYOUT_STABLE
        //             or View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
        //             or View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN
        //             or View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
        //             or View.SYSTEM_UI_FLAG_FULLSCREEN)
    }

    private fun restoreDefaultWindowState() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            window.setDecorFitsSystemWindows(true)
            window.insetsController?.show(WindowInsets.Type.statusBars() or WindowInsets.Type.navigationBars())
        } else {
            @Suppress("DEPRECATION")
            window.decorView.systemUiVisibility = View.SYSTEM_UI_FLAG_VISIBLE
        }
    }

    private fun enforceManagedBrightnessAndWifi(dpm: DevicePolicyManager, admin: ComponentName) {
        try {
            if (!wifiQrOnboardingActive) {
                KioskNetworkManager.applyManagedWifiPolicy(dpm, admin)
            }
        } catch (_: SecurityException) {
            // Ignore if policy cannot be applied on non-device-owner builds.
        } catch (_: IllegalArgumentException) {
            // Ignore invalid setting values on OEM-skinned ROMs.
        }
    }

    private fun forceWifiEnabledAndReconnect() {
        if (wifiQrOnboardingActive) return
        
        if (allowWifiForceReconnect) {
            KioskNetworkManager.forceConnectToManagedWifi(this)
        }
        if (allowMobileDataForceReconnect) {
            KioskNetworkManager.forceMobileDataEnabled(this)
        }
    }

    private fun pinAsHomeApp(dpm: DevicePolicyManager, admin: ComponentName) {
        val filter = IntentFilter(Intent.ACTION_MAIN).apply {
            addCategory(Intent.CATEGORY_HOME)
            addCategory(Intent.CATEGORY_DEFAULT)
        }
        val activity = ComponentName(this, MainActivity::class.java)
        dpm.addPersistentPreferredActivity(admin, filter, activity)
    }

    private fun openWifiQrScanner(): Boolean {
        if (isLockTaskActive()) {
            stopKiosk()
        }

        val wifiSettingsIntent = Intent(Settings.ACTION_WIFI_SETTINGS).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }

        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val scanIntent = Intent("android.settings.WIFI_DPP_CONFIGURATOR_QR_CODE_SCANNER").apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(scanIntent)
            } else {
                startActivity(wifiSettingsIntent)
            }
            true
        } catch (_: ActivityNotFoundException) {
            try {
                startActivity(wifiSettingsIntent)
                true
            } catch (_: Exception) {
                false
            }
        } catch (_: SecurityException) {
            false
        }
    }

    private fun openMobileDataSettings(): Boolean {
        if (isLockTaskActive()) {
            stopKiosk()
        }
        val intent = Intent(Settings.ACTION_DATA_ROAMING_SETTINGS).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        return try {
            startActivity(intent)
            true
        } catch (e: Exception) {
            try {
                val fallbackIntent = Intent(Settings.ACTION_WIRELESS_SETTINGS).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(fallbackIntent)
                true
            } catch (ex: Exception) {
                false
            }
        }
    }

    private fun connectWifiQr(
        ssid: String,
        password: String,
        security: String,
        hidden: Boolean,
        result: MethodChannel.Result
    ) {
        if (ssid.isBlank()) {
            result.success(mapOf("status" to false, "stage" to "invalid_input", "message" to "SSID is required"))
            return
        }

        if (security.uppercase() == "WEP") {
            result.success(mapOf("status" to false, "stage" to "unsupported_security", "message" to "WEP is not supported"))
            return
        }

        wifiQrOnboardingActive = true

        val wifiManager = applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
        val dpm = devicePolicyManager()
        val isDeviceOwner = dpm?.isDeviceOwnerApp(packageName) == true

        if (isDeviceOwner) {
            connectWifiAsDeviceOwner(ssid, password, security, hidden, wifiManager, result)
            return
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            connectWifiViaSystemAddNetwork(ssid, password, security, hidden, result)
            return
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            connectWifiViaSuggestion(ssid, password, security, hidden, wifiManager, result)
            return
        }

        connectWifiLegacy(ssid, password, security, hidden, wifiManager, result)
    }

    @Suppress("DEPRECATION")
    private fun connectWifiAsDeviceOwner(
        ssid: String,
        password: String,
        security: String,
        hidden: Boolean,
        wifiManager: WifiManager,
        result: MethodChannel.Result
    ) {
        try {
            if (!wifiManager.isWifiEnabled) {
                wifiManager.isWifiEnabled = true
                Thread.sleep(1000)
            }

            val config = buildWifiConfiguration(ssid, password, security, hidden)

            wifiManager.configuredNetworks
                ?.filter { it.SSID == "\"$ssid\"" }
                ?.forEach { wifiManager.removeNetwork(it.networkId) }

            val networkId = wifiManager.addNetwork(config)
            if (networkId < 0) {
                result.success(
                    mapOf(
                        "status" to false,
                        "stage" to "suggestion_failed",
                        "message" to "addNetwork() returned -1 — check Wi-Fi permissions"
                    )
                )
                return
            }

            wifiManager.disconnect()
            wifiManager.enableNetwork(networkId, true)
            wifiManager.reconnect()

            waitAndReportStatus(ssid, result)
        } catch (e: Exception) {
            result.success(mapOf("status" to false, "stage" to "exception", "message" to (e.message ?: "Unknown error")))
        }
    }

    private fun connectWifiViaSystemAddNetwork(
        ssid: String,
        password: String,
        security: String,
        hidden: Boolean,
        result: MethodChannel.Result
    ) {
        if (pendingAddWifiResult != null) {
            result.success(
                mapOf(
                    "status" to false,
                    "stage" to "busy",
                    "message" to "Another Wi-Fi setup is already in progress"
                )
            )
            return
        }

        try {
            val builder = WifiNetworkSuggestion.Builder()
                .setSsid(ssid)
                .setIsHiddenSsid(hidden)

            when (security.uppercase()) {
                "WPA", "WPA2", "WPA/WPA2", "WPA3" -> builder.setWpa2Passphrase(password)
                else -> if (password.isNotBlank()) builder.setWpa2Passphrase(password)
            }

            val intent = Intent(Settings.ACTION_WIFI_ADD_NETWORKS).apply {
                putParcelableArrayListExtra(
                    Settings.EXTRA_WIFI_NETWORK_LIST,
                    arrayListOf(builder.build())
                )
            }

            pendingAddWifiResult = result
            pendingAddWifiSsid = ssid
            @Suppress("DEPRECATION")
            startActivityForResult(intent, addWifiNetworkRequestCode)
        } catch (_: ActivityNotFoundException) {
            pendingAddWifiResult = null
            pendingAddWifiSsid = null
            val wifiManager = applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
            connectWifiViaSuggestion(ssid, password, security, hidden, wifiManager, result)
        } catch (e: Exception) {
            pendingAddWifiResult = null
            pendingAddWifiSsid = null
            result.success(
                mapOf(
                    "status" to false,
                    "stage" to "exception",
                    "message" to (e.message ?: "Unknown error")
                )
            )
        }
    }

    @Suppress("DEPRECATION")
    private fun connectWifiViaSuggestion(
        ssid: String,
        password: String,
        security: String,
        hidden: Boolean,
        wifiManager: WifiManager,
        result: MethodChannel.Result
    ) {
        try {
            val builder = WifiNetworkSuggestion.Builder()
                .setSsid(ssid)
                .setIsHiddenSsid(hidden)
                .setIsAppInteractionRequired(false)
                .setIsUserInteractionRequired(false)

            when (security.uppercase()) {
                "WPA", "WPA2", "WPA/WPA2", "WPA3" -> builder.setWpa2Passphrase(password)
                else -> if (password.isNotBlank()) builder.setWpa2Passphrase(password)
            }

            val suggestion = builder.build()
            wifiManager.removeNetworkSuggestions(listOf(suggestion))
            val statusCode = wifiManager.addNetworkSuggestions(listOf(suggestion))

            val accepted = statusCode == WifiManager.STATUS_NETWORK_SUGGESTIONS_SUCCESS ||
                    statusCode == WifiManager.STATUS_NETWORK_SUGGESTIONS_ERROR_ADD_DUPLICATE
            if (!accepted) {
                result.success(
                    mapOf(
                        "status" to false,
                        "stage" to "suggestion_failed",
                        "message" to "addNetworkSuggestions() failed (code $statusCode)"
                    )
                )
                return
            }

            wifiManager.disconnect()
            waitAndReportStatus(
                ssid = ssid,
                result = result,
                notJoinedStage = "suggestion_added_not_joined",
                notJoinedMessage =
                    "Android did not switch to \"$ssid\" automatically. Open Wi-Fi settings and select the network."
            )
        } catch (e: Exception) {
            result.success(mapOf("status" to false, "stage" to "exception", "message" to (e.message ?: "Unknown error")))
        }
    }

    @Suppress("DEPRECATION")
    private fun connectWifiLegacy(
        ssid: String,
        password: String,
        security: String,
        hidden: Boolean,
        wifiManager: WifiManager,
        result: MethodChannel.Result
    ) {
        try {
            if (!wifiManager.isWifiEnabled) wifiManager.isWifiEnabled = true

            val config = buildWifiConfiguration(ssid, password, security, hidden)
            wifiManager.configuredNetworks
                ?.filter { it.SSID == "\"$ssid\"" }
                ?.forEach { wifiManager.removeNetwork(it.networkId) }

            val networkId = wifiManager.addNetwork(config)
            if (networkId < 0) {
                result.success(mapOf("status" to false, "stage" to "suggestion_failed", "message" to "addNetwork() failed"))
                return
            }

            wifiManager.disconnect()
            wifiManager.enableNetwork(networkId, true)
            wifiManager.reconnect()
            waitAndReportStatus(ssid, result)
        } catch (e: Exception) {
            result.success(mapOf("status" to false, "stage" to "exception", "message" to (e.message ?: "Unknown error")))
        }
    }

    @Suppress("DEPRECATION")
    private fun buildWifiConfiguration(
        ssid: String,
        password: String,
        security: String,
        hidden: Boolean
    ): android.net.wifi.WifiConfiguration {
        return android.net.wifi.WifiConfiguration().apply {
            SSID = "\"$ssid\""
            hiddenSSID = hidden
            status = android.net.wifi.WifiConfiguration.Status.ENABLED
            priority = Int.MAX_VALUE
            when (security.uppercase()) {
                "WPA", "WPA2", "WPA/WPA2", "WPA3" -> {
                    preSharedKey = "\"$password\""
                    allowedKeyManagement.set(android.net.wifi.WifiConfiguration.KeyMgmt.WPA_PSK)
                }
                "NOPASS", "OPEN", "" -> {
                    allowedKeyManagement.set(android.net.wifi.WifiConfiguration.KeyMgmt.NONE)
                }
                else -> {
                    if (password.isNotBlank()) {
                        preSharedKey = "\"$password\""
                        allowedKeyManagement.set(android.net.wifi.WifiConfiguration.KeyMgmt.WPA_PSK)
                    } else {
                        allowedKeyManagement.set(android.net.wifi.WifiConfiguration.KeyMgmt.NONE)
                    }
                }
            }
        }
    }

    private fun waitAndReportStatus(
        ssid: String,
        result: MethodChannel.Result,
        notJoinedStage: String = "suggestion_added_not_joined",
        notJoinedMessage: String = "Could not join the Wi-Fi network"
    ) {
        Thread {
            try { Thread.sleep(8000) } catch (_: Exception) {}

            val ssidMatched = isCurrentlyOnSsid(ssid)
            val networkInfo = getCurrentWifiStatus()
            val activeTransport = networkInfo["activeTransport"] as? String ?: ""
            val hasInternet = networkInfo["hasInternet"] as? Boolean ?: false
            val isValidated = networkInfo["isValidated"] as? Boolean ?: false
            val isWifiActive = activeTransport == "wifi"
            val finalStatus = ssidMatched && isWifiActive

            runOnUiThread {
                result.success(
                    mapOf(
                        "status" to finalStatus,
                        "stage" to when {
                            finalStatus && hasInternet && isValidated -> "device_using_wifi_with_internet"
                            finalStatus -> "device_using_wifi_no_validated_internet"
                            ssidMatched -> "joined_ssid_but_not_active_network"
                            else -> notJoinedStage
                        },
                        "message" to when {
                            finalStatus && hasInternet && isValidated -> "Connected to Wi-Fi with validated internet"
                            finalStatus -> "Connected to Wi-Fi, internet not yet validated"
                            ssidMatched -> "Joined SSID, but not the active network"
                            else -> notJoinedMessage
                        },
                        "ssid" to networkInfo["ssid"],
                        "joinedSsid" to ssidMatched,
                        "hasInternet" to hasInternet,
                        "isValidated" to isValidated,
                        "activeTransport" to activeTransport,
                        "rawStatus" to networkInfo
                    )
                )
            }
        }.start()
    }

    private fun openWifiSettings(): Boolean {
        if (isLockTaskActive()) {
            stopKiosk()
        }

        val intent =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                Intent(Settings.Panel.ACTION_WIFI)
            } else {
                Intent(Settings.ACTION_WIFI_SETTINGS)
            }.apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }

        return try {
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun getAvailableWifiSsids(): List<String> {
        val wifiManager =
            applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager

        val hasLocationPermission =
            ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.ACCESS_FINE_LOCATION
            ) == PackageManager.PERMISSION_GRANTED ||
                ContextCompat.checkSelfPermission(
                    this,
                    Manifest.permission.ACCESS_COARSE_LOCATION
                ) == PackageManager.PERMISSION_GRANTED

        val hasNearbyWifiPermission =
            Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
                ContextCompat.checkSelfPermission(
                    this,
                    Manifest.permission.NEARBY_WIFI_DEVICES
                ) == PackageManager.PERMISSION_GRANTED

        if (!hasLocationPermission || !hasNearbyWifiPermission) {
            return emptyList()
        }

        val currentSsid = try {
            wifiManager.connectionInfo?.ssid
                ?.replace("\"", "")
                ?.trim()
                ?.takeUnless { it.isBlank() || it.equals("<unknown ssid>", ignoreCase = true) }
        } catch (_: Exception) {
            null
        }

        return try {
            (listOfNotNull(currentSsid) + wifiManager.scanResults.orEmpty().mapNotNull { scan ->
                scan.SSID
                    ?.trim()
                    ?.takeUnless { it.isBlank() || it.equals("<unknown ssid>", ignoreCase = true) }
            })
                .distinct()
                .sortedWith(
                    compareBy<String> { if (it == currentSsid) 0 else 1 }
                        .thenBy { it.lowercase() }
                )
        } catch (_: Exception) {
            listOfNotNull(currentSsid)
        }
    }

    private fun getCurrentWifiStatus(): Map<String, Any?> {
        val connectivityManager =
            getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        val wifiManager =
            applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager

        val activeNetwork = connectivityManager.activeNetwork
        val capabilities = connectivityManager.getNetworkCapabilities(activeNetwork)

        val isWifi = capabilities?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true
        val hasInternet =
            capabilities?.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET) == true
        val isValidated =
            capabilities?.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED) == true
        val isCaptivePortal =
            capabilities?.hasCapability(NetworkCapabilities.NET_CAPABILITY_CAPTIVE_PORTAL) == true

        val activeTransport = when {
            capabilities?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true -> "wifi"
            capabilities?.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) == true -> "cellular"
            capabilities?.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET) == true -> "ethernet"
            else -> "unknown"
        }

        val ssid = try {
            wifiManager.connectionInfo?.ssid?.replace("\"", "")?.trim()
        } catch (_: Exception) {
            null
        }

        return mapOf(
            "ssid" to ssid,
            "isWifi" to isWifi,
            "hasInternet" to hasInternet,
            "isValidated" to isValidated,
            "isCaptivePortal" to isCaptivePortal,
            "activeTransport" to activeTransport,
            "wifiQrOnboardingActive" to wifiQrOnboardingActive
        )
    }

    private fun isCurrentlyOnSsid(targetSsid: String): Boolean {
        val wifiManager =
            applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager

        val current = try {
            wifiManager.connectionInfo?.ssid?.replace("\"", "")?.trim().orEmpty()
        } catch (_: Exception) {
            ""
        }

        return current == targetSsid.trim()
    }

    private fun isDeviceOwner(): Boolean {
        val dpm = devicePolicyManager() ?: return false
        return dpm.isDeviceOwnerApp(packageName)
    }

    private fun isAdminActive(): Boolean {
        val dpm = devicePolicyManager() ?: return false
        return dpm.isAdminActive(adminComponent())
    }

    private fun isLockTaskActive(): Boolean {
        @Suppress("DEPRECATION")
        val activityManager = getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager
            ?: return false
        return activityManager.lockTaskModeState != ActivityManager.LOCK_TASK_MODE_NONE
    }

    private fun devicePolicyManager(): DevicePolicyManager? {
        @Suppress("DEPRECATION")
        return getSystemService(DEVICE_POLICY_SERVICE) as? DevicePolicyManager
    }

    private fun adminComponent(): ComponentName {
        return SurveyDeviceAdminReceiver.getComponentName(this)
    }

    private fun setWifiState(enabled: Boolean): Boolean {
        try {
            allowWifiForceReconnect = enabled
            if (enabled) {
                allowMobileDataForceReconnect = false
                setMobileDataState(false)
            }

            val dpm = devicePolicyManager()
            val admin = adminComponent()
            if (dpm != null && dpm.isDeviceOwnerApp(packageName)) {
                dpm.setGlobalSetting(admin, Settings.Global.WIFI_ON, if (enabled) "1" else "0")
            }

            @Suppress("DEPRECATION")
            val wifiManager = applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
            wifiManager.isWifiEnabled = enabled
            return true
        } catch (e: Exception) {
            return false
        }
    }

    private fun getWifiState(): Boolean {
        if (kioskEnabled) {
            return allowWifiForceReconnect
        }
        
        return try {
            @Suppress("DEPRECATION")
            val wifiManager = applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
            wifiManager.isWifiEnabled
        } catch (e: Exception) {
            false
        }
    }

    private fun setMobileDataState(enabled: Boolean): Boolean {
        var success = false
        allowMobileDataForceReconnect = enabled
        if (enabled) {
            allowWifiForceReconnect = false
            setWifiState(false)
        }

        try {
            val tm = getSystemService(Context.TELEPHONY_SERVICE) as android.telephony.TelephonyManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                tm.isDataEnabled = enabled
                success = true
            } else {
                val method = tm.javaClass.getDeclaredMethod("setDataEnabled", Boolean::class.javaPrimitiveType)
                method.invoke(tm, enabled)
                success = true
            }
        } catch (e: Exception) {
            // Ignored
        }

        if (!success) {
            try {
                val dpm = devicePolicyManager()
                val admin = adminComponent()
                if (dpm != null && dpm.isDeviceOwnerApp(packageName)) {
                    dpm.setGlobalSetting(admin, "mobile_data", if (enabled) "1" else "0")
                    success = true
                }
            } catch (e: Exception) {
                // Ignored
            }
        }

        // Return true regardless because we are tracking state via allowMobileDataForceReconnect 
        // in Kiosk mode. Some devices restrict reading/writing data state synchronously.
        return true
    }

    private fun getMobileDataState(): Boolean {
        // Return our forced state if in Kiosk Mode because reading from TelephonyManager
        // can be restricted or out of sync with DPM policies on modern Android versions.
        if (kioskEnabled) {
            return allowMobileDataForceReconnect
        }

        try {
            val tm = getSystemService(Context.TELEPHONY_SERVICE) as android.telephony.TelephonyManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                return tm.isDataEnabled
            } else {
                val method = tm.javaClass.getDeclaredMethod("getDataEnabled")
                return method.invoke(tm) as Boolean
            }
        } catch (e: Exception) {
            // Ignored
        }

        return try {
            Settings.Global.getInt(contentResolver, "mobile_data", 0) == 1
        } catch (e: Exception) {
            false
        }
    }

    private fun hasSimCard(): Boolean {
        return try {
            val tm = getSystemService(Context.TELEPHONY_SERVICE) as android.telephony.TelephonyManager
            val state = tm.simState
            state != android.telephony.TelephonyManager.SIM_STATE_ABSENT &&
            state != android.telephony.TelephonyManager.SIM_STATE_UNKNOWN
        } catch (e: Exception) {
            false
        }
    }

    private fun installApk(apkPath: String, result: MethodChannel.Result) {
        val file = java.io.File(apkPath)
        if (!file.exists()) {
            result.error("FILE_NOT_FOUND", "APK file not found at $apkPath", null)
            return
        }

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                val packageInstaller = packageManager.packageInstaller
                val params = PackageInstaller.SessionParams(
                    PackageInstaller.SessionParams.MODE_FULL_INSTALL
                )

                val sessionId = packageInstaller.createSession(params)
                val session = packageInstaller.openSession(sessionId)

                val inStream = java.io.FileInputStream(file)
                val outStream = session.openWrite("package", 0, file.length())

                inStream.use { input ->
                    outStream.use { output ->
                        input.copyTo(output)
                        session.fsync(output)
                    }
                }

                val callbackIntent = Intent(this, InstallReceiver::class.java).apply {
                    action = "com.survey.g8.INSTALL_COMPLETE"
                    `package` = packageName
                    putExtra("session_id", sessionId)
                    putExtra("apk_path", apkPath)
                }

                val pendingIntent = PendingIntent.getBroadcast(
                    this,
                    sessionId,
                    callbackIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE
                )

                session.commit(pendingIntent.intentSender)
                session.close()

                result.success(true)
            } else {
                result.error("NOT_SUPPORTED", "APK installation not supported below Lollipop", null)
            }
        } catch (e: Exception) {
            result.error("INSTALL_ERROR", "Failed to install APK: ${e.message}", null)
        }
    }
}
