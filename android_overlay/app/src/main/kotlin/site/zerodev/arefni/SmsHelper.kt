package site.zerodev.arefni

import android.content.ContentValues
import android.content.Context
import android.os.Build
import android.provider.Telephony
import android.telephony.SmsManager

object SmsHelper {
    fun send(c: Context, address: String, body: String): Boolean {
        return try {
            val sm = if (Build.VERSION.SDK_INT >= 31) c.getSystemService(SmsManager::class.java) else @Suppress("DEPRECATION") SmsManager.getDefault()
            val parts = sm.divideMessage(body)
            if (parts.size > 1) sm.sendMultipartTextMessage(address, null, parts, null, null)
            else sm.sendTextMessage(address, null, body, null, null)
            try {
                // Only succeeds when this app is the default SMS app.
                val v = ContentValues().apply {
                    put(Telephony.Sms.ADDRESS, address); put(Telephony.Sms.BODY, body)
                    put(Telephony.Sms.DATE, System.currentTimeMillis()); put(Telephony.Sms.READ, 1); put(Telephony.Sms.TYPE, Telephony.Sms.MESSAGE_TYPE_SENT)
                }
                c.contentResolver.insert(Telephony.Sms.Sent.CONTENT_URI, v)
            } catch (e: Exception) { }
            true
        } catch (e: Exception) { false }
    }
}
