package bd.safeshake.safeshake

import android.Manifest
import android.annotation.SuppressLint
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.location.Location
import android.location.LocationManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.SystemClock
import android.os.VibrationEffect
import android.os.Vibrator
import java.util.Locale
import kotlin.math.sqrt

/**
 * Watches for a triple shake while the app is closed or the screen is locked.
 *
 * On a hit it shows a full-screen alert with a cancel button. If nobody cancels
 * and the app does not take over, the service sends the SOS text by itself.
 */
class GuardService : Service(), SensorEventListener {
    private val main = Handler(Looper.getMainLooper())
    private lateinit var sensors: SensorManager
    private var wake: PowerManager.WakeLock? = null
    private val hits = ArrayDeque<Long>()
    private var above = false
    private var lastFired = 0L
    private val sendNow = Runnable { sendSos() }

    override fun onBind(i: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        sensors = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        val nm = getSystemService(NotificationManager::class.java)
        nm.createNotificationChannel(NotificationChannel(CH_GUARD, "SafeShake guard", NotificationManager.IMPORTANCE_LOW))
        nm.createNotificationChannel(NotificationChannel(CH_ALERT, "SOS alert", NotificationManager.IMPORTANCE_HIGH).apply {
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
        })
    }

    override fun onStartCommand(i: Intent?, flags: Int, id: Int): Int {
        showOngoing()
        when (i?.action) {
            ACTION_CANCEL -> stopAlert()
            ACTION_DEADLINE -> if (!foreground) {
                prefs(this).edit().remove("deadline").apply()
                alert("journey")
            }
        }
        listen()
        return START_STICKY
    }

    private fun showOngoing() {
        val n = Notification.Builder(this, CH_GUARD)
            .setSmallIcon(R.drawable.ic_shield)
            .setContentTitle(say("SafeShake পাহারায় আছে", "SafeShake is watching"))
            .setContentText(say("বিপদে ৩ বার ঝাঁকান", "Shake 3 times for help"))
            .setContentIntent(openApp(null, 1))
            .setOngoing(true)
            .build()
        if (Build.VERSION.SDK_INT >= 34) {
            var type = ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
            if (hasLocation()) type = type or ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION
            try {
                startForeground(ID_GUARD, n, type)
            } catch (e: SecurityException) {
                // Location type is refused when we were restarted from the background.
                startForeground(ID_GUARD, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
            }
        } else {
            startForeground(ID_GUARD, n)
        }
    }

    @SuppressLint("WakelockTimeout")
    private fun listen() {
        sensors.unregisterListener(this)
        sensors.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)?.let {
            sensors.registerListener(this, it, SensorManager.SENSOR_DELAY_GAME)
        }
        if (wake == null) {
            wake = (getSystemService(Context.POWER_SERVICE) as PowerManager)
                .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "safeshake:guard").apply { acquire() }
        }
    }

    override fun onAccuracyChanged(s: Sensor?, a: Int) {}

    override fun onSensorChanged(e: SensorEvent) {
        // The Dart side does its own detection while the app is on screen.
        if (foreground || !prefs(this).getBoolean("shake", true)) return
        val g = sqrt(e.values[0] * e.values[0] + e.values[1] * e.values[1] + e.values[2] * e.values[2]) / 9.80665f
        if (g < prefs(this).getFloat("threshold", 2.4f)) { above = false; return }
        if (above) return
        above = true
        val now = SystemClock.elapsedRealtime()
        if (now - lastFired < 6000 && lastFired != 0L) return
        if (hits.isNotEmpty() && now - hits.last() < 220) return
        while (hits.isNotEmpty() && now - hits.first() > 2000) hits.removeFirst()
        hits.addLast(now)
        if (hits.size >= 3) {
            hits.clear()
            lastFired = now
            alert("shake")
        }
    }

    private fun alert(source: String) {
        val wait = prefs(this).getInt("countdown", 5)
        pending = source
        vibrate(longArrayOf(0, 500, 200, 500, 200, 500))
        val cancel = PendingIntent.getService(
            this, 3, Intent(this, GuardService::class.java).setAction(ACTION_CANCEL),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        val open = openApp(source, 2)
        val n = Notification.Builder(this, CH_ALERT)
            .setSmallIcon(R.drawable.ic_shield)
            .setContentTitle(say("SOS যাচ্ছে", "Sending SOS"))
            .setContentText(say("ভুল হলে বাতিল করুন", "Cancel if this was a mistake"))
            .setCategory(Notification.CATEGORY_ALARM)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(open)
            .setFullScreenIntent(open, true)
            .addAction(Notification.Action.Builder(null, say("বাতিল", "Cancel"), cancel).build())
            .build()
        getSystemService(NotificationManager::class.java).notify(ID_ALERT, n)
        main.removeCallbacks(sendNow)
        // A little longer than the countdown, so an opened app can take over first.
        main.postDelayed(sendNow, wait * 1000L + 4000L)
    }

    private fun stopAlert() {
        main.removeCallbacks(sendNow)
        pending = null
        getSystemService(NotificationManager::class.java).cancel(ID_ALERT)
    }

    private fun sendSos() {
        if (pending == null) return
        pending = null
        val p = prefs(this)
        val numbers = (p.getString("numbers", "") ?: "").split("\n").filter { it.isNotBlank() }
        val loc = lastLocation()
        val text = buildString {
            append(p.getString("message", "SOS"))
            append("\n")
            if (loc != null) append(String.format(Locale.US, "https://maps.google.com/?q=%.6f,%.6f", loc.latitude, loc.longitude))
            else append(say("(লোকেশন পাওয়া যায়নি)", "(Location unavailable)"))
        }
        Sms.send(this, numbers, text) { r ->
            val sent = r.values.count { it }
            val n = Notification.Builder(this, CH_ALERT)
                .setSmallIcon(R.drawable.ic_shield)
                .setContentTitle(
                    if (sent > 0) say("SOS পাঠানো হয়েছে ($sent/${numbers.size})", "SOS sent ($sent/${numbers.size})")
                    else say("SOS পাঠানো যায়নি", "SOS could not be sent"))
                .setContentText(say("অ্যাপ খুলে ৯৯৯-এ কল করুন", "Open the app to call 999"))
                .setContentIntent(openApp(null, 1))
                .setAutoCancel(true)
                .build()
            getSystemService(NotificationManager::class.java).notify(ID_ALERT, n)
            vibrate(longArrayOf(0, 200, 100, 200))
        }
    }

    @SuppressLint("MissingPermission")
    private fun lastLocation(): Location? {
        if (!hasLocation()) return null
        val lm = getSystemService(Context.LOCATION_SERVICE) as LocationManager
        return lm.getProviders(true).mapNotNull {
            try { lm.getLastKnownLocation(it) } catch (e: SecurityException) { null }
        }.maxByOrNull { it.time }
    }

    private fun hasLocation() =
        checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED ||
            checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED

    private fun openApp(source: String?, code: Int): PendingIntent {
        val i = Intent(this, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        if (source != null) i.putExtra("sos", source)
        return PendingIntent.getActivity(this, code, i, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
    }

    @Suppress("DEPRECATION")
    private fun vibrate(pattern: LongArray) =
        (getSystemService(Context.VIBRATOR_SERVICE) as Vibrator).vibrate(VibrationEffect.createWaveform(pattern, -1))

    private fun say(bn: String, en: String) = if (prefs(this).getBoolean("bangla", true)) bn else en

    override fun onDestroy() {
        sensors.unregisterListener(this)
        main.removeCallbacks(sendNow)
        wake?.let { if (it.isHeld) it.release() }
        super.onDestroy()
    }

    companion object {
        const val CH_GUARD = "guard"
        const val CH_ALERT = "alert"
        const val ID_GUARD = 41
        const val ID_ALERT = 42
        const val ACTION_CANCEL = "cancel"
        const val ACTION_DEADLINE = "deadline"

        /** True while the Flutter UI is on screen. */
        @Volatile var foreground = false

        /** Alarm raised but not yet handled by the app or sent by the service. */
        @Volatile var pending: String? = null

        fun prefs(c: Context): SharedPreferences = c.getSharedPreferences("guard", Context.MODE_PRIVATE)

        fun start(c: Context) = c.startForegroundService(Intent(c, GuardService::class.java))

        fun setDeadline(c: Context, at: Long?) {
            val am = c.getSystemService(AlarmManager::class.java)
            val pi = PendingIntent.getForegroundService(
                c, 4, Intent(c, GuardService::class.java).setAction(ACTION_DEADLINE),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            am.cancel(pi)
            val e = prefs(c).edit()
            if (at == null) e.remove("deadline") else e.putLong("deadline", at)
            e.apply()
            if (at != null) am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
        }
    }
}
