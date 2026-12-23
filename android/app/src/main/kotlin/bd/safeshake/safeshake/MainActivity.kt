package bd.safeshake.safeshake

import android.Manifest
import android.annotation.SuppressLint
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private val asking = HashMap<Int, MethodChannel.Result>()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (intent?.hasExtra("sos") == true) wakeScreen()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (!intent.hasExtra("sos")) return
        wakeScreen()
        take()?.let { channel?.invokeMethod("pending", it) }
    }

    /** Claims an alarm from the service so the two never send twice. */
    private fun take(): String? {
        val s = GuardService.pending ?: return null
        GuardService.pending = null
        getSystemService(NotificationManager::class.java).cancel(GuardService.ID_ALERT)
        return s
    }

    private fun wakeScreen() {
        if (Build.VERSION.SDK_INT >= 27) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        }
    }

    private fun has(p: String) = checkSelfPermission(p) == PackageManager.PERMISSION_GRANTED

    private fun ask(code: Int, p: String, r: MethodChannel.Result) {
        if (has(p)) return r.success(true)
        asking.remove(code)?.success(false)
        asking[code] = r
        requestPermissions(arrayOf(p), code)
    }

    override fun onRequestPermissionsResult(code: Int, perms: Array<out String>, res: IntArray) {
        super.onRequestPermissionsResult(code, perms, res)
        asking.remove(code)?.success(res.firstOrNull() == PackageManager.PERMISSION_GRANTED)
    }

    @SuppressLint("BatteryLife")
    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        channel = MethodChannel(engine.dartExecutor.binaryMessenger, "safeshake/native").apply {
            setMethodCallHandler { call, r ->
                when (call.method) {
                    "hasSms" -> r.success(Sms.allowed(this@MainActivity))
                    "askSms" -> ask(7001, Manifest.permission.SEND_SMS, r)
                    "askNotifications" ->
                        if (Build.VERSION.SDK_INT >= 33) ask(7002, Manifest.permission.POST_NOTIFICATIONS, r) else r.success(true)
                    "sendSms" -> Sms.send(this@MainActivity, call.argument<List<String>>("numbers")!!, call.argument<String>("text")!!) { r.success(it) }
                    "torch" -> { torch(call.arguments as Boolean); r.success(null) }
                    "startGuard" -> try {
                        GuardService.prefs(this@MainActivity).edit().putBoolean("enabled", true).apply()
                        GuardService.start(this@MainActivity)
                        r.success(true)
                    } catch (e: Exception) {
                        r.success(false)
                    }
                    "stopGuard" -> {
                        GuardService.prefs(this@MainActivity).edit().putBoolean("enabled", false).apply()
                        stopService(Intent(this@MainActivity, GuardService::class.java))
                        r.success(null)
                    }
                    "syncGuard" -> {
                        GuardService.prefs(this@MainActivity).edit()
                            .putString("numbers", call.argument<List<String>>("numbers")!!.joinToString("\n"))
                            .putString("message", call.argument<String>("message"))
                            .putFloat("threshold", call.argument<Double>("threshold")!!.toFloat())
                            .putInt("countdown", call.argument<Int>("countdown")!!)
                            .putBoolean("shake", call.argument<Boolean>("shake")!!)
                            .putBoolean("bangla", call.argument<Boolean>("bangla")!!)
                            .apply()
                        r.success(null)
                    }
                    "setForeground" -> { GuardService.foreground = call.arguments as Boolean; r.success(null) }
                    "setDeadline" -> { GuardService.setDeadline(this@MainActivity, (call.arguments as Number?)?.toLong()); r.success(null) }
                    "takePending" -> r.success(take())
                    "batteryUnrestricted" ->
                        r.success((getSystemService(Context.POWER_SERVICE) as PowerManager).isIgnoringBatteryOptimizations(packageName))
                    "askBattery" -> {
                        try {
                            startActivity(Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, Uri.parse("package:$packageName")))
                        } catch (e: Exception) { /* Some phones have no such screen. */ }
                        r.success(null)
                    }
                    else -> r.notImplemented()
                }
            }
        }
    }

    override fun onDestroy() {
        GuardService.foreground = false
        super.onDestroy()
    }

    private fun torch(on: Boolean) {
        try {
            val cm = getSystemService(Context.CAMERA_SERVICE) as CameraManager
            val id = cm.cameraIdList.firstOrNull {
                cm.getCameraCharacteristics(it).get(CameraCharacteristics.FLASH_INFO_AVAILABLE) == true
            } ?: return
            cm.setTorchMode(id, on)
        } catch (e: Exception) { /* Camera busy. */ }
    }
}
