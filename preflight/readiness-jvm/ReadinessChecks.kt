package com.helm.rode

fun main() {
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
    val client = RodeClient(android.content.Context(), "", "", listener)
    val field = RodeClient::class.java.getDeclaredField("state").apply { isAccessible = true }
    fun checkDecision(state: RodeState, epoch: Long, current: Long, expected: Boolean) {
        field.set(client, state)
        check(client.acceptsListening(epoch, current) == expected) { "$state epoch=$epoch current=$current" }
    }
    checkDecision(RodeState.THINKING, 0, 0, false)
    checkDecision(RodeState.SPEAKING, 7, 7, false)
    checkDecision(RodeState.PREPARING, 0, 0, true)
    checkDecision(RodeState.LISTENING, 7, 7, true)
    for (state in RodeState.entries) checkDecision(state, 6, 7, false)
    checkDecision(RodeState.THINKING, 8, 7, true)
    client.release()
    println("PASS: 6 scenarios / 10 readiness decisions using production RodeClient; Android/CXR stubs, no device test")
}
