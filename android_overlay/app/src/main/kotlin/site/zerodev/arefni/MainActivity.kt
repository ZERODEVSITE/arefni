package site.zerodev.arefni

import android.Manifest
import android.app.role.RoleManager
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.ToneGenerator
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.provider.CallLog
import android.provider.ContactsContract
import android.provider.Settings
import android.provider.Telephony
import android.telecom.TelecomManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private var permResult: MethodChannel.Result? = null
    private var player: MediaPlayer? = null
    private var ch: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        Recorder.dir(this) // recordings folder is created automatically on first launch
        File(getExternalFilesDir(null), "Backups").mkdirs()
        CallNotifier.init(this)
    }

    private fun granted(p: String) = ContextCompat.checkSelfPermission(this, p) == PackageManager.PERMISSION_GRANTED

    private fun intentInfo(i: Intent?): Map<String, String>? {
        if (i == null) return null
        val d = i.data
        val a = i.action
        i.getStringExtra("openSms")?.let { return mapOf("type" to "sms", "value" to it, "body" to "") }
        if ((a == Intent.ACTION_DIAL || a == Intent.ACTION_VIEW || a == Intent.ACTION_CALL_BUTTON) && (d == null || d.scheme == "tel"))
            return mapOf("type" to "dial", "value" to (d?.schemeSpecificPart ?: ""))
        if ((a == Intent.ACTION_SENDTO || a == Intent.ACTION_SEND || a == Intent.ACTION_VIEW) && d != null && (d.scheme == "sms" || d.scheme == "smsto" || d.scheme == "mms" || d.scheme == "mmsto"))
            return mapOf("type" to "sms", "value" to (d.schemeSpecificPart ?: ""), "body" to (i.getStringExtra("sms_body") ?: ""))
        return null
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        intentInfo(intent)?.let { ch?.invokeMethod("intent", it) }
    }

    private fun roleHeld(role: String): Boolean {
        if (Build.VERSION.SDK_INT >= 29) return (getSystemService(ROLE_SERVICE) as RoleManager).isRoleHeld(role)
        return when (role) {
            "android.app.role.DIALER", "android.app.role.CALL_SCREENING" ->
                (getSystemService(TELECOM_SERVICE) as TelecomManager).defaultDialerPackage == packageName
            "android.app.role.SMS" -> Telephony.Sms.getDefaultSmsPackage(this) == packageName
            else -> false
        }
    }

    private fun requestRole(role: String) {
        if (Build.VERSION.SDK_INT >= 29) {
            val rm = getSystemService(ROLE_SERVICE) as RoleManager
            if (rm.isRoleAvailable(role)) startActivityForResult(rm.createRequestRoleIntent(role), 202)
            return
        }
        when (role) {
            "android.app.role.DIALER" -> startActivityForResult(
                Intent(TelecomManager.ACTION_CHANGE_DEFAULT_DIALER).putExtra(TelecomManager.EXTRA_CHANGE_DEFAULT_DIALER_PACKAGE_NAME, packageName), 202)
            "android.app.role.SMS" -> startActivityForResult(
                Intent(Telephony.Sms.Intents.ACTION_CHANGE_DEFAULT).putExtra(Telephony.Sms.Intents.EXTRA_PACKAGE_NAME, packageName), 203)
        }
    }

    private fun tone(d: String) {
        val t = when (d) {
            "0" -> ToneGenerator.TONE_DTMF_0; "1" -> ToneGenerator.TONE_DTMF_1; "2" -> ToneGenerator.TONE_DTMF_2
            "3" -> ToneGenerator.TONE_DTMF_3; "4" -> ToneGenerator.TONE_DTMF_4; "5" -> ToneGenerator.TONE_DTMF_5
            "6" -> ToneGenerator.TONE_DTMF_6; "7" -> ToneGenerator.TONE_DTMF_7; "8" -> ToneGenerator.TONE_DTMF_8
            "9" -> ToneGenerator.TONE_DTMF_9; "*" -> ToneGenerator.TONE_DTMF_S; "#" -> ToneGenerator.TONE_DTMF_P
            else -> return
        }
        try {
            val g = ToneGenerator(AudioManager.STREAM_DTMF, 70)
            g.startTone(t, 120)
            Handler(Looper.getMainLooper()).postDelayed({ g.release() }, 220)
        } catch (e: Exception) { }
    }

    private fun smsRows(limit: Int): List<Map<String, Any?>> {
        val out = ArrayList<Map<String, Any?>>()
        if (!granted(Manifest.permission.READ_SMS)) return out
        contentResolver.query(Telephony.Sms.CONTENT_URI,
            arrayOf(Telephony.Sms.ADDRESS, Telephony.Sms.BODY, Telephony.Sms.DATE, Telephony.Sms.TYPE, Telephony.Sms.READ),
            null, null, Telephony.Sms.DATE + " DESC")?.use {
            while (it.moveToNext() && out.size < limit)
                out.add(mapOf("address" to (it.getString(0) ?: ""), "body" to (it.getString(1) ?: ""), "date" to it.getLong(2), "type" to it.getInt(3), "read" to it.getInt(4)))
        }
        return out
    }

    override fun configureFlutterEngine(fe: FlutterEngine) {
        super.configureFlutterEngine(fe)
        val c = MethodChannel(fe.dartExecutor.binaryMessenger, "site.zerodev.arefni/native")
        ch = c
        c.setMethodCallHandler { call, res ->
            try {
                when (call.method) {
                    "syncRules" -> { Rules.save(this, call.arguments as String); res.success(true) }
                    "initialIntent" -> res.success(intentInfo(intent))
                    "requestPermissions" -> {
                        val l = (call.argument<List<String>>("perms") ?: emptyList()).filter { !granted(it) }
                        if (l.isEmpty()) res.success(true)
                        else { permResult = res; ActivityCompat.requestPermissions(this, l.toTypedArray(), 101) }
                    }
                    "permStatus" -> {
                        val m = HashMap<String, Boolean>()
                        for (p in call.argument<List<String>>("perms") ?: emptyList()) m[p] = granted(p)
                        res.success(m)
                    }
                    "roleStatus" -> res.success(mapOf(
                        "dialer" to roleHeld("android.app.role.DIALER"),
                        "screening" to roleHeld("android.app.role.CALL_SCREENING"),
                        "sms" to roleHeld("android.app.role.SMS"),
                        "battery" to ((getSystemService(POWER_SERVICE) as PowerManager).isIgnoringBatteryOptimizations(packageName)),
                        "fullScreen" to (if (Build.VERSION.SDK_INT >= 34) (getSystemService(NOTIFICATION_SERVICE) as android.app.NotificationManager).canUseFullScreenIntent() else true),
                        "sdk" to Build.VERSION.SDK_INT
                    ))
                    "requestRole" -> { requestRole(call.arguments as String); res.success(true) }
                    "openBattery" -> {
                        try { startActivity(Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, Uri.parse("package:$packageName"))) }
                        catch (e: Exception) { startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)) }
                        res.success(true)
                    }
                    "openFullScreen" -> {
                        if (Build.VERSION.SDK_INT >= 34) startActivity(Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT, Uri.parse("package:$packageName")))
                        res.success(true)
                    }
                    "openAppSettings" -> {
                        startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")))
                        res.success(true)
                    }
                    "contacts" -> {
                        val out = ArrayList<Map<String, String>>()
                        if (granted(Manifest.permission.READ_CONTACTS)) {
                            contentResolver.query(ContactsContract.CommonDataKinds.Phone.CONTENT_URI,
                                arrayOf(ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME, ContactsContract.CommonDataKinds.Phone.NUMBER),
                                null, null, ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME + " ASC")?.use {
                                while (it.moveToNext()) out.add(mapOf("name" to (it.getString(0) ?: ""), "number" to (it.getString(1) ?: "")))
                            }
                        }
                        res.success(out)
                    }
                    "callLog" -> {
                        val limit = call.argument<Int>("limit") ?: 300
                        val out = ArrayList<Map<String, Any?>>()
                        if (granted(Manifest.permission.READ_CALL_LOG)) {
                            contentResolver.query(CallLog.Calls.CONTENT_URI,
                                arrayOf(CallLog.Calls.NUMBER, CallLog.Calls.TYPE, CallLog.Calls.DATE, CallLog.Calls.DURATION),
                                null, null, CallLog.Calls.DATE + " DESC")?.use {
                                while (it.moveToNext() && out.size < limit)
                                    out.add(mapOf("number" to (it.getString(0) ?: ""), "type" to it.getInt(1), "date" to it.getLong(2), "duration" to it.getLong(3)))
                            }
                        }
                        res.success(out)
                    }
                    "smsThreads" -> {
                        val groups = LinkedHashMap<String, MutableMap<String, Any?>>()
                        for (m in smsRows(4000)) {
                            val addr = m["address"] as String
                            val k = Rules.smsKey(addr)
                            val g = groups.getOrPut(k) { mutableMapOf("address" to addr, "snippet" to m["body"], "date" to m["date"], "type" to m["type"], "unread" to 0, "count" to 0) }
                            g["count"] = (g["count"] as Int) + 1
                            if (m["type"] == 1 && m["read"] == 0) g["unread"] = (g["unread"] as Int) + 1
                        }
                        res.success(groups.values.toList())
                    }
                    "smsThread" -> {
                        val k = Rules.smsKey(call.argument<String>("address"))
                        val l = smsRows(4000).filter { Rules.smsKey(it["address"] as String) == k }.take(600).reversed()
                        res.success(l)
                    }
                    "markRead" -> {
                        try {
                            val v = android.content.ContentValues().apply { put(Telephony.Sms.READ, 1); put(Telephony.Sms.SEEN, 1) }
                            contentResolver.update(Telephony.Sms.Inbox.CONTENT_URI, v, "address = ? AND read = 0", arrayOf(call.argument<String>("address")))
                        } catch (e: Exception) { }
                        res.success(true)
                    }
                    "sendSms" -> {
                        res.success(granted(Manifest.permission.SEND_SMS) && SmsHelper.send(this, call.argument<String>("address") ?: "", call.argument<String>("body") ?: ""))
                    }
                    "placeCall" -> {
                        val tm = getSystemService(TELECOM_SERVICE) as TelecomManager
                        tm.placeCall(Uri.fromParts("tel", call.arguments as String, null), Bundle())
                        res.success(true)
                    }
                    "tone" -> { tone(call.arguments as String); res.success(true) }
                    "recordings" -> {
                        val files = Recorder.dir(this).listFiles()?.sortedByDescending { it.lastModified() } ?: emptyList()
                        res.success(files.map { mapOf("path" to it.absolutePath, "name" to it.name, "size" to it.length(), "date" to it.lastModified()) })
                    }
                    "deleteRecording" -> res.success(File(call.arguments as String).delete())
                    "play" -> {
                        player?.release()
                        player = MediaPlayer().apply { setDataSource(call.arguments as String); prepare(); start() }
                        res.success(true)
                    }
                    "stopPlay" -> { player?.release(); player = null; res.success(true) }
                    "blockedLog" -> res.success(Rules.blockedLog(this))
                    "clearBlockedLog" -> { Rules.clearLog(this); res.success(true) }
                    "writeBackup" -> {
                        val f = File(File(getExternalFilesDir(null), "Backups"), "arefni_backup_" + System.currentTimeMillis() + ".json")
                        f.writeText(call.arguments as String); res.success(f.absolutePath)
                    }
                    "readBackup" -> {
                        val f = File(getExternalFilesDir(null), "Backups").listFiles()?.maxByOrNull { it.lastModified() }
                        res.success(f?.readText())
                    }
                    "addContact" -> {
                        val i = Intent(ContactsContract.Intents.Insert.ACTION).apply {
                            type = ContactsContract.RawContacts.CONTENT_TYPE
                            putExtra(ContactsContract.Intents.Insert.NAME, call.argument<String>("name"))
                            putExtra(ContactsContract.Intents.Insert.PHONE, call.argument<String>("number"))
                        }
                        startActivity(i); res.success(true)
                    }
                    else -> res.notImplemented()
                }
            } catch (e: Exception) { res.error("ERR", e.message, null) }
        }
    }

    override fun onRequestPermissionsResult(rc: Int, p: Array<out String>, g: IntArray) {
        super.onRequestPermissionsResult(rc, p, g)
        if (rc == 101) { permResult?.success(g.isNotEmpty() && g.all { it == PackageManager.PERMISSION_GRANTED }); permResult = null }
    }
}
