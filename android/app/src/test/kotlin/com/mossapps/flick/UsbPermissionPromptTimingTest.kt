package com.mossapps.flick

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class UsbPermissionPromptTimingTest {
    @Test
    fun whenAppOpenRequiresAResumedRenderedAndFocusedWindow() {
        assertFalse(canShowWhenAppOpen(activityResumed = false))
        assertFalse(canShowWhenAppOpen(flutterUiDisplayed = false))
        assertFalse(canShowWhenAppOpen(windowFocused = false))
        assertTrue(canShowWhenAppOpen())
    }

    @Test
    fun whenAppOpenWaitsForAnInteractiveUnlockedScreen() {
        assertFalse(canShowWhenAppOpen(screenInteractiveAndUnlocked = false))
    }

    @Test
    fun onConnectCanStillPromptInTheBackground() {
        assertTrue(
            UsbPermissionPromptTiming.ON_CONNECT.canShowPrompt(
                activityResumed = false,
                flutterUiDisplayed = false,
                windowFocused = false,
            ) { false },
        )
    }

    private fun canShowWhenAppOpen(
        activityResumed: Boolean = true,
        flutterUiDisplayed: Boolean = true,
        windowFocused: Boolean = true,
        screenInteractiveAndUnlocked: Boolean = true,
    ): Boolean = UsbPermissionPromptTiming.WHEN_APP_OPEN.canShowPrompt(
        activityResumed = activityResumed,
        flutterUiDisplayed = flutterUiDisplayed,
        windowFocused = windowFocused,
    ) { screenInteractiveAndUnlocked }
}
