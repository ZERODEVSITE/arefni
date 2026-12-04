package site.zerodev.arefni

import android.content.Context
import android.net.Uri
import android.provider.ContactsContract
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar

object Rules {
    private fun prefs(c: Context) = c.getSharedPreferences("arefni_rules", 0)

    fun save(c: Context, json: String) = prefs(c).edit().putString("json", json).apply()

    fun load(c: Context): JSONObject = try {
        JSONObject(prefs(c).getString("json", "{}") ?: "{}")
    } catch (e: Exception) { JSONObject() }

    fun norm(n: String?): String {
        if (n == null) return ""
        var d = n.filter { it.isDigit() }
        if (d.startsWith("0020")) d = "0" + d.substring(4)
        else if (d.startsWith("20") && d.length == 12) d = "0" + d.substring(2)
        return d
    }

    fun contactName(c: Context, number: String?): String? {
        if (number.isNullOrEmpty()) return null
        return try {
            val uri = Uri.withAppendedPath(ContactsContract.PhoneLookup.CONTENT_FILTER_URI, Uri.encode(number))
            c.contentResolver.query(uri, arrayOf(ContactsContract.PhoneLookup.DISPLAY_NAME), null, null, null)?.use {
                if (it.moveToFirst()) it.getString(0) else null
            }
        } catch (e: Exception) { null }
    }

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

    private fun dndActive(r: JSONObject): Boolean {
        if (!r.optBoolean("dnd")) return false
        val cal = Calendar.getInstance()
        val now = cal.get(Calendar.HOUR_OF_DAY) * 60 + cal.get(Calendar.MINUTE)
        val s = r.optInt("dndStart", 1380); val e = r.optInt("dndEnd", 420)
        return if (s <= e) now in s until e else (now >= s || now < e)
    }

    /** returns Pair(block?, reason) */
    fun decide(c: Context, raw: String?): Pair<Boolean, String> {
        val r = load(c)
        val n = norm(raw)
        if (n.isEmpty()) return Pair(r.optBoolean("hidden"), "hidden")
        if (has(r.optJSONArray("white"), n)) return Pair(false, "white")
        val isContact = contactName(c, raw) != null
        if (has(r.optJSONArray("block"), n)) return Pair(true, "blocked")
        if (startsWithAny(r.optJSONArray("prefix"), n)) return Pair(true, "prefix")
        if (r.optBoolean("spamBlock", true) && has(r.optJSONArray("spam"), n)) return Pair(true, "spam")
        if (r.optBoolean("foreign") && !n.startsWith("0") && n.length >= 8) return Pair(true, "foreign")
        if (r.optBoolean("notContacts") && !isContact) return Pair(true, "notContacts")
        if (dndActive(r) && !(isContact && r.optBoolean("dndContacts", true))) return Pair(true, "dnd")
        return Pair(false, "ok")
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
