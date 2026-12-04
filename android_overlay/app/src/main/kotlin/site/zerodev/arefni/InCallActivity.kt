package site.zerodev.arefni

import android.app.Activity
import android.app.AlertDialog
import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.telecom.Call
import android.telecom.CallAudioState
import android.telecom.VideoProfile
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.GridLayout
import android.widget.LinearLayout
import android.widget.TextView
import android.widget.Toast

class InCallActivity : Activity() {
    private val h = Handler(Looper.getMainLooper())
    private lateinit var tName: TextView
    private lateinit var tNum: TextView
    private lateinit var tInfo: TextView
    private lateinit var tState: TextView
    private lateinit var grid: GridLayout
    private lateinit var rowMain: LinearLayout
    private lateinit var bAnswer: TextView
    private lateinit var bEnd: TextView
    private val btn = LinkedHashMap<String, TextView>()
    private val BLUE = 0xFF3B82F6.toInt()
    private val tick = object : Runnable { override fun run() { refresh(); h.postDelayed(this, 1000) } }

    private fun ar() = Rules.load(this).optString("lang", "ar") == "ar"
    private fun s(a: String, e: String) = if (ar()) a else e
    private fun dp(v: Int) = (v * resources.displayMetrics.density).toInt()
    private fun bg(c: Int) = GradientDrawable().apply { cornerRadius = dp(30).toFloat(); setColor(c); setStroke(dp(1), 0x33FFFFFF) }

    private fun txt(size: Float, color: Int, bold: Boolean = false) = TextView(this).apply {
        textSize = size; setTextColor(color); gravity = Gravity.CENTER
        if (bold) setTypeface(typeface, Typeface.BOLD)
    }

    private fun mk(key: String, icon: Int, label: String, onClick: () -> Unit): TextView {
        val b = txt(13f, Color.WHITE)
        b.text = label; b.background = bg(0x1AFFFFFF)
        b.setCompoundDrawablesWithIntrinsicBounds(0, icon, 0, 0); b.compoundDrawablePadding = dp(4)
        b.setPadding(0, dp(8), 0, dp(8))
        b.layoutParams = GridLayout.LayoutParams().apply {
            width = 0; height = dp(70); columnSpec = GridLayout.spec(GridLayout.UNDEFINED, 1f)
            setMargins(dp(6), dp(6), dp(6), dp(6))
        }
        b.setOnClickListener { onClick() }
        btn[key] = b; grid.addView(b); return b
    }

    private fun top(): Call? = CallService.calls.firstOrNull()

    override fun onCreate(st: Bundle?) {
        super.onCreate(st)
        if (Build.VERSION.SDK_INT >= 27) { setShowWhenLocked(true); setTurnScreenOn(true) }
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        window.statusBarColor = 0xFF010207.toInt(); window.navigationBarColor = 0xFF010207.toInt()
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL; setBackgroundColor(0xFF010207.toInt())
            setPadding(dp(16), dp(56), dp(16), dp(32)); gravity = Gravity.CENTER_HORIZONTAL
        }
        tName = txt(30f, Color.WHITE, true); tNum = txt(16f, 0xFF8A97AD.toInt())
        tInfo = txt(14f, BLUE); tState = txt(16f, Color.WHITE)
        root.addView(tName); root.addView(tNum); root.addView(tInfo)
        root.addView(tState, LinearLayout.LayoutParams(-1, -2).apply { topMargin = dp(16) })
        root.addView(View(this), LinearLayout.LayoutParams(-1, 0, 1f))
        grid = GridLayout(this).apply { columnCount = 3 }
        mk("mute", R.drawable.ic_mic, s("كتم", "Mute")) { val on = CallService.inst?.callAudioState?.isMuted ?: false; CallService.inst?.setMuted(!on) }
        mk("speaker", R.drawable.ic_speaker, s("سماعة", "Speaker")) {
            val r = CallService.inst?.callAudioState?.route
            CallService.inst?.setAudioRoute(if (r == CallAudioState.ROUTE_SPEAKER) CallAudioState.ROUTE_EARPIECE else CallAudioState.ROUTE_SPEAKER)
        }
        mk("bt", R.drawable.ic_bluetooth, s("بلوتوث", "Bluetooth")) {
            val a = CallService.inst?.callAudioState
            if (a != null && (a.supportedRouteMask and CallAudioState.ROUTE_BLUETOOTH) != 0)
                CallService.inst?.setAudioRoute(if (a.route == CallAudioState.ROUTE_BLUETOOTH) CallAudioState.ROUTE_EARPIECE else CallAudioState.ROUTE_BLUETOOTH)
            else Toast.makeText(this, s("لا يوجد جهاز بلوتوث", "No Bluetooth device"), Toast.LENGTH_SHORT).show()
        }
        mk("hold", R.drawable.ic_pause, s("انتظار", "Hold")) { top()?.let { if (it.state == Call.STATE_HOLDING) it.unhold() else it.hold() } }
        mk("rec", R.drawable.ic_record, s("تسجيل", "Record")) {
            if (Recorder.active) Recorder.stop() else top()?.let { Recorder.start(this, Rules.norm(CallService.numberOf(it))) }
            refresh()
        }
        mk("keys", R.drawable.ic_keypad, s("أرقام", "Keypad")) { keypad() }
        root.addView(grid, LinearLayout.LayoutParams(-1, -2))
        val add = txt(15f, Color.WHITE); add.text = s("إضافة مكالمة", "Add call"); add.setCompoundDrawablesWithIntrinsicBounds(R.drawable.ic_plus, 0, 0, 0); add.compoundDrawablePadding = dp(8); add.gravity = Gravity.CENTER; add.background = bg(0x1AFFFFFF)
        add.setPadding(0, dp(14), 0, dp(14))
        add.setOnClickListener { startActivity(Intent(Intent.ACTION_DIAL).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) }
        root.addView(add, LinearLayout.LayoutParams(-1, -2).apply { setMargins(dp(6), dp(6), dp(6), dp(6)) })
        rowMain = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
        bAnswer = txt(18f, Color.WHITE, true); bAnswer.text = s("رد", "Answer"); bAnswer.setCompoundDrawablesWithIntrinsicBounds(R.drawable.ic_phone, 0, 0, 0); bAnswer.compoundDrawablePadding = dp(8); bAnswer.background = bg(BLUE)
        bEnd = txt(18f, Color.WHITE, true); bEnd.text = s("إنهاء", "End"); bEnd.setCompoundDrawablesWithIntrinsicBounds(R.drawable.ic_phone_off, 0, 0, 0); bEnd.compoundDrawablePadding = dp(8); bEnd.background = bg(0xFFB91C1C.toInt())
        val lp = { LinearLayout.LayoutParams(0, dp(64), 1f).apply { setMargins(dp(6), dp(10), dp(6), 0) } }
        rowMain.addView(bEnd, lp()); rowMain.addView(bAnswer, lp())
        root.addView(rowMain, LinearLayout.LayoutParams(-1, -2))
        bAnswer.setOnClickListener { top()?.answer(VideoProfile.STATE_AUDIO_ONLY) }
        bEnd.setOnClickListener { top()?.let { if (it.state == Call.STATE_RINGING) it.reject(false, null) else it.disconnect() } }
        setContentView(root)
        CallService.onChange = { runOnUiThread { refresh() } }
    }

    private fun keypad() {
        val g = GridLayout(this).apply { columnCount = 3; setPadding(dp(12), dp(12), dp(12), dp(12)) }
        for (k in "123456789*0#") {
            val t = txt(24f, Color.WHITE, true); t.text = k.toString(); t.setPadding(dp(18), dp(14), dp(18), dp(14))
            t.setOnClickListener { top()?.playDtmfTone(k); h.postDelayed({ top()?.stopDtmfTone() }, 160) }
            g.addView(t, GridLayout.LayoutParams().apply { width = dp(72); height = dp(60) })
        }
        AlertDialog.Builder(this).setView(g).setPositiveButton(s("إغلاق", "Close"), null).show()
    }

    private fun mark(key: String, on: Boolean) { btn[key]?.background = bg(if (on) BLUE else 0x1AFFFFFF) }

    private fun refresh() {
        val call = top()
        if (call == null) { finish(); return }
        val num = CallService.numberOf(call)
        val n = Rules.norm(num)
        val name = Rules.contactName(this, num)
        tName.text = name ?: if (num.isEmpty()) s("رقم مخفي", "Hidden number") else num
        tNum.text = if (name != null) num else ""
        val r = Rules.load(this)
        val info = ArrayList<String>()
        r.optJSONObject("notes")?.optString(n, "")?.takeIf { it.isNotEmpty() }?.let { info.add(it) }
        val spam = r.optJSONArray("spam")
        if (spam != null) for (i in 0 until spam.length()) if (spam.optString(i) == n) info.add(s("رقم مزعج", "Spam"))
        when {
            n.startsWith("010") -> info.add(s("فودافون", "Vodafone"))
            n.startsWith("011") -> info.add(s("اتصالات", "Etisalat"))
            n.startsWith("012") -> info.add(s("أورنج", "Orange"))
            n.startsWith("015") -> info.add(s("وي", "WE"))
            n.isNotEmpty() && !n.startsWith("0") && n.length >= 8 -> info.add(s("دولي", "International"))
        }
        if (name == null && n.isNotEmpty()) info.add(s("غير محفوظ", "Not in contacts"))
        tInfo.text = info.joinToString("   |   ")
        val ringing = call.state == Call.STATE_RINGING
        bAnswer.visibility = if (ringing) View.VISIBLE else View.GONE
        grid.visibility = if (ringing) View.GONE else View.VISIBLE
        tState.text = when (call.state) {
            Call.STATE_RINGING -> s("مكالمة واردة...", "Incoming call...")
            Call.STATE_DIALING, Call.STATE_CONNECTING -> s("جاري الاتصال...", "Calling...")
            Call.STATE_HOLDING -> s("في الانتظار", "On hold")
            Call.STATE_ACTIVE -> {
                val t = ((System.currentTimeMillis() - call.details.connectTimeMillis) / 1000).coerceAtLeast(0)
                String.format("%02d:%02d", t / 60, t % 60)
            }
            else -> ""
        }
        val a = CallService.inst?.callAudioState
        mark("mute", a?.isMuted == true); btn["mute"]?.setCompoundDrawablesWithIntrinsicBounds(0, if (a?.isMuted == true) R.drawable.ic_mic_off else R.drawable.ic_mic, 0, 0)
        mark("speaker", a?.route == CallAudioState.ROUTE_SPEAKER)
        mark("bt", a?.route == CallAudioState.ROUTE_BLUETOOTH)
        mark("hold", call.state == Call.STATE_HOLDING)
        mark("rec", Recorder.active)
    }

    override fun onResume() { super.onResume(); h.post(tick) }
    override fun onPause() { h.removeCallbacks(tick); super.onPause() }
    override fun onDestroy() { CallService.onChange = null; super.onDestroy() }
}
