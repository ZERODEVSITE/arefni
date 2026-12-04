package site.zerodev.arefni

import android.content.Context
import android.net.Uri
import android.provider.ContactsContract
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar

object Rules {
    const val ALLOW = 0
    const val REJECT = 1
    const val SILENCE = 2

    data class Decision(val action: Int, val reason: String)
    data class Who(val name: String?, val starred: Boolean)

    private fun prefs(c: Context) = c.getSharedPreferences("arefni_rules", 0)
    fun save(c: Context, json: String) = prefs(c).edit().putString("json", json).apply()
    fun load(c: Context): JSONObject = try { JSONObject(prefs(c).getString("json", "{}") ?: "{}") } catch (e: Exception) { JSONObject() }
    fun lang(c: Context): String = load(c).optString("lang", "ar")
    fun s(c: Context, ar: String, en: String) = if (lang(c) == "ar") ar else en

    fun norm(n: String?): String {
        if (n == null) return ""
        var d = n.filter { it.isDigit() }
        if (d.startsWith("0020")) d = "0" + d.substring(4)
        else if (d.startsWith("20") && d.length == 12) d = "0" + d.substring(2)
        return d
    }

    /** Key used for SMS senders: digits for numbers, lower-case text for alphanumeric senders. */
    fun smsKey(a: String?): String {
        if (a == null) return ""
        return if (a.any { it.isLetter() }) a.trim().lowercase() else norm(a)
    }

    fun who(c: Context, number: String?): Who {
        if (number.isNullOrEmpty()) return Who(null, false)
        return try {
            val uri = Uri.withAppendedPath(ContactsContract.PhoneLookup.CONTENT_FILTER_URI, Uri.encode(number))
            c.contentResolver.query(uri, arrayOf(ContactsContract.PhoneLookup.DISPLAY_NAME, ContactsContract.PhoneLookup.STARRED), null, null, null)?.use {
                if (it.moveToFirst()) Who(it.getString(0), it.getInt(1) == 1) else Who(null, false)
            } ?: Who(null, false)
        } catch (e: Exception) { Who(null, false) }
    }

    fun contactName(c: Context, number: String?): String? = who(c, number).name

    private fun has(a: JSONArray?, v: String): Boolean {
        if (a == null) return false
        for (i in 0 until a.length()) if (a.optString(i) == v) return true
        return false
    }

    private fun startsWithAny(a: JSONArray?, v: String): Boolean {
        if (a == null) return false
        for (i in 0 until a.length()) { val p = a.optString(i); if (p.isNotEmpty() && v.startsWith(p)) return true }
        return false
    }

    fun isSpam(c: Context, number: String?): Boolean = has(load(c).optJSONArray("spam"), norm(number))
    fun note(c: Context, number: String?): String = load(c).optJSONObject("notes")?.optString(norm(number), "") ?: ""

    /** Is the Do-Not-Disturb window active right now (manual timer or weekly schedule)? */
    fun dndActive(r: JSONObject): Boolean {
        val now = System.currentTimeMillis()
        if (r.optLong("dndUntil", 0L) > now) return true
        if (!r.optBoolean("dnd")) return false
        val cal = Calendar.getInstance()
        val nowM = cal.get(Calendar.HOUR_OF_DAY) * 60 + cal.get(Calendar.MINUTE)
        val s = r.optInt("dndStart", 1380)
        val e = r.optInt("dndEnd", 420)
        val days = r.optInt("dndDays", 127)
        val today = cal.get(Calendar.DAY_OF_WEEK) - 1 // 0 = Sunday
        val yest = (today + 6) % 7
        fun day(d: Int) = ((days shr d) and 1) == 1
        return when {
            s == e -> day(today)
            s < e -> nowM in s until e && day(today)
            else -> (nowM >= s && day(today)) || (nowM < e && day(yest))
        }
    }

    /** A second call from the same number within 3 minutes counts as urgent. */
    private fun repeated(c: Context, n: String): Boolean {
        if (n.isEmpty()) return false
        val p = prefs(c)
        val o = try { JSONObject(p.getString("recent", "{}") ?: "{}") } catch (e: Exception) { JSONObject() }
        val now = System.currentTimeMillis()
        val last = o.optLong(n, 0L)
        o.put(n, now)
        val keys = ArrayList<String>(); val it = o.keys(); while (it.hasNext()) keys.add(it.next())
        for (k in keys) if (now - o.optLong(k) > 3600000L) o.remove(k)
        p.edit().putString("recent", o.toString()).apply()
        return last > 0 && now - last < 180000L
    }

    fun decide(c: Context, raw: String?): Decision {
        val r = load(c)
        val n = norm(raw)
        if (n.isEmpty()) {
            if (r.optBoolean("hidden")) return Decision(REJECT, "hidden")
        } else {
            if (n.length == 3 && !n.startsWith("0")) return Decision(ALLOW, "emergency")
            if (has(r.optJSONArray("white"), n)) return Decision(ALLOW, "white")
        }
        val w = who(c, raw)
        if (n.isNotEmpty()) {
            if (has(r.optJSONArray("block"), n)) return Decision(REJECT, "blocked")
            if (startsWithAny(r.optJSONArray("prefix"), n)) return Decision(REJECT, "prefix")
            if (r.optBoolean("spamBlock", true) && has(r.optJSONArray("spam"), n)) return Decision(REJECT, "spam")
            if (r.optBoolean("foreign") && !n.startsWith("0") && n.length >= 8) return Decision(REJECT, "foreign")
            if (r.optBoolean("service") && w.name == null && n.length in 4..5 && n.startsWith("1")) return Decision(REJECT, "service")
            if (r.optBoolean("notContacts") && w.name == null) return Decision(REJECT, "notContacts")
        }
        val rep = repeated(c, n)
        if (dndActive(r)) {
            val ok = (r.optBoolean("dndContacts", true) && w.name != null) ||
                    (r.optBoolean("dndStarred", true) && w.starred) ||
                    (r.optBoolean("dndRepeat", true) && rep)
            if (!ok) return Decision(if (r.optString("dndMode", "reject") == "silence") SILENCE else REJECT, "dnd")
        }
        return Decision(ALLOW, "ok")
    }

    fun smsBlocked(c: Context, address: String?): Boolean {
        val r = load(c)
        val k = smsKey(address)
        return has(r.optJSONArray("block"), k) || has(r.optJSONArray("spam"), k)
    }

    fun log(c: Context, number: String?, reason: String) {
        val p = prefs(c)
        val arr = try { JSONArray(p.getString("blog", "[]")) } catch (e: Exception) { JSONArray() }
        val o = JSONObject().put("n", number ?: "").put("r", reason).put("t", System.currentTimeMillis())
        val out = JSONArray().put(o)
        for (i in 0 until minOf(arr.length(), 499)) out.put(arr.get(i))
        p.edit().putString("blog", out.toString()).apply()
    }

    fun blockedLog(c: Context): String = prefs(c).getString("blog", "[]") ?: "[]"
    fun clearLog(c: Context) = prefs(c).edit().remove("blog").apply()
}
