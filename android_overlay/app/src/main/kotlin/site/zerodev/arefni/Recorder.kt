package site.zerodev.arefni

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.media.MediaRecorder
import android.os.Build
import androidx.core.content.ContextCompat
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

object Recorder {
    private var mr: MediaRecorder? = null
    val active: Boolean get() = mr != null

    fun dir(c: Context): File {
        val d = File(c.getExternalFilesDir(null), "Recordings")
        if (!d.exists()) d.mkdirs()
        return d
    }

    fun start(c: Context, num: String, source: String = "comm") {
        if (mr != null) return
        if (ContextCompat.checkSelfPermission(c, Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) return
        val name = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.US).format(Date()) + "_" + num.ifEmpty { "hidden" } + ".m4a"
        val f = File(dir(c), name)
        try {
            val r = if (Build.VERSION.SDK_INT >= 31) MediaRecorder(c) else @Suppress("DEPRECATION") MediaRecorder()
            r.setAudioSource(if (source == "mic") MediaRecorder.AudioSource.MIC else MediaRecorder.AudioSource.VOICE_COMMUNICATION)
            r.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            r.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            r.setAudioSamplingRate(44100)
            r.setAudioEncodingBitRate(96000)
            r.setOutputFile(f.absolutePath)
            r.prepare(); r.start()
            mr = r
        } catch (e: Exception) { mr = null; f.delete() }
    }

    fun stop() {
        try { mr?.stop() } catch (e: Exception) { }
        try { mr?.release() } catch (e: Exception) { }
        mr = null
    }
}
