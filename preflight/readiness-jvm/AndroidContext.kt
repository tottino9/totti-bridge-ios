package android.content
open class Context {
    companion object { const val POWER_SERVICE = "power" }
    fun getSystemService(name: String): Any = android.os.PowerManager()
}
