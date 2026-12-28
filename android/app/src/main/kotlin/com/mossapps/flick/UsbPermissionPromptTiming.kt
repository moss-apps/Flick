package com.mossapps.flick

internal enum class UsbPermissionPromptTiming(private val preferenceValue: String) {
    WHEN_APP_OPEN("whenAppOpen"),
    ON_CONNECT("onConnect");

    fun canShowPrompt(
        activityResumed: Boolean,
        flutterUiDisplayed: Boolean,
        windowFocused: Boolean,
        screenInteractiveAndUnlocked: () -> Boolean,
    ): Boolean = this == ON_CONNECT ||
        (activityResumed && flutterUiDisplayed && windowFocused && screenInteractiveAndUnlocked())

    companion object {
        fun fromPreference(value: String?): UsbPermissionPromptTiming? =
            entries.firstOrNull { it.preferenceValue == value }
    }
}
