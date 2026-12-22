package vn.sothuchi.app

import android.app.Activity
import android.content.ContentUris
import android.content.ContentValues
import android.content.Intent
import android.net.Uri
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.FileOutputStream
import java.io.IOException
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    private var pending: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "vn.sothuchi.app/backup")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "write" -> inBackground(result) { write(call.arguments as String); null }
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
    private fun write(json: String) {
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
        deleteOlder(files, ContentUris.parseId(fresh))
        try {
            contentResolver.update(fresh, ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, "so-thu-chi-backup.json")
            }, null, null)
        } catch (_: Exception) {
            // Tên đã bị file của bản cài trước chiếm: nội dung vẫn đủ, giữ tên tạm.
        }
    }

    /** Không có quyền đọc bộ nhớ nên truy vấn chỉ thấy file do chính bản cài này tạo. */
    private fun deleteOlder(files: Uri, keep: Long) {
        val old = mutableListOf<Long>()
        contentResolver.query(
            files, arrayOf(MediaStore.MediaColumns._ID),
            "${MediaStore.MediaColumns.RELATIVE_PATH} = ? AND ${MediaStore.MediaColumns.OWNER_PACKAGE_NAME} = ?",
            arrayOf(FOLDER, packageName), null
        )?.use { while (it.moveToNext()) old += it.getLong(0) }
        old.filter { it != keep }.forEach { contentResolver.delete(ContentUris.withAppendedId(files, it), null, null) }
    }

    private fun pick(result: MethodChannel.Result) {
        pending?.success(null)
        pending = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("*/*")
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
            val size = contentResolver.openAssetFileDescriptor(uri, "r")?.use { it.length } ?: -1
            if (size > MAX_BYTES) throw IOException("File quá lớn")
            contentResolver.openInputStream(uri)?.use { it.readBytes().toString(Charsets.UTF_8) }
                ?: throw IOException("Không đọc được file")
        }
    }

    private companion object {
        const val FOLDER = "Download/SoThuChi/"
        const val PICK = 1
        const val MAX_BYTES = 50L * 1024 * 1024
    }
}
