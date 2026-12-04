package site.zerodev.arefni

import android.os.Build
import android.telecom.Call
import android.telecom.CallScreeningService

class ScreeningService : CallScreeningService() {
    override fun onScreenCall(details: Call.Details) {
        val incoming = Build.VERSION.SDK_INT < 29 || details.callDirection == Call.Details.DIRECTION_INCOMING
        if (!incoming) { respondToCall(details, CallResponse.Builder().build()); return }
        val num = details.handle?.schemeSpecificPart
        val (block, why) = Rules.decide(this, num)
        val b = CallResponse.Builder()
        if (block) {
            b.setDisallowCall(true).setRejectCall(true).setSkipNotification(true).setSkipCallLog(false)
            Rules.log(this, num, why)
        }
        respondToCall(details, b.build())
    }
}
