package bd.safeshake.safeshake

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** Brings the guard and any running journey timer back after a restart or app update. */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) {
        val p = GuardService.prefs(c)
        if (p.getBoolean("enabled", false)) {
            try { GuardService.start(c) } catch (e: Exception) { /* Blocked by the system; starts when the app opens. */ }
        }
        val at = p.getLong("deadline", 0)
        if (at > 0) GuardService.setDeadline(c, at)
    }
}
