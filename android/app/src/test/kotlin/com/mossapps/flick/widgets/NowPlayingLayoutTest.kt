package com.mossapps.flick.widgets

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class NowPlayingLayoutTest {
    @Test
    fun narrowTallPlacementKeepsTheTitleAboveThreeControls() {
        val layout = WidgetLayoutPolicy.nowPlaying(WidgetSize(203, 102), hasSong = true)

        assertTrue(layout.controlsBelow)
        assertEquals(0, layout.artDp)
        assertTrue(layout.showPrevious)
        assertTrue(layout.showNext)
    }

    @Test
    fun shortPlacementKeepsTheTitleReadableAlongsideThreeControls() {
        for (size in listOf(WidgetSize(184, 50), WidgetSize(200, 50), WidgetSize(203, 51))) {
            val layout = WidgetLayoutPolicy.nowPlaying(size, hasSong = true)

            assertFalse(layout.controlsBelow)
            assertTrue(layout.metadataWidthDp >= 40)
            assertTrue(layout.showNext)
            assertTrue(layout.showPrevious)
            assertFalse(layout.showArtist)
        }
    }

    @Test
    fun defaultPlacementsFitArtworkArtistAndProgress() {
        for (size in listOf(WidgetSize(260, 50), WidgetSize(276, 102), WidgetSize(554, 51))) {
            val layout = WidgetLayoutPolicy.nowPlaying(size, hasSong = true)

            assertTrue("artwork at $size", layout.artDp >= 24)
            assertTrue("artist at $size", layout.showArtist)
            assertTrue("progress at $size", layout.showProgress)
        }
    }

    @Test
    fun shortRowsGiveProgressRoomWhenTheArtistDoesNotFit() {
        val layout = WidgetLayoutPolicy.nowPlaying(WidgetSize(344, 62), hasSong = true,
            titleHeightDp = 32, artistHeightDp = 28)

        assertFalse(layout.showArtist)
        assertTrue(layout.showProgress)
    }

    @Test
    fun gradientColorsRemainReadableAcrossTheSurface() {
        val black = 0xFF000000.toInt()
        val white = 0xFFFFFFFF.toInt()
        for (cover in listOf(black, 0xFF595959.toInt(), 0xFF8D2ADE.toInt(), 0xFFF9FD6F.toInt(), white)) {
            val colors = WidgetLayoutPolicy.nowPlayingColors(cover, gradient = true)
            for (surface in listOf(colors.start, colors.end)) {
                assertTrue(ReplayPalette.contrast(surface, colors.foreground) >= 4.5)
                assertTrue(ReplayPalette.contrast(surface, colors.secondary) >= 4.5)
            }
        }
    }

    @Test
    fun fourAndFiveColumnPlacementsMakeMoreRoomForArt() {
        val four = WidgetLayoutPolicy.nowPlaying(WidgetSize(344, 106), hasSong = true)
        val five = WidgetLayoutPolicy.nowPlaying(WidgetSize(435, 106), hasSong = true)

        assertFalse(four.controlsBelow)
        assertTrue(four.artDp >= 48)
        assertTrue(five.artDp > four.artDp)
        assertTrue(four.showArtist)
        assertTrue(four.showProgress)
    }

    @Test
    fun hidingArtworkGivesItsWidthBackToTheText() {
        val shown = WidgetLayoutPolicy.nowPlaying(WidgetSize(344, 106), hasSong = true)
        val hidden = WidgetLayoutPolicy.nowPlaying(WidgetSize(344, 106), hasSong = true,
            showArt = false)

        assertEquals(0, hidden.artDp)
        assertTrue(hidden.metadataWidthDp > shown.metadataWidthDp)
        assertTrue(hidden.showProgress)
    }

    @Test
    fun hidingTheArtistDropsItsLineWithoutLosingProgress() {
        val shown = WidgetLayoutPolicy.nowPlaying(WidgetSize(344, 106), hasSong = true)
        val hidden = WidgetLayoutPolicy.nowPlaying(WidgetSize(344, 106), hasSong = true,
            allowArtist = false)

        assertTrue(shown.showArtist)
        assertFalse(hidden.showArtist)
        assertTrue(hidden.showProgress)
    }
}
