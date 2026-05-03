package com.survey.g8

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.os.Build
import android.util.Log

class InstallReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val status = intent.getIntExtra(
            PackageInstaller.EXTRA_STATUS,
            PackageInstaller.STATUS_FAILURE
        )

        val statusMessage = intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE)

        when (status) {
            PackageInstaller.STATUS_SUCCESS -> {
                Log.d("InstallReceiver", "APK install success")
            }

            PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                val confirmIntent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    intent.getParcelableExtra(Intent.EXTRA_INTENT, Intent::class.java)
                } else {
                    @Suppress("DEPRECATION")
                    intent.getParcelableExtra(Intent.EXTRA_INTENT)
                }

                confirmIntent?.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)

                if (confirmIntent != null) {
                    context.startActivity(confirmIntent)
                } else {
                    Log.e("InstallReceiver", "Pending user action but confirm intent is null")
                }
            }

            else -> {
                Log.e(
                    "InstallReceiver",
                    "APK install failed. Status=$status, message=$statusMessage"
                )
            }
        }
    }
}