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
    /// The voice clip sent after the picture, once WhatsApp gives the app back.
    private var pendingAudio: Pair<String, String>? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // «الإبلاغ عن خطأ»: the screen taken with the reader's words, then his
        // voice clip, sent by WhatsApp straight to the app's number (the user,
        // 2026-12-01).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "qiraat/report")
            .setMethodCallHandler { call, result ->
                // The mushaf's PDF: shared or saved where the reader chooses
                // (the user, 2026-12-02).
                if (call.method == "share") {
                    val path = call.argument<String>("path")
                    if (path == null) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    val send = Intent(Intent.ACTION_SEND).apply {
                        type = call.argument<String>("mime") ?: "application/pdf"
                        putExtra(Intent.EXTRA_STREAM, uriOf(path))
                        putExtra(Intent.EXTRA_SUBJECT, call.argument<String>("title") ?: "")
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    }
                    startActivity(Intent.createChooser(send, call.argument<String>("title")))
                    result.success(true)
                    return@setMethodCallHandler
                }
                if (call.method != "whatsapp") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val phone = call.argument<String>("phone") ?: ""
                val text = call.argument<String>("text") ?: ""
                val image = call.argument<String>("image")
                val audio = call.argument<String>("audio")
                result.success(sendWhatsApp(phone, text, image, audio))
            }
    }

    private fun uriOf(path: String): Uri =
        FileProvider.getUriForFile(this, "$packageName.reports", File(path))

    /// One file, or the words alone, to the number's chat.
    private fun intentTo(phone: String, text: String?, file: String?, type: String) =
        Intent(Intent.ACTION_SEND).apply {
            this.type = type
            if (text != null) putExtra(Intent.EXTRA_TEXT, text)
            if (file != null) {
                putExtra(Intent.EXTRA_STREAM, uriOf(file))
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            // The chat opened on the number itself.
            putExtra("jid", "$phone@s.whatsapp.net")
        }

    /// [send] given to WhatsApp, or WhatsApp Business; for its result where
    /// [request] is set.
    private fun launch(send: Intent, request: Int? = null): Boolean {
        for (app in listOf("com.whatsapp", "com.whatsapp.w4b")) {
            try {
                val target = Intent(send).setPackage(app)
                if (request == null) startActivity(target)
                else startActivityForResult(target, request)
                return true
            } catch (_: ActivityNotFoundException) {
            }
        }
        return false
    }

    private fun sendWhatsApp(
        phone: String,
        text: String,
        image: String?,
        audio: String?,
    ): Boolean {
        // The picture as a picture, the words its caption; the voice clip in a
        // message of its own after it.
        val first = when {
            image != null -> intentTo(phone, text, image, "image/png")
            audio != null -> intentTo(phone, text, audio, "audio/mp4")
            else -> intentTo(phone, text, null, "text/plain")
        }
        if (image != null && audio != null) {
            pendingAudio = phone to audio
            return launch(first, REPORT_PICTURE)
        }
        return launch(first)
    }

    @Deprecated("The voice clip after the picture.")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != REPORT_PICTURE) return
        val (phone, audio) = pendingAudio ?: return
        pendingAudio = null
        launch(intentTo(phone, null, audio, "audio/mp4"))
    }

    private companion object {
        const val REPORT_PICTURE = 7101
    }
}
