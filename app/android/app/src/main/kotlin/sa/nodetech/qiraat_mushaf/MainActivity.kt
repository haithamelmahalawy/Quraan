package sa.nodetech.qiraat_mushaf

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // «الإبلاغ عن خطأ»: the screen taken, the reader's words and his voice
        // clip sent by WhatsApp straight to the app's number (the user,
        // 2026-12-01).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "qiraat/report")
            .setMethodCallHandler { call, result ->
                if (call.method != "whatsapp") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val phone = call.argument<String>("phone") ?: ""
                val text = call.argument<String>("text") ?: ""
                val files = listOfNotNull(
                    call.argument<String>("image"),
                    call.argument<String>("audio"),
                )
                result.success(sendWhatsApp(phone, text, files))
            }
    }

    private fun uriOf(path: String): Uri =
        FileProvider.getUriForFile(this, "$packageName.reports", File(path))

    private fun sendWhatsApp(phone: String, text: String, files: List<String>): Boolean {
        val uris = ArrayList(files.map(::uriOf))
        val send = when (uris.size) {
            0 -> Intent(Intent.ACTION_SEND).setType("text/plain")
            1 -> Intent(Intent.ACTION_SEND)
                .setType(if (files[0].endsWith(".png")) "image/png" else "audio/*")
                .putExtra(Intent.EXTRA_STREAM, uris[0])
            else -> Intent(Intent.ACTION_SEND_MULTIPLE)
                .setType("*/*")
                .putParcelableArrayListExtra(Intent.EXTRA_STREAM, uris)
        }.apply {
            putExtra(Intent.EXTRA_TEXT, text)
            // The chat opened on the number itself.
            putExtra("jid", "$phone@s.whatsapp.net")
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        // WhatsApp, or WhatsApp Business.
        for (app in listOf("com.whatsapp", "com.whatsapp.w4b")) {
            try {
                startActivity(Intent(send).setPackage(app))
                return true
            } catch (_: ActivityNotFoundException) {
            }
        }
        return false
    }
}
