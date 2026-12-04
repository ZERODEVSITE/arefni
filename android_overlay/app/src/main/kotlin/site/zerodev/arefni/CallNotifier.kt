package site.zerodev.arefni

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build

object CallNotifier {
    private const val CH_IN = "arefni_in"
    private const val CH_ON = "arefni_on"
    private const val CH_BL = "arefni_bl"
    private const val CH_SMS = "arefni_sms"
    const val ID_CALL = 1001

    private fun nm(c: Context) = c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
    private fun flags() = PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= 23) PendingIntent.FLAG_IMMUTABLE else 0)

    fun init(c: Context) {
        if (Build.VERSION.SDK_INT < 26) return
        val m = nm(c)
        fun ch(id: String, name: String, imp: Int, silent: Boolean) {
            val x = NotificationChannel(id, name, imp)
            if (silent) { x.setSound(null, null); x.enableVibration(false) }
            m.createNotificationChannel(x)
        }
        ch(CH_IN, Rules.s(c, "المكالمات الواردة", "Incoming calls"), NotificationManager.IMPORTANCE_HIGH, true)
        ch(CH_ON, Rules.s(c, "المكالمة الجارية", "Ongoing call"), NotificationManager.IMPORTANCE_LOW, true)
        ch(CH_BL, Rules.s(c, "المكالمات المحظورة", "Blocked calls"), NotificationManager.IMPORTANCE_DEFAULT, false)
        ch(CH_SMS, Rules.s(c, "الرسائل", "Messages"), NotificationManager.IMPORTANCE_HIGH, false)
    }

    @Suppress("DEPRECATION")
    private fun builder(c: Context, ch: String): Notification.Builder =
        if (Build.VERSION.SDK_INT >= 26) Notification.Builder(c, ch) else Notification.Builder(c)

    private fun act(c: Context, code: Int, action: String): PendingIntent =
        PendingIntent.getBroadcast(c, code, Intent(c, CallActionReceiver::class.java).setAction(action), flags())

    private fun openCall(c: Context): PendingIntent =
        PendingIntent.getActivity(c, 10, Intent(c, InCallActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP), flags())

    private fun send(c: Context, id: Int, n: Notification) {
        try { nm(c).notify(id, n) } catch (e: Exception) { }
    }

    @Suppress("DEPRECATION")
    fun incoming(c: Context, num: String, name: String?) {
        init(c)
        val title = name ?: if (num.isEmpty()) Rules.s(c, "رقم مخفي", "Hidden number") else num
        val ans = act(c, 11, CallActionReceiver.ANSWER)
        val dec = act(c, 12, CallActionReceiver.DECLINE)
        val b = builder(c, CH_IN)
            .setSmallIcon(android.R.drawable.sym_call_incoming)
            .setContentTitle(title)
            .setContentText(if (name != null) num else Rules.s(c, "مكالمة واردة", "Incoming call"))
            .setCategory(Notification.CATEGORY_CALL)
            .setOngoing(true)
            .setContentIntent(openCall(c))
            .setFullScreenIntent(openCall(c), true)
            .setPriority(Notification.PRIORITY_HIGH)
        if (Build.VERSION.SDK_INT >= 31) {
            val p = android.app.Person.Builder().setName(title).build()
            b.setStyle(Notification.CallStyle.forIncomingCall(p, dec, ans))
        } else {
            b.addAction(0, Rules.s(c, "رفض", "Decline"), dec)
            b.addAction(0, Rules.s(c, "رد", "Answer"), ans)
        }
        send(c, ID_CALL, b.build())
    }

    @Suppress("DEPRECATION")
    fun ongoing(c: Context, num: String, name: String?, connectMs: Long) {
        init(c)
        val title = name ?: if (num.isEmpty()) Rules.s(c, "رقم مخفي", "Hidden number") else num
        val hang = act(c, 13, CallActionReceiver.HANGUP)
        val b = builder(c, CH_ON)
            .setSmallIcon(android.R.drawable.sym_action_call)
            .setContentTitle(title)
            .setContentText(Rules.s(c, "مكالمة جارية", "Ongoing call"))
            .setCategory(Notification.CATEGORY_CALL)
            .setOngoing(true)
            .setContentIntent(openCall(c))
        if (connectMs > 0) b.setWhen(connectMs).setUsesChronometer(true)
        if (Build.VERSION.SDK_INT >= 31) {
            val p = android.app.Person.Builder().setName(title).build()
            b.setStyle(Notification.CallStyle.forOngoingCall(p, hang))
        } else {
            b.addAction(0, Rules.s(c, "إنهاء", "Hang up"), hang)
        }
        send(c, ID_CALL, b.build())
    }

    fun cancelCall(c: Context) { try { nm(c).cancel(ID_CALL) } catch (e: Exception) { } }

    fun blocked(c: Context, num: String, reason: String) {
        if (!Rules.load(c).optBoolean("notifyBlocked", true)) return
        init(c)
        val why = when (reason) {
            "hidden" -> Rules.s(c, "رقم مخفي", "Hidden number")
            "blocked" -> Rules.s(c, "رقم محظور", "Blocked number")
            "prefix" -> Rules.s(c, "بادئة محظورة", "Blocked prefix")
            "spam" -> Rules.s(c, "رقم مزعج", "Spam")
            "foreign" -> Rules.s(c, "رقم دولي", "International")
            "service" -> Rules.s(c, "رقم خدمة", "Service number")
            "notContacts" -> Rules.s(c, "غير محفوظ", "Not in contacts")
            "dnd_silenced" -> Rules.s(c, "تم كتم الرنين (متسألنيش)", "Ringer silenced (Do not disturb)")
            else -> Rules.s(c, "متسألنيش", "Do not disturb")
        }
        val open = PendingIntent.getActivity(c, 20, Intent(c, MainActivity::class.java), flags())
        @Suppress("DEPRECATION")
        val n = builder(c, CH_BL).setSmallIcon(android.R.drawable.ic_lock_silent_mode)
            .setContentTitle(Rules.s(c, "عرّفني: مكالمة محظورة", "Arefni: blocked call"))
            .setContentText("${if (num.isEmpty()) Rules.s(c, "رقم مخفي", "Hidden number") else num}  -  $why")
            .setContentIntent(open).setAutoCancel(true).build()
        send(c, 2000 + (num.hashCode() and 0xff), n)
    }

    fun sms(c: Context, address: String, body: String) {
        init(c)
        val name = Rules.contactName(c, address) ?: address
        val i = Intent(c, MainActivity::class.java).putExtra("openSms", address).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        val open = PendingIntent.getActivity(c, 30 + (address.hashCode() and 0xff), i, flags())
        @Suppress("DEPRECATION")
        val n = builder(c, CH_SMS).setSmallIcon(android.R.drawable.sym_action_email)
            .setContentTitle(name).setContentText(body).setStyle(Notification.BigTextStyle().bigText(body))
            .setContentIntent(open).setAutoCancel(true).setCategory(Notification.CATEGORY_MESSAGE).build()
        send(c, 3000 + (address.hashCode() and 0xff), n)
    }
}
