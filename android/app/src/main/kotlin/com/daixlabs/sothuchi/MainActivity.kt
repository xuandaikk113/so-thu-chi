package com.daixlabs.sothuchi

import android.app.Activity
import android.content.ContentValues
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.DocumentsContract
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.FileOutputStream
import java.io.IOException
import java.time.Duration
import java.time.Instant
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    private var pending: MethodChannel.Result? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return
        // Giữ màn chờ tới lúc một đồng xu vừa rơi xong. Ít nhất 150ms để Trang chủ kịp vẽ ổn định bên dưới.
        splashScreen.setOnExitAnimationListener { splash ->
            val now = Instant.now()
            // Không dùng iconAnimationDuration: có máy Android 13 báo 0. Thiếu giờ bắt đầu (null hoặc mốc 1970) thì coi như hình động vừa chạy.
            val start = splash.iconAnimationStart?.takeIf { it > Instant.EPOCH } ?: now
            val elapsed = Duration.between(start, now).toMillis().coerceAtLeast(0L)
            val ready = maxOf(elapsed + 150L, FIRST_LANDING)
            val delay = if (splash.iconView == null) 150L
                else ready - elapsed + Math.floorMod(FIRST_LANDING - ready, COIN_LOOP)
            // Hình động nằm trên lớp riêng, không mờ theo màn chờ.
            splash.iconView?.animate()?.alpha(0f)?.setStartDelay(delay)?.setDuration(250L)
            splash.animate().alpha(0f).setStartDelay(delay).setDuration(250L).withEndAction { splash.remove() }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.daixlabs.sothuchi/backup")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "write" -> inBackground(result) { write(call.argument("json")!!, call.argument("old")) }
                    "pick" -> pick(result)
                    else -> result.notImplemented()
                }
            }
    }

    private fun inBackground(result: MethodChannel.Result, work: () -> Any?) {
        thread {
            try {
                val value = work()
                runOnUiThread { result.success(value) }
            } catch (e: Exception) {
                runOnUiThread { result.error("io", e.message ?: e.toString(), null) }
            }
        }
    }

    /** Luôn còn ít nhất một bản đầy đủ: công bố bản mới, rồi mới xóa bản cũ và đổi tên. */
    private fun write(json: String, old: String?): String {
        val files = MediaStore.Downloads.EXTERNAL_CONTENT_URI
        val fresh = contentResolver.insert(files, ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, "so-thu-chi-backup-moi.json")
            put(MediaStore.MediaColumns.MIME_TYPE, "application/json")
            put(MediaStore.MediaColumns.RELATIVE_PATH, FOLDER)
            put(MediaStore.MediaColumns.IS_PENDING, 1)
        }) ?: throw IOException("Không tạo được file sao lưu")
        try {
            val fd = contentResolver.openFileDescriptor(fresh, "w") ?: throw IOException("Không mở được file sao lưu")
            fd.use {
                val out = FileOutputStream(it.fileDescriptor)
                out.write(json.toByteArray())
                it.fileDescriptor.sync()
            }
            contentResolver.update(fresh, ContentValues().apply { put(MediaStore.MediaColumns.IS_PENDING, 0) }, null, null)
        } catch (e: Exception) {
            contentResolver.delete(fresh, null, null)
            throw e
        }
        try {
            if (old != null) contentResolver.delete(Uri.parse(old), null, null)
        } catch (_: Exception) {
            // File cũ đã bị xóa hoặc không còn thuộc app: thừa một file, không mất gì.
        }
        try {
            contentResolver.update(fresh, ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, "so-thu-chi-backup.json")
            }, null, null)
        } catch (_: Exception) {
            // Tên đã bị file của bản cài trước chiếm: nội dung vẫn đủ, giữ tên tạm.
        }
        return fresh.toString()
    }

    private fun pick(result: MethodChannel.Result) {
        pending?.success(null)
        pending = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("*/*")
            .putExtra(
                DocumentsContract.EXTRA_INITIAL_URI,
                DocumentsContract.buildDocumentUri("com.android.externalstorage.documents", "primary:Download/SoThuChi")
            )
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, PICK)
        } catch (e: Exception) {
            pending = null
            result.error("io", "Không mở được trình chọn file", null)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != PICK) {
            @Suppress("DEPRECATION")
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val result = pending ?: return
        pending = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) return result.success(null)
        inBackground(result) {
            val input = contentResolver.openInputStream(uri) ?: throw IOException("Không đọc được file")
            val out = ByteArrayOutputStream()
            input.use {
                val buffer = ByteArray(64 * 1024)
                while (true) {
                    val n = it.read(buffer)
                    if (n < 0) break
                    out.write(buffer, 0, n)
                    if (out.size() > MAX_BYTES) throw IOException("File quá lớn")
                }
            }
            out.toString("UTF-8")
        }
    }

    private companion object {
        const val FOLDER = "Download/SoThuChi/"

        // Khớp với splash_animated.xml, tính bằng mili giây.
        const val FIRST_LANDING = 800L
        const val COIN_LOOP = 1000L
        const val PICK = 1
        const val MAX_BYTES = 50L * 1024 * 1024
    }
}
