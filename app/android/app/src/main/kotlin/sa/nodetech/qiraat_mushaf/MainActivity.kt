package sa.nodetech.qiraat_mushaf

import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.ContentValues
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.Drawable
import java.io.ByteArrayOutputStream
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    /// The voice clip sent after the picture, once WhatsApp gives the app back.
    private var pendingAudio: Pair<String, String>? = null

    /// The printed page's code: its link, told to the app (the user,
    /// 2026-12-28).
    private var links: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        links = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "qiraat/link").apply {
            setMethodCallHandler { call, result ->
                if (call.method != "initial") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                // Once: the link the app was opened by.
                val link = intent?.takeIf { it.action == Intent.ACTION_VIEW }?.dataString
                intent?.data = null
                result.success(link)
            }
        }
        // «الإبلاغ عن خطأ»: the screen taken with the reader's words, then his
        // voice clip, sent by WhatsApp straight to the app's number (the user,
        // 2026-12-01).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "qiraat/report")
            .setMethodCallHandler { call, result ->
                // The mushaf's PDF: shared or saved where the reader chooses
                // (the user, 2026-12-02).
                // A copy kept in «التنزيلات/مصحف القراءات», where the reader
                // finds it again; its place told back (the user, 2026-12-02).
                if (call.method == "saveDownload") {
                    val path = call.argument<String>("path")
                    val name = call.argument<String>("name") ?: "mushaf.pdf"
                    val mime = call.argument<String>("mime") ?: "application/pdf"
                    if (path == null) {
                        result.success(null)
                        return@setMethodCallHandler
                    }
                    try {
                        result.success(saveDownload(File(path), name, mime))
                    } catch (e: Exception) {
                        result.error("save", e.message, null)
                    }
                    return@setMethodCallHandler
                }
                // The apps that take a PDF (WhatsApp, Telegram, Facebook, mail,
                // Drive...), with their names and icons, for the app's own
                // share sheet: the system's chooser showed nothing on some
                // devices (the user, 2026-12-03).
                if (call.method == "shareTargets") {
                    try {
                        result.success(shareTargets(call.argument<String>("mime") ?: "application/pdf"))
                    } catch (e: Exception) {
                        result.error("targets", e.message, null)
                    }
                    return@setMethodCallHandler
                }
                if (call.method == "share") {
                    val path = call.argument<String>("path")
                    if (path == null) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    try {
                        val uri = uriOf(path)
                        val mime = call.argument<String>("mime") ?: "application/pdf"
                        val title = call.argument<String>("title") ?: ""
                        val send = Intent(Intent.ACTION_SEND).apply {
                            type = mime
                            putExtra(Intent.EXTRA_STREAM, uri)
                            putExtra(Intent.EXTRA_SUBJECT, title)
                            // The read granted through the chooser too.
                            clipData = ClipData.newUri(contentResolver, title, uri)
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        }
                        val app = call.argument<String>("package")
                        val activity = call.argument<String>("activity")
                        if (app != null && activity != null) {
                            startActivity(send.setClassName(app, activity))
                        } else {
                            val chooser = Intent.createChooser(send, title).apply {
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            }
                            startActivity(chooser)
                        }
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("share", e.message, null)
                    }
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

    /// [source] copied into the public Downloads (Android 10 and later), or
    /// the app's own Downloads before it; the place written, as shown.
    private fun saveDownload(source: File, name: String, mime: String): String {
        val folder = "مصحف القراءات"
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val values = ContentValues().apply {
                put(MediaStore.Downloads.DISPLAY_NAME, name)
                put(MediaStore.Downloads.MIME_TYPE, mime)
                put(MediaStore.Downloads.RELATIVE_PATH, "${Environment.DIRECTORY_DOWNLOADS}/$folder")
            }
            val uri = contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                ?: throw IllegalStateException("no Downloads")
            contentResolver.openOutputStream(uri)!!.use { out ->
                source.inputStream().use { it.copyTo(out) }
            }
            return "${Environment.DIRECTORY_DOWNLOADS}/$folder/$name"
        }
        val dir = File(getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS), folder)
        dir.mkdirs()
        source.copyTo(File(dir, name), overwrite = true)
        return File(dir, name).path
    }

    /// Every activity that takes a file of [mime]: its app, activity, name
    /// and icon (a PNG), one row each.
    private fun shareTargets(mime: String): List<Map<String, Any>> {
        val send = Intent(Intent.ACTION_SEND).setType(mime)
        val found = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            packageManager.queryIntentActivities(send, PackageManager.ResolveInfoFlags.of(0))
        } else {
            @Suppress("DEPRECATION")
            packageManager.queryIntentActivities(send, 0)
        }
        return found.filter { it.activityInfo.packageName != packageName }.map { info ->
            mapOf(
                "package" to info.activityInfo.packageName,
                "activity" to info.activityInfo.name,
                "label" to info.loadLabel(packageManager).toString(),
                "icon" to pngOf(info.loadIcon(packageManager)),
            )
        }
    }

    /// [icon] drawn at 96 pixels as a PNG.
    private fun pngOf(icon: Drawable): ByteArray {
        val size = 96
        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        icon.setBounds(0, 0, size, size)
        icon.draw(canvas)
        val out = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
        bitmap.recycle()
        return out.toByteArray()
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

    /// A code scanned while the app is open.
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (intent.action != Intent.ACTION_VIEW) return
        val link = intent.dataString ?: return
        intent.data = null
        links?.invokeMethod("open", link)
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
