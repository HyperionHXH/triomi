package io.github.hyperionhxh.triomi

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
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
    private var pickingDirectory = false
    private var active = false
    private var closed = false

    fun pick(result: MethodChannel.Result, directory: Boolean) {
        if (active || pending != null) {
            result.error("busy", "已有本地小说选择/复制进行中", null)
            return
        }
        pending = result
        pickingDirectory = directory
        cancelled.set(false)
        try {
            val intent = if (directory) {
                Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            } else Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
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
        val directory = pickingDirectory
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
                val entries = mutableListOf<Map<String, String>>()
                val documents = if (directory) folderDocuments(requireNotNull(data.data), entries) else uris.map { it to null }
                val root = File(activity.cacheDir.canonicalFile, ROOT).apply { mkdirs() }
                require(root.isDirectory && root.absoluteFile == root.canonicalFile) { "私有输入目录无效" }
                // Only the first picker in this app process can reclaim copies
                // left by a previous process; never sweep a live import.
                if (sweptPreviousProcess.compareAndSet(false, true)) {
                    root.listFiles()?.forEach { stale ->
                        if (stale.name.matches(STAGING_NAME) && stale.isDirectory && stale.absoluteFile == stale.canonicalFile) {
                            stale.listFiles()?.forEach { file ->
                                if (file.isFile && file.absoluteFile == file.canonicalFile) file.delete()
                            }
                            stale.delete()
                        }
                    }
                }
                val buffer = ByteArray(64 * 1024)
                var batchBytes = 0L
                for ((uri, selectedName) in documents) {
                    if (cancelled.get()) throw InterruptedIOException()
                    var name = "所选文件 ${entries.size + 1}"
                    var folder: File? = null
                    try {
                        require(uri.scheme == "content") { "无法读取所选文档" }
                        name = selectedName ?: displayName(uri)
                        val ext = name.substringAfterLast('.', "").lowercase()
                        require(ext in EXTENSIONS && name.length > ext.length + 1) { "仅支持 TXT 或 EPUB" }
                        val staging = java.nio.file.Files.createTempDirectory(root.toPath(), "novel-").toFile()
                        folder = staging
                        val target = File(staging, "book.$ext")
                        var copied = 0L
                        activity.contentResolver.openInputStream(uri)?.use { input ->
                            target.outputStream().use { output ->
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
        if (closed) {
            result.success(null)
            return
        }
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

    private fun folderDocuments(tree: Uri, errors: MutableList<Map<String, String>>): List<Pair<Uri, String>> {
        require(tree.scheme == "content" && DocumentsContract.isTreeUri(tree)) { "请选择系统文件夹" }
        val books = mutableListOf<Pair<Uri, String>>()
        val visited = mutableSetOf<String>()
        val projection = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_MIME_TYPE,
        )
        var scanned = 0
        fun visit(id: String, name: String, depth: Int) {
            require(depth <= 32) { "文件夹嵌套超过 32 层" }
            if (!visited.add(id)) return
            val children = DocumentsContract.buildChildDocumentsUriUsingTree(tree, id)
            val folders = mutableListOf<Pair<String, String>>()
            val cursor = try {
                activity.contentResolver.query(children, projection, null, null, null)
            } catch (error: Exception) {
                if (depth == 0) throw error
                null
            }
            if (cursor == null) {
                check(depth > 0) { "无法读取所选文件夹" }
                errors.add(mapOf("name" to name, "error" to "无法读取子文件夹"))
                return
            }
            cursor.use {
                while (it.moveToNext()) {
                    if (cancelled.get()) throw InterruptedIOException()
                    require(++scanned <= 20000) { "文件夹超过 20000 个条目" }
                    val child = it.getString(0)
                    val display = it.getString(1).orEmpty()
                    if (child.isNullOrEmpty() || display.isBlank()) continue
                    if (it.getString(2) == DocumentsContract.Document.MIME_TYPE_DIR) {
                        folders.add(child to display)
                    } else {
                        val ext = display.substringAfterLast('.', "").lowercase()
                        if (ext !in EXTENSIONS || display.length <= ext.length + 1) continue
                        require(books.size < 512) { "一次最多导入 512 本" }
                        books.add(DocumentsContract.buildDocumentUriUsingTree(tree, child) to display)
                    }
                }
            }
            for ((folder, display) in folders) visit(folder, display, depth + 1)
        }
        visit(DocumentsContract.getTreeDocumentId(tree), "", 0)
        require(books.isNotEmpty() || errors.isNotEmpty()) { "文件夹内没有 TXT 或 EPUB" }
        return books.sortedBy { it.second }
    }

    private fun displayName(uri: Uri): String {
        var name = ""
        activity.contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { cursor ->
            if (cursor.moveToFirst()) name = cursor.getString(0).orEmpty()
        }
        require(name.isNotBlank()) { "文件名无效" }
        return name
    }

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
        private val STAGING_NAME = Regex("novel-[0-9]+")
        private val sweptPreviousProcess = AtomicBoolean(false)
    }
}
