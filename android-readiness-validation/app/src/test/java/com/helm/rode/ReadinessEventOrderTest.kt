package com.helm.rode

import android.content.Context
import org.junit.Assert.*
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config

/** Exercise the real client's acceptance decision without starting CXR/JNI. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class ReadinessEventOrderTest {
    private lateinit var client: RodeClient
    @Before fun prepare() {
        val listener = object : RodeClient.Listener {
            override fun onState(state: RodeState) {}
            override fun onUserText(text: String) {}
            override fun onAssistantDelta(text: String) {}
            override fun onAssistantText(text: String) {}
            override fun onError(message: String) {}
            override fun onStatus(text: String) {}
            override fun onMeta(model: String, usage5h: String, usage7d: String) {}
            override fun onSessionEnded() {}
        }
        client = RodeClient(RuntimeEnvironment.getApplication() as Context, "", "", listener)
    }
    private fun state(value: RodeState) {
        RodeClient::class.java.getDeclaredField("state").apply { isAccessible = true }.set(client, value)
    }
    @Test fun delayedLegacyReadyCannotReopenThinking() {
        state(RodeState.THINKING)
        assertFalse(client.acceptsListening(0, 0))
    }
    @Test fun duplicateReadyCannotReopenSpeech() {
        state(RodeState.SPEAKING)
        assertFalse(client.acceptsListening(7, 7))
    }
    @Test fun legacyReadyStillOpensPreparedInput() {
        state(RodeState.PREPARING)
        assertTrue(client.acceptsListening(0, 0))
    }
    @Test fun duplicateReadyDuringCaptureRemainsAccepted() {
        state(RodeState.LISTENING)
        assertTrue(client.acceptsListening(7, 7))
    }
    @Test fun olderReadyNeverReopensAnyState() {
        for (value in RodeState.entries) {
            state(value)
            assertFalse("state=$value", client.acceptsListening(6, 7))
        }
    }
    @Test fun newerCycleCanRecoverWhenPreparingNotificationWasLost() {
        state(RodeState.THINKING)
        assertTrue(client.acceptsListening(8, 7))
    }
}
