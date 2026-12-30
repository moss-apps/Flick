package com.mossapps.flick

internal object UsbPermissionPolicy {
    /** Give a freshly connected or already-connected DAC a moment before asking. */
    const val PROMPT_GRACE_MS = 350L

    /** Let USB enumeration and the system route settle after a hotplug event. */
    const val ATTACH_SETTLE_MS = 1_200L

    fun promptDelayMs(elapsedSinceAttachMs: Long?): Long {
        if (elapsedSinceAttachMs == null) return PROMPT_GRACE_MS
        return maxOf(PROMPT_GRACE_MS, ATTACH_SETTLE_MS - elapsedSinceAttachMs)
    }

    fun canPromptInForeground(
        activityResumed: Boolean,
        flutterUiDisplayed: Boolean,
        windowFocused: Boolean,
        screenInteractiveAndUnlocked: () -> Boolean,
    ): Boolean = activityResumed &&
        flutterUiDisplayed &&
        windowFocused &&
        screenInteractiveAndUnlocked()

    fun canRequest(
        force: Boolean,
        alreadyAttempted: Boolean,
        foreground: Boolean,
    ): Boolean = foreground && (force || !alreadyAttempted)
}
