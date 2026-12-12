package io.github.hyperionhxh.triomi

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.OpenableColumns
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.InterruptedIOException
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Multi-select SAF picker for local novel import.
 *
 * Each selected TXT or EPUB is streamed into its own unique app-cache
 * directory under `local-novel-input`, bounded to [MAX_FILE_BYTES], without
 * requesting broad storage permissions and without mutating the originals.
 * Partial or cancelled selections are removed before the result is delivered.
 */
class LocalNovelPicker(private val activity: Activity) {
    private val executor = Executors.newSingleThreadExecutor()
    private val cancelled = AtomicBoolean(false)
    private var pending: MethodChannel.Result? = null
    private var active = false
    private var closed = false

    fun pick(result: MethodChannel.Result) {
        if (active || pending != null) {
            result.error("busy", "已有本地小说选择/复制进行中", null)
            return
        }
        pending = result
        cancelled.set(false)
        try {
            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                addCategory(Intent.CATEGORY_OPENABLE)
                type = "*/*"
                putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
                putExtra(
                    Intent.EXTRA_MIME_TYPES,
                    arrayOf(
                        "text/plain",
                        "application/epub+zip",
                        "application/octet-stream",
                    ),
                )
            }
            activity.startActivityForResult(intent, REQUEST)
        } catch (_: Exception) {
            pending = null
            result.error("picker_failed", "无法打开本地小说选择器", null)
        }
    }

    fun cancel() {
        cancelled.set(true)
    }

    fun onActivityResult(request: Int, result: Int, data: Intent?): Boolean {
        if (request != REQUEST) return false
        if (closed) return true
        val callback = pending ?: return true
        pending = null
        if (result != Activity.RESULT_OK || data == null || cancelled.get()) {
            callback.success(null)
            return true
        }
        val uris = buildList {
            val clip = data.clipData
            if (clip != null) {
                for (i in 0 until clip.itemCount) add(clip.getItemAt(i).uri)
            } else {
                data.data?.let { add(it) }
            }
        }
        if (uris.isEmpty()) {
            callback.success(null)
            return true
        }
        if (uris.size > MAX_FILES) {
            callback.error("file_limit", "一次最多选择 $MAX_FILES 个文件", null)
            return true
        }
        active = true
        executor.execute {
            val created = mutableListOf<File>()
            try {
                val root = File(activity.cacheDir.canonicalFile, ROOT).apply { mkdirs() }
                require(root.isDirectory && root.absoluteFile == root.canonicalFile) { "私有输入目录无效" }
                val entries = mutableListOf<Map<String, String>>()
                var batchBytes = 0L
                for (uri in uris) {
                    if (cancelled.get()) throw InterruptedIOException()
                    var name = "所选文件 ${entries.size + 1}"
                    var folder: File? = null
                    try {
                        require(uri.scheme == "content") { "无法读取所选文档" }
                        name = displayName(uri)
                        val ext = name.substringAfterLast('.', "").lowercase()
                        require(ext in EXTENSIONS) { "仅支持 TXT 或 EPUB" }
                        val staging = java.nio.file.Files.createTempDirectory(root.toPath(), "novel-").toFile()
                        folder = staging
                        val target = File(staging, name)
                        var copied = 0L
                        activity.contentResolver.openInputStream(uri)?.use { input ->
                            target.outputStream().use { output ->
                                val buffer = ByteArray(64 * 1024)
                                while (true) {
                                    if (cancelled.get()) throw InterruptedIOException()
                                    val read = input.read(buffer)
                                    if (read < 0) break
                                    copied += read
                                    require(copied <= MAX_FILE_BYTES) { "单个文件不能超过 256 MiB" }
                                    require(batchBytes + copied <= MAX_BATCH_BYTES) { "一批最多暂存 512 MiB" }
                                    require(staging.usableSpace > read + 16L * 1024 * 1024) { "本地空间不足" }
                                    output.write(buffer, 0, read)
                                }
                            }
                        } ?: error("无法读取所选文档")
                        require(copied > 0) { "所选文件为空" }
                        batchBytes += copied
                        created.add(staging)
                        entries.add(mapOf("path" to target.absolutePath, "name" to name))
                    } catch (error: Exception) {
                        folder?.deleteRecursively()
                        if (cancelled.get()) throw error
                        val message = if (error is IllegalArgumentException) error.message else null
                        entries.add(mapOf("name" to name, "error" to (message ?: "无法读取所选文件")))
                    }
                }
                if (cancelled.get()) throw InterruptedIOException()
                activity.runOnUiThread {
                    active = false
                    if (!closed) callback.success(entries) else created.forEach { it.deleteRecursively() }
                }
            } catch (error: Exception) {
                created.forEach { it.deleteRecursively() }
                activity.runOnUiThread {
                    active = false
                    if (!closed) {
                        if (cancelled.get()) callback.success(null)
                        else callback.error("import_read_failed", error.message ?: "无法读取所选文件", null)
                    }
                }
            }
        }
        return true
    }

    /** Delete only cache copies this picker created, never arbitrary paths. */
    fun deleteCopies(paths: List<String>, result: MethodChannel.Result) {
        executor.execute {
            try {
                val root = File(activity.cacheDir.canonicalFile, ROOT).canonicalFile
                val rootPrefix = root.path + File.separator
                for (path in paths) {
                    if (path.isBlank()) continue
                    val file = File(path).canonicalFile
                    if (!file.path.startsWith(rootPrefix)) continue
                    if (file.isFile) file.delete()
                    val parent = file.parentFile
                    if (parent != null && parent.isDirectory &&
                        parent.parentFile?.canonicalPath == root.path) {
                        parent.deleteRecursively()
                    }
                }
                activity.runOnUiThread { result.success(true) }
            } catch (error: Exception) {
                activity.runOnUiThread {
                    result.error("delete_failed", error.message ?: "无法清理选择缓存", null)
                }
            }
        }
    }

    private fun displayName(uri: Uri): String {
        var name = ""
        activity.contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { cursor ->
            if (cursor.moveToFirst()) name = cursor.getString(0).orEmpty()
        }
        require(safeName(name)) { "文件名无效" }
        return name
    }

    private fun safeName(name: String): Boolean =
        name.isNotBlank() && name != "." && name != ".." && name.length <= 240 &&
            name.none { it == '/' || it == '\\' || it == ':' || it == '\u0000' }

    fun close() {
        closed = true
        cancel()
        pending = null
        executor.shutdownNow()
    }

    companion object {
        private const val REQUEST = 8643
        private const val ROOT = "local-novel-input"
        private const val MAX_FILES = 64
        private const val MAX_FILE_BYTES = 256L * 1024 * 1024
        private const val MAX_BATCH_BYTES = 512L * 1024 * 1024
        private val EXTENSIONS = setOf("txt", "epub")
    }
}
