package sa.nodetech.qiraat_mushaf

import android.content.ActivityNotFoundException
import android.content.Intent
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // «الإبلاغ عن خطأ»: the screen taken and the reader's words sent by
        // WhatsApp straight to the app's number (the user, 2026-12-01).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "qiraat/report")
            .setMethodCallHandler { call, result ->
                if (call.method != "whatsapp") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val phone = call.argument<String>("phone") ?: ""
                val text = call.argument<String>("text") ?: ""
                val image = call.argument<String>("image")
                result.success(sendWhatsApp(phone, text, image))
            }
    }

    private fun sendWhatsApp(phone: String, text: String, image: String?): Boolean {
        val send = Intent(Intent.ACTION_SEND).apply {
            putExtra(Intent.EXTRA_TEXT, text)
            // The chat opened on the number itself.
            putExtra("jid", "$phone@s.whatsapp.net")
            if (image != null) {
                val uri = FileProvider.getUriForFile(
                    this@MainActivity,
                    "$packageName.reports",
                    File(image),
                )
                type = "image/png"
                putExtra(Intent.EXTRA_STREAM, uri)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            } else {
                type = "text/plain"
            }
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
