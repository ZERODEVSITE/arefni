package site.zerodev.arefni

import android.content.Intent
import android.telecom.Call
import android.telecom.CallAudioState
import android.telecom.InCallService

class CallService : InCallService() {
    companion object {
        var inst: CallService? = null
        val calls = mutableListOf<Call>()
        val incomingIds = HashSet<Int>()
        var onChange: (() -> Unit)? = null
        private val ringStart = HashMap<Call, Long>()
        fun numberOf(c: Call): String = c.details?.handle?.schemeSpecificPart ?: ""
        fun idOf(c: Call): Int = System.identityHashCode(c)
    }

    private val cb = object : Call.Callback() {
        override fun onStateChanged(call: Call, state: Int) {
            if (state == Call.STATE_ACTIVE) maybeRecord(call)
            refreshNotification()
            onChange?.invoke()
        }
    }

    private fun maybeRecord(call: Call) {
        val r = Rules.load(this)
        if (!r.optBoolean("record")) return
        val num = numberOf(call)
        val known = Rules.contactName(this, num) != null
        val ok = when (r.optString("recordMode", "all")) { "unknown" -> !known; "contacts" -> known; else -> true }
        if (ok) Recorder.start(this, Rules.norm(num), r.optString("recordSource", "comm"))
    }

    private fun refreshNotification() {
        val top = calls.firstOrNull()
        if (top == null) { CallNotifier.cancelCall(this); return }
        val num = numberOf(top)
        val name = Rules.contactName(this, num)
        if (top.state == Call.STATE_RINGING) CallNotifier.incoming(this, num, name)
        else CallNotifier.ongoing(this, num, name, top.details.connectTimeMillis)
    }

    override fun onCreate() { super.onCreate(); inst = this; CallNotifier.init(this) }
    override fun onDestroy() { inst = null; super.onDestroy() }

    override fun onCallAdded(call: Call) {
        calls.add(call)
        if (call.state == Call.STATE_RINGING) { ringStart[call] = System.currentTimeMillis(); incomingIds.add(idOf(call)) }
        call.registerCallback(cb)
        refreshNotification()
        try { startActivity(Intent(this, InCallActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) } catch (e: Exception) { }
        onChange?.invoke()
    }

    override fun onCallRemoved(call: Call) {
        calls.remove(call)
        incomingIds.remove(idOf(call))
        call.unregisterCallback(cb)
        val start = ringStart.remove(call)
        if (start != null && call.details.connectTimeMillis == 0L &&
            System.currentTimeMillis() - start < 8000 &&
            Rules.contactName(this, numberOf(call)) == null) {
            Rules.log(this, numberOf(call), "wangiri")
        }
        if (calls.isEmpty()) { Recorder.stop(); CallNotifier.cancelCall(this) } else refreshNotification()
        onChange?.invoke()
    }

    override fun onCallAudioStateChanged(audioState: CallAudioState?) { onChange?.invoke() }
}
