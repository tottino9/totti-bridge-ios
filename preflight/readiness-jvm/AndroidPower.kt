package android.os
class PowerManager {
    companion object { const val PARTIAL_WAKE_LOCK = 1 }
    class WakeLock {
        var isHeld = false
        fun acquire(timeout: Long) { isHeld = true }
        fun release() { isHeld = false }
    }
    fun newWakeLock(level: Int, name: String) = WakeLock()
}
