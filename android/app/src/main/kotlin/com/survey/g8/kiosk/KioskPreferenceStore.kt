package com.survey.g8.kiosk

import android.content.Context

object KioskPreferenceStore {
    private const val PREF_NAME = "survey_kiosk_prefs"
    private const val KEY_KIOSK_ENABLED = "kiosk_enabled"

    fun isEnabled(context: Context): Boolean {
        val prefs = context.applicationContext.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE)
        return prefs.getBoolean(KEY_KIOSK_ENABLED, true)
    }

    fun setEnabled(context: Context, enabled: Boolean) {
        val prefs = context.applicationContext.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE)
        prefs.edit().putBoolean(KEY_KIOSK_ENABLED, enabled).apply()
    }
}
