package com.sajda.sajda

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.app.Activity
import android.content.Intent
import android.media.RingtoneManager
import android.net.Uri

class MainActivity : FlutterActivity() {
    private var soundResult: MethodChannel.Result? = null
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sajda/reminder_sound")
            .setMethodCallHandler { call, result ->
                if (call.method != "choose") { result.notImplemented(); return@setMethodCallHandler }
                if (soundResult != null) { result.error("busy", "Sound picker already open", null); return@setMethodCallHandler }
                val picker = Intent(RingtoneManager.ACTION_RINGTONE_PICKER).apply {
                    putExtra(RingtoneManager.EXTRA_RINGTONE_TYPE, RingtoneManager.TYPE_NOTIFICATION)
                    putExtra(RingtoneManager.EXTRA_RINGTONE_TITLE, "Reminder sound")
                    putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_DEFAULT, true)
                    putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_SILENT, true)
                    val current = call.argument<String>("uri")
                    putExtra(RingtoneManager.EXTRA_RINGTONE_EXISTING_URI, if (current != null) Uri.parse(current) else RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION))
                }
                soundResult = result
                try { startActivityForResult(picker, 8041) }
                catch (e: Exception) { soundResult = null; result.error("unavailable", "No sound picker available", null) }
            }
    }
    @Deprecated("Uses Android's ringtone picker activity result")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != 8041) return
        val result = soundResult ?: return
        soundResult = null
        if (resultCode != Activity.RESULT_OK) { result.success(null); return }
        @Suppress("DEPRECATION")
        val uri = data?.getParcelableExtra<Uri>(RingtoneManager.EXTRA_RINGTONE_PICKED_URI)
        result.success(mapOf("uri" to uri?.toString(), "silent" to (uri == null)))
    }
}
