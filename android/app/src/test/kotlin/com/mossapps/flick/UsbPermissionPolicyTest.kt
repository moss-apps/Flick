package com.mossapps.flick

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class UsbPermissionPolicyTest {
    @Test
    fun promptWaitsForVisibleResumedFocusedUnlockedFlick() {
        assertFalse(canShow(activityResumed = false))
        assertFalse(canShow(flutterUiDisplayed = false))
        assertFalse(canShow(windowFocused = false))
        assertFalse(canShow(screenInteractiveAndUnlocked = false))
        assertTrue(canShow())
    }

    @Test
    fun freshOrAlreadyConnectedDacUsesGraceAndHotplugSettles() {
        assertEquals(350L, UsbPermissionPolicy.promptDelayMs(null))
        assertEquals(1_200L, UsbPermissionPolicy.promptDelayMs(0L))
        assertEquals(700L, UsbPermissionPolicy.promptDelayMs(500L))
        assertEquals(350L, UsbPermissionPolicy.promptDelayMs(1_200L))
        assertEquals(350L, UsbPermissionPolicy.promptDelayMs(5_000L))
    }

    @Test
    fun automaticPromptRunsOncePerConnection() {
        assertTrue(UsbPermissionPolicy.canRequest(force = false, alreadyAttempted = false, foreground = true))
        assertFalse(UsbPermissionPolicy.canRequest(force = false, alreadyAttempted = true, foreground = true))
    }

    @Test
    fun explicitDirectUsbActivationCanAskAgainAfterCancel() {
        assertTrue(UsbPermissionPolicy.canRequest(force = true, alreadyAttempted = true, foreground = true))
        assertFalse(UsbPermissionPolicy.canRequest(force = true, alreadyAttempted = false, foreground = false))
    }

    private fun canShow(
        activityResumed: Boolean = true,
        flutterUiDisplayed: Boolean = true,
        windowFocused: Boolean = true,
        screenInteractiveAndUnlocked: Boolean = true,
    ): Boolean = UsbPermissionPolicy.canPromptInForeground(
        activityResumed = activityResumed,
        flutterUiDisplayed = flutterUiDisplayed,
        windowFocused = windowFocused,
    ) { screenInteractiveAndUnlocked }
}
