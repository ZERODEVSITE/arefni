package site.zerodev.arefni

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.telecom.Call
import android.telecom.VideoProfile

class CallActionReceiver : BroadcastReceiver() {
    companion object {
        const val ANSWER = "site.zerodev.arefni.ANSWER"
        const val DECLINE = "site.zerodev.arefni.DECLINE"
        const val HANGUP = "site.zerodev.arefni.HANGUP"
    }

    override fun onReceive(c: Context, i: Intent) {
        val call = CallService.calls.firstOrNull { it.state == Call.STATE_RINGING } ?: CallService.calls.firstOrNull()
        when (i.action) {
            ANSWER -> {
                call?.answer(VideoProfile.STATE_AUDIO_ONLY)
                c.startActivity(Intent(c, InCallActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            }
            DECLINE -> call?.reject(false, null)
            HANGUP -> call?.disconnect()
        }
    }
}
