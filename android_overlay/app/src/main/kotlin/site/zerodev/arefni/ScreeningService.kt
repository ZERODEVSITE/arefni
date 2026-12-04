package site.zerodev.arefni

import android.os.Build
import android.telecom.Call
import android.telecom.CallScreeningService

class ScreeningService : CallScreeningService() {
    override fun onScreenCall(details: Call.Details) {
        val incoming = Build.VERSION.SDK_INT < 29 || details.callDirection == Call.Details.DIRECTION_INCOMING
        if (!incoming) { respondToCall(details, CallResponse.Builder().build()); return }
        val num = details.handle?.schemeSpecificPart
        val d = Rules.decide(this, num)
        val b = CallResponse.Builder()
        when (d.action) {
            Rules.REJECT -> {
                b.setDisallowCall(true).setRejectCall(true).setSkipNotification(true)
                Rules.log(this, num, d.reason)
                CallNotifier.blocked(this, num ?: "", d.reason)
            }
            Rules.SILENCE -> {
                if (Build.VERSION.SDK_INT >= 29) {
                    b.setSilenceCall(true)
                    Rules.log(this, num, "dnd_silenced")
                    CallNotifier.blocked(this, num ?: "", "dnd_silenced")
                } else {
                    b.setDisallowCall(true).setRejectCall(true).setSkipNotification(true)
                    Rules.log(this, num, "dnd")
                }
            }
        }
        respondToCall(details, b.build())
    }
}
