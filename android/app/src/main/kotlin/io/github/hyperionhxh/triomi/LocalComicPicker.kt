package io.github.hyperionhxh.triomi

import android.app.Activity
import android.content.Intent
import android.database.Cursor
import android.net.Uri
import android.os.Environment
import android.os.ParcelFileDescriptor
import android.provider.DocumentsContract
import android.provider.OpenableColumns
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.util.concurrent.Executors
import java.util.concurrent.RejectedExecutionException
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Read-only SAF access for local comics. Never copies or mutates the originals.
 *
 * A pick persists a transient read grant so the document/tree URI keeps working
 * across process restarts. File bytes are exposed as long-lived
 * [ParcelFileDescriptor] handles (never a full copy); directory browsing emits
 * tree-based child document URIs, so no document path is ever guessed from a
 * filesystem path.
 */
class LocalComicPicker(private val activity: Activity) {
    private val executor = Executors.newSingleThreadExecutor()
    private val cancelled = AtomicBoolean(false)
    private var pending: MethodChannel.Result? = null
    private var active = false
    @Volatile private var closed = false
    private var directorySelection = false
    private var videoSelection = false

    /** URIs whose persisted read grant we acquired; nothing else is ever released. */
    private val comicGrants = LinkedHashSet<String>()
    private val comicUses = LinkedHashSet<String>()
    private val videoUses = LinkedHashSet<String>()

    /** Open descriptors keyed by their raw fd; held until [localComicClose]. */
    private val fdLock = Any()
    private val openFds = HashMap<Int, ParcelFileDescriptor>()

    private val prefs by lazy {
        activity.applicationContext.getSharedPreferences(PREF_GRANTS, android.content.Context.MODE_PRIVATE)
    }

    init {
        prefs.getStringSet(KEY_GRANTS, null)?.let { comicGrants.addAll(it) }
        comicUses.addAll(prefs.getStringSet("comic_uses", null) ?: comicGrants)
        prefs.getStringSet("video_uses", null)?.let(videoUses::addAll)
    }

    // ------------------------------------------------------------------ pick

    fun pick(result: MethodChannel.Result, directory: Boolean = false, video: Boolean = false) {
        if (closed) { result.error("activity_inactive", "本地漫画读取已关闭", null); return }
        if (active || pending != null) { result.error("busy", "已有本地漫画选择进行中", null); return }
        pending = result
        cancelled.set(false)
        directorySelection = directory
        videoSelection = video
        active = true
        try {
            val intent = if (directory) {
                Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
                }
            } else {
                Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    // Open everything: CBZ/ZIP are frequently reported as
                    // application/octet-stream or vendor types, so the MIME
                    // filter would hide them. Dart validates by extension.
                    type = "*/*"
                    putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
                }
            }
            activity.startActivityForResult(intent, REQUEST)
        } catch (_: Exception) {
            pending = null
            active = false
            result.error("picker_failed", "无法打开本地文件选择器", null)
        }
    }

    fun cancel() { cancelled.set(true) }

    fun onActivityResult(request: Int, result: Int, data: Intent?): Boolean {
        if (request != REQUEST) return false
        val callback = pending ?: return true
        pending = null
        active = false
        if (closed) return true
        if (result != Activity.RESULT_OK || data == null || cancelled.get()) {
            callback.success(null)
            return true
        }
        if ((data.clipData?.itemCount ?: 1) > 5000) {
            callback.error("file_limit", "一次最多选择 5000 个文件", null)
            return true
        }
        val uris = collectSelectedUris(data)
        if (uris.isEmpty()) { callback.success(null); return true }
        val asDirectory = directorySelection
        val asVideo = videoSelection
        try {
            executor.execute {
                try {
                    val paths = ArrayList<String>(uris.size)
                    val acquired = mutableListOf<Uri>()
                    val existing = activity.contentResolver.persistedUriPermissions
                        .filter { it.isReadPermission }.map { it.uri }.toSet()
                    try {
                        for (uri in uris) {
                            requireContent(uri)
                            if (asDirectory != isPureTreeUri(uri)) throw IOException("请选择漫画文件或目录")
                            if (uri !in existing) {
                                activity.contentResolver.takePersistableUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                acquired.add(uri)
                                comicGrants.add(uri.toString())
                            }
                            paths.add(uri.toString())
                        }
                        val payload = if (asVideo) {
                            val uri = paths.single()
                            val name = queryStat(Uri.parse(uri))["name"]
                            mapOf("uri" to uri, "name" to name)
                        } else mapOf("paths" to paths)
                        (if (asVideo) videoUses else comicUses).addAll(paths)
                        persistGrants()
                        activity.runOnUiThread {
                            if (!closed) callback.success(payload)
                        }
                    } catch (error: Exception) {
                        acquired.forEach { releaseGrant(it) }
                        throw IOException("无法保留读取权限，请选择设备上的文件或目录", error)
                    }
                } catch (error: Exception) {
                    activity.runOnUiThread {
                        if (!closed) callback.error("pick_failed", error.message ?: "无法读取所选文件", null)
                    }
                }
            }
        } catch (_: RejectedExecutionException) {
            callback.success(null)
        }
        return true
    }

    private fun collectSelectedUris(data: Intent): List<Uri> {
        val out = LinkedHashSet<Uri>()
        val clip = data.clipData
        if (clip != null) {
            for (i in 0 until clip.itemCount) clip.getItemAt(i)?.uri?.let { out.add(it) }
        } else {
            data.data?.let { out.add(it) }
        }
        return out.toList()
    }

    // ------------------------------------------------------------- stat/browse

    fun stat(call: MethodCall, result: MethodChannel.Result) {
        val uri = callUri(call)
        if (uri == null) { result.error("invalid_args", "uri is required", null); return }
        executeResult(result) { queryStat(uri) }
    }

    fun children(call: MethodCall, result: MethodChannel.Result) {
        val uri = callUri(call)
        if (uri == null) { result.error("invalid_args", "uri is required", null); return }
        executeResult(result) { listChildren(uri) }
    }

    // ------------------------------------------------------------- descriptor

    fun open(call: MethodCall, result: MethodChannel.Result) {
        val uri = callUri(call)
        if (uri == null) { result.error("invalid_args", "uri is required", null); return }
        executeResult(result) { openDescriptor(uri) }
    }

    fun closeFd(call: MethodCall, result: MethodChannel.Result) {
        val fd = call.argument<Number>("fd")?.toInt()
        if (fd == null) { result.error("invalid_args", "fd is required", null); return }
        executeResult(result) { closeDescriptor(fd); null }
    }

    // ---------------------------------------------------------------- release

    fun release(call: MethodCall, result: MethodChannel.Result, video: Boolean = false) {
        val uri = callUri(call)
        if (uri == null) { result.error("invalid_args", "uri is required", null); return }
        executeResult(result) {
            val key = uri.toString()
            (if (video) videoUses else comicUses).remove(key)
            if (key !in comicUses && key !in videoUses) releaseGrant(uri)
            persistGrants()
            null
        }
    }

    /** App-scoped media folder Dart creates on demand: Android/media/<pkg>/Triomi/local. */
    fun defaultRoot(): String? {
        val dirs = activity.externalMediaDirs ?: return null
        for (dir in dirs) {
            if (dir == null) continue
            val state = runCatching { Environment.getExternalStorageState(dir) }.getOrNull()
            if (state == Environment.MEDIA_MOUNTED) return File(dir, "Triomi/local").absolutePath
        }
        return null
    }

    // ------------------------------------------------------------------ impl

    private fun executeResult(result: MethodChannel.Result, work: () -> Any?) {
        if (closed) { result.error("activity_inactive", "本地漫画读取已关闭", null); return }
        try {
            executor.execute {
                val outcome = runCatching(work)
                activity.runOnUiThread {
                    if (closed) return@runOnUiThread
                    outcome.fold(
                        { result.success(it) },
                        { result.error("local_comic_io", it.message ?: "本地漫画读取失败", null) },
                    )
                }
            }
        } catch (_: RejectedExecutionException) {
            if (!closed) result.error("activity_inactive", "本地漫画读取已关闭", null)
        }
    }

    private fun callUri(call: MethodCall): Uri? =
        call.argument<String>("uri")?.let { runCatching { Uri.parse(it) }.getOrNull() }

    private fun requireContent(uri: Uri) {
        if (uri.scheme != "content") throw IOException("仅支持系统内容URI")
    }

    private fun queryStat(uri: Uri): Map<String, Any?> {
        requireContent(uri)
        val isTree = isPureTreeUri(uri)
        val docUri = if (isTree) {
            runCatching {
                DocumentsContract.buildDocumentUriUsingTree(uri, DocumentsContract.getTreeDocumentId(uri))
            }.getOrDefault(uri)
        } else uri
        val resolver = activity.contentResolver

        var name: String? = null
        var size: Long? = null
        var modified: Long? = null
        var mime: String? = null

        runCatching {
            resolver.query(docUri, DOC_PROJECTION, null, null, null)?.use { cursor ->
                if (cursor.moveToFirst()) {
                    name = cursor.optString(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
                    size = cursor.optLong(DocumentsContract.Document.COLUMN_SIZE)
                    modified = cursor.optLong(DocumentsContract.Document.COLUMN_LAST_MODIFIED)
                    mime = cursor.optString(DocumentsContract.Document.COLUMN_MIME_TYPE)
                }
            }
        }

        // Non-DocumentsProvider authorities (MediaStore, Photos, …) only honour
        // the generic OpenableColumns subset for name/size.
        if (name.isNullOrBlank() || size == null) {
            runCatching {
                resolver.query(docUri, OPENABLE_PROJECTION, null, null, null)?.use { cursor ->
                    if (cursor.moveToFirst()) {
                        if (name.isNullOrBlank()) name = cursor.optString(OpenableColumns.DISPLAY_NAME)
                        if (size == null) size = cursor.optLong(OpenableColumns.SIZE)
                    }
                }
            }
        }

        val display = name?.takeIf { it.isNotBlank() }
            ?: uri.lastPathSegment?.substringAfterLast('/')
            ?: uri.toString()
        return mapOf(
            "uri" to uri.toString(),
            "name" to display,
            "directory" to (isTree || mime == DocumentsContract.Document.MIME_TYPE_DIR),
            "size" to (size ?: 0L),
            "modified" to (modified ?: 0L),
        )
    }

    private fun listChildren(uri: Uri): List<Map<String, Any?>> {
        requireContent(uri)
        val (tree, parentId) = treeContext(uri) ?: throw IOException("该URI不是可浏览的目录")
        val resolver = activity.contentResolver
        val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(tree, parentId)
        // Some providers reject the optional size/modified columns.
        val cursor = try {
            resolver.query(childrenUri, CHILD_PROJECTION, null, null, null)
        } catch (_: Exception) {
            resolver.query(childrenUri, CHILD_PROJECTION_MIN, null, null, null)
        } ?: throw IOException("无法读取所选目录")

        val out = ArrayList<Map<String, Any?>>()
        cursor.use { c ->
            var scanned = 0
            while (c.moveToNext()) {
                if (++scanned > MAX_CHILDREN) throw IOException("目录条目过多")
                val id = c.optString(DocumentsContract.Document.COLUMN_DOCUMENT_ID) ?: continue
                val childUri = DocumentsContract.buildDocumentUriUsingTree(tree, id)
                val name = c.optString(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
                    ?: id.substringAfterLast('/')
                val mime = c.optString(DocumentsContract.Document.COLUMN_MIME_TYPE)
                out.add(
                    mapOf(
                        "uri" to childUri.toString(),
                        "name" to name,
                        "directory" to (mime == DocumentsContract.Document.MIME_TYPE_DIR),
                        "size" to (c.optLong(DocumentsContract.Document.COLUMN_SIZE) ?: 0L),
                        "modified" to (c.optLong(DocumentsContract.Document.COLUMN_LAST_MODIFIED) ?: 0L),
                    ),
                )
            }
        }
        return out
    }

    /**
     * True only for a real tree root URI (`…/tree/{treeId}`), not for the
     * tree-based document URIs we emit (`…/tree/{treeId}/document/{docId}`),
     * which [DocumentsContract.isTreeUri] also reports as trees.
     */
    private fun isPureTreeUri(uri: Uri): Boolean {
        val segments = uri.pathSegments
        return uri.scheme == "content" && segments.size == 2 && segments[0] == "tree"
    }

    /** Resolves a tree root URI or a tree-based document URI back to (tree, documentId). */
    private fun treeContext(uri: Uri): Pair<Uri, String>? {
        if (uri.scheme != "content") return null
        if (isPureTreeUri(uri)) {
            return uri to DocumentsContract.getTreeDocumentId(uri)
        }
        val segments = uri.pathSegments
        val authority = uri.authority ?: return null
        val documentId = runCatching { DocumentsContract.getDocumentId(uri) }.getOrNull() ?: return null
        // Tree-based document URIs are …/tree/{treeId}/document/{docId}; a plain
        // document URI has no tree, so its children cannot be enumerated.
        if (segments.size < 4 || segments[0] != "tree" || segments[2] != "document") return null
        return DocumentsContract.buildTreeDocumentUri(authority, segments[1]) to documentId
    }

    private fun openDescriptor(uri: Uri): Map<String, Any?> {
        requireContent(uri)
        val pfd = activity.contentResolver.openFileDescriptor(uri, "r")
            ?: throw IOException("无法打开所选文件")
        val size = pfd.statSize
        if (size <= 0) {
            pfd.close()
            throw IOException("请选择支持随机读取的本地文件")
        }
        val fd = synchronized(fdLock) {
            if (closed) {
                runCatching { pfd.close() }
                throw IOException("本地漫画读取已关闭")
            }
            openFds[pfd.fd] = pfd
            pfd.fd
        }
        // A Downloads URI and a document-tree URI can refer to one file.
        // Compare open handles only; do not guess a path from either URI.
        val stat = runCatching { android.system.Os.fstat(pfd.fileDescriptor) }.getOrNull()
        return mapOf("fd" to fd, "size" to size, "dev" to (stat?.st_dev ?: 0L), "ino" to (stat?.st_ino ?: 0L))
    }

    private fun closeDescriptor(fd: Int) {
        val pfd = synchronized(fdLock) { openFds.remove(fd) }
        pfd?.let { runCatching { it.close() } }
    }

    private fun closeAllDescriptors() {
        val open = synchronized(fdLock) {
            val values = ArrayList(openFds.values)
            openFds.clear()
            values
        }
        open.forEach { runCatching { it.close() } }
    }


    private fun releaseGrant(uri: Uri) {
        val key = uri.toString()
        // Only ever release a grant this picker acquired for comics.
        if (!comicGrants.remove(key)) return
        if (activity.contentResolver.persistedUriPermissions.any { it.uri == uri && it.isWritePermission }) {
            persistGrants()
            return
        }
        runCatching {
            activity.contentResolver.releasePersistableUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        persistGrants()
    }

    private fun persistGrants() {
        prefs.edit()
            .putStringSet(KEY_GRANTS, HashSet(comicGrants))
            .putStringSet("comic_uses", HashSet(comicUses))
            .putStringSet("video_uses", HashSet(videoUses))
            .apply()
    }

    fun close() {
        closed = true
        cancelled.set(true)
        pending = null
        active = false
        closeAllDescriptors()
        executor.shutdownNow()
    }

    private fun Cursor.optString(column: String): String? {
        val index = getColumnIndex(column)
        return if (index >= 0 && !isNull(index)) getString(index) else null
    }

    private fun Cursor.optLong(column: String): Long? {
        val index = getColumnIndex(column)
        return if (index >= 0 && !isNull(index)) getLong(index) else null
    }

    companion object {
        private const val REQUEST = 8642
        private const val MAX_CHILDREN = 20000
        private const val PREF_GRANTS = "local_comic_grants"
        private const val KEY_GRANTS = "persisted"

        private val DOC_PROJECTION = arrayOf(
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_SIZE,
            DocumentsContract.Document.COLUMN_LAST_MODIFIED,
            DocumentsContract.Document.COLUMN_MIME_TYPE,
        )
        private val OPENABLE_PROJECTION = arrayOf(
            OpenableColumns.DISPLAY_NAME,
            OpenableColumns.SIZE,
        )
        private val CHILD_PROJECTION = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_MIME_TYPE,
            DocumentsContract.Document.COLUMN_SIZE,
            DocumentsContract.Document.COLUMN_LAST_MODIFIED,
        )
        private val CHILD_PROJECTION_MIN = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_MIME_TYPE,
        )
    }
}
