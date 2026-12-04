package site.zerodev.arefni

import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.telecom.Call
import android.telecom.CallAudioState
import android.telecom.VideoProfile
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** The in-call screen is a Flutter UI (route /incall) driven by this channel. */
class InCallActivity : FlutterActivity() {
    private var ch: MethodChannel? = null

    override fun getInitialRoute(): String = "/incall"

    override fun onCreate(savedInstanceState: Bundle?) {
        if (Build.VERSION.SDK_INT >= 27) { setShowWhenLocked(true); setTurnScreenOn(true) }
        else @Suppress("DEPRECATION") window.addFlags(WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(fe: FlutterEngine) {
        super.configureFlutterEngine(fe)
        val c = MethodChannel(fe.dartExecutor.binaryMessenger, "site.zerodev.arefni/call")
        ch = c
        c.setMethodCallHandler { call, res ->
            try { handle(call, res) } catch (e: Exception) { res.error("ERR", e.message, null) }
        }
        CallService.onChange = { runOnUiThread { ch?.invokeMethod("changed", null) } }
    }

    override fun onDestroy() { CallService.onChange = null; super.onDestroy() }

    private fun byId(id: Int?): Call? = CallService.calls.firstOrNull { CallService.idOf(it) == id } ?: CallService.calls.firstOrNull()

    private fun stateName(s: Int) = when (s) {
        Call.STATE_RINGING -> "ringing"
        Call.STATE_DIALING, Call.STATE_CONNECTING, Call.STATE_NEW -> "dialing"
        Call.STATE_ACTIVE -> "active"
        Call.STATE_HOLDING -> "holding"
        else -> "ended"
    }

    private fun handle(call: MethodCall, res: MethodChannel.Result) {
        val svc = CallService.inst
        when (call.method) {
            "state" -> {
                val list = CallService.calls.map { c ->
                    val num = CallService.numberOf(c)
                    mapOf(
                        "id" to CallService.idOf(c), "number" to num,
                        "name" to Rules.contactName(this, num),
                        "note" to Rules.note(this, num),
                        "spam" to Rules.isSpam(this, num),
                        "state" to stateName(c.state),
                        "connectMs" to c.details.connectTimeMillis,
                        "incoming" to CallService.incomingIds.contains(CallService.idOf(c))
                    )
                }
                val a = svc?.callAudioState
                res.success(mapOf(
                    "calls" to list, "muted" to (a?.isMuted ?: false), "route" to (a?.route ?: 1),
                    "routes" to (a?.supportedRouteMask ?: 0), "recording" to Recorder.active
                ))
            }
            "answer" -> { byId(call.argument<Int>("id"))?.answer(VideoProfile.STATE_AUDIO_ONLY); res.success(true) }
            "reject" -> { byId(call.argument<Int>("id"))?.reject(false, null); res.success(true) }
            "hangup" -> { byId(call.argument<Int>("id"))?.disconnect(); res.success(true) }
            "hold" -> {
                val c = byId(call.argument<Int>("id"))
                if (call.argument<Boolean>("on") == true) c?.hold() else c?.unhold()
                res.success(true)
            }
            "swap" -> {
                val target = byId(call.argument<Int>("id"))
                CallService.calls.filter { it != target && it.state == Call.STATE_ACTIVE }.forEach { it.hold() }
                target?.unhold(); res.success(true)
            }
            "merge" -> {
                val l = CallService.calls
                if (l.size >= 2) l[0].conference(l[1])
                res.success(true)
            }
            "mute" -> { svc?.setMuted(call.argument<Boolean>("on") == true); res.success(true) }
            "route" -> { svc?.setAudioRoute(call.argument<Int>("mask") ?: CallAudioState.ROUTE_EARPIECE); res.success(true) }
            "dtmf" -> {
                val c = byId(call.argument<Int>("id"))
                val d = call.argument<String>("digit") ?: ""
                if (d.isNotEmpty()) { c?.playDtmfTone(d[0]); window.decorView.postDelayed({ c?.stopDtmfTone() }, 160) }
                res.success(true)
            }
            "record" -> {
                if (call.argument<Boolean>("on") == true) {
                    val c = CallService.calls.firstOrNull()
                    val r = Rules.load(this)
                    Recorder.start(this, Rules.norm(c?.let { CallService.numberOf(it) } ?: ""), r.optString("recordSource", "comm"))
                } else Recorder.stop()
                res.success(Recorder.active)
            }
            "quickReply" -> {
                val c = byId(call.argument<Int>("id"))
                val num = c?.let { CallService.numberOf(it) } ?: ""
                c?.reject(false, null)
                val ok = num.isNotEmpty() && SmsHelper.send(this, num, call.argument<String>("text") ?: "")
                res.success(ok)
            }
            "addCall" -> {
                startActivity(Intent(Intent.ACTION_DIAL).setClass(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                res.success(true)
            }
            "finish" -> { res.success(true); finish() }
            else -> res.notImplemented()
        }
    }
}
