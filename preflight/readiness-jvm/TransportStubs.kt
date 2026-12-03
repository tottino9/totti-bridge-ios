package com.helm.rode
object CxrProbe { var isReady = false }
object TottiVoiceRelay {
    fun beginSession() {}
    fun stopListening() {}
    suspend fun listen(onEvent: (org.json.JSONObject) -> Unit) {}
}
