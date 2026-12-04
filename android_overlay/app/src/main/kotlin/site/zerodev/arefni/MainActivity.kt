package site.zerodev.arefni

import android.Manifest
import android.app.role.RoleManager
import android.content.Intent
import android.content.pm.PackageManager
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.CallLog
import android.provider.ContactsContract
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

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        Recorder.dir(this) // auto-create the recordings folder on first launch
        File(getExternalFilesDir(null), "Backups").mkdirs()
    }

    private fun granted(p: String) = ContextCompat.checkSelfPermission(this, p) == PackageManager.PERMISSION_GRANTED

    override fun configureFlutterEngine(fe: FlutterEngine) {
        super.configureFlutterEngine(fe)
        MethodChannel(fe.dartExecutor.binaryMessenger, "site.zerodev.arefni/native").setMethodCallHandler { call, res ->
            try {
                when (call.method) {
                    "syncRules" -> { Rules.save(this, call.arguments as String); res.success(true) }
                    "initialNumber" -> res.success(intent?.data?.schemeSpecificPart)
                    "requestPermissions" -> {
                        val l = (call.argument<List<String>>("perms") ?: emptyList()).filter { !granted(it) }
                        if (l.isEmpty()) res.success(true)
                        else { permResult = res; ActivityCompat.requestPermissions(this, l.toTypedArray(), 101) }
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
                    "sms" -> {
                        val limit = call.argument<Int>("limit") ?: 300
                        val out = ArrayList<Map<String, Any?>>()
                        if (granted(Manifest.permission.READ_SMS)) {
                            contentResolver.query(Telephony.Sms.Inbox.CONTENT_URI,
                                arrayOf(Telephony.Sms.ADDRESS, Telephony.Sms.BODY, Telephony.Sms.DATE),
                                null, null, Telephony.Sms.DATE + " DESC")?.use {
                                while (it.moveToNext() && out.size < limit)
                                    out.add(mapOf("address" to (it.getString(0) ?: ""), "body" to (it.getString(1) ?: ""), "date" to it.getLong(2)))
                            }
                        }
                        res.success(out)
                    }
                    "placeCall" -> {
                        val tm = getSystemService(TELECOM_SERVICE) as TelecomManager
                        tm.placeCall(Uri.fromParts("tel", call.arguments as String, null), android.os.Bundle())
                        res.success(true)
                    }
                    "isRoleHeld" -> {
                        if (Build.VERSION.SDK_INT >= 29) res.success((getSystemService(ROLE_SERVICE) as RoleManager).isRoleHeld(call.arguments as String))
                        else res.success(false)
                    }
                    "requestRole" -> {
                        if (Build.VERSION.SDK_INT >= 29) {
                            val rm = getSystemService(ROLE_SERVICE) as RoleManager
                            startActivityForResult(rm.createRequestRoleIntent(call.arguments as String), 202)
                        }
                        res.success(true)
                    }
                    "recordings" -> {
                        val files = Recorder.dir(this).listFiles()?.sortedByDescending { it.lastModified() } ?: emptyList()
                        res.success(files.map { mapOf("path" to it.absolutePath, "name" to it.name, "size" to it.length(), "date" to it.lastModified()) })
                    }
                    "deleteRecording" -> { res.success(File(call.arguments as String).delete()) }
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
