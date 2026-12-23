package bd.safeshake.safeshake

import android.Manifest
import android.app.Activity
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.telephony.SmsManager

/** Sends one text to many numbers and reports, per number, whether the network took it. */
object Sms {
    fun allowed(c: Context) =
        c.checkSelfPermission(Manifest.permission.SEND_SMS) == PackageManager.PERMISSION_GRANTED

    fun send(ctx: Context, numbers: List<String>, text: String, done: (Map<String, Boolean>) -> Unit) {
        val app = ctx.applicationContext
        val main = Handler(Looper.getMainLooper())
        val out = numbers.associateWith { false }.toMutableMap()
        if (numbers.isEmpty() || !allowed(app)) return done(out)

        @Suppress("DEPRECATION")
        val sms = if (Build.VERSION.SDK_INT >= 31) app.getSystemService(SmsManager::class.java) else SmsManager.getDefault()
        val parts = sms.divideMessage(text)
        var waiting = numbers.size
        var finished = false
        fun finish() {
            if (!finished) { finished = true; done(out) }
        }

        numbers.forEachIndexed { i, number ->
            val action = "${app.packageName}.SMS_SENT.$i.${System.nanoTime()}"
            var left = parts.size
            var ok = true
            val receiver = object : BroadcastReceiver() {
                override fun onReceive(c: Context, intent: Intent) {
                    if (resultCode != Activity.RESULT_OK) ok = false
                    if (--left > 0) return
                    app.unregisterReceiver(this)
                    out[number] = ok
                    if (--waiting == 0) finish()
                }
            }
            if (Build.VERSION.SDK_INT >= 33) {
                app.registerReceiver(receiver, IntentFilter(action), Context.RECEIVER_NOT_EXPORTED)
            } else {
                @Suppress("UnspecifiedRegisterReceiverFlag")
                app.registerReceiver(receiver, IntentFilter(action))
            }
            val pi = PendingIntent.getBroadcast(app, i, Intent(action).setPackage(app.packageName), PendingIntent.FLAG_IMMUTABLE)
            try {
                sms.sendMultipartTextMessage(number, null, parts, ArrayList(parts.map { pi }), null)
            } catch (e: Exception) {
                app.unregisterReceiver(receiver)
                if (--waiting == 0) main.post { finish() }
            }
        }
        main.postDelayed({ finish() }, 25_000)
    }
}
