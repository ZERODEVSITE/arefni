package site.zerodev.arefni

import android.content.Intent
import android.telecom.Call
import android.telecom.CallAudioState
import android.telecom.InCallService

class CallService : InCallService() {
    companion object {
        var inst: CallService? = null
        val calls = mutableListOf<Call>()
        var onChange: (() -> Unit)? = null
        private val ringStart = HashMap<Call, Long>()
        fun numberOf(c: Call): String = c.details?.handle?.schemeSpecificPart ?: ""
    }

    private val cb = object : Call.Callback() {
        override fun onStateChanged(call: Call, state: Int) {
            if (state == Call.STATE_ACTIVE && Rules.load(this@CallService).optBoolean("record"))
                Recorder.start(this@CallService, Rules.norm(numberOf(call)))
            onChange?.invoke()
        }
    }

    override fun onCreate() { super.onCreate(); inst = this }
    override fun onDestroy() { inst = null; super.onDestroy() }

    override fun onCallAdded(call: Call) {
        calls.add(call)
        if (call.state == Call.STATE_RINGING) ringStart[call] = System.currentTimeMillis()
        call.registerCallback(cb)
        startActivity(Intent(this, InCallActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        onChange?.invoke()
    }

    override fun onCallRemoved(call: Call) {
        calls.remove(call)
        call.unregisterCallback(cb)
        val start = ringStart.remove(call)
        if (start != null && call.details.connectTimeMillis == 0L &&
            System.currentTimeMillis() - start < 8000 &&
            Rules.contactName(this, numberOf(call)) == null) {
            Rules.log(this, numberOf(call), "wangiri")
        }
        if (calls.isEmpty()) Recorder.stop()
        onChange?.invoke()
    }

    override fun onCallAudioStateChanged(audioState: CallAudioState?) { onChange?.invoke() }
}
