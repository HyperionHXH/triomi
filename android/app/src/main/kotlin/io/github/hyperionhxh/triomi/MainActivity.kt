package io.github.hyperionhxh.triomi

import android.content.ContentValues
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.BitmapFactory
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.provider.DocumentsContract
import android.provider.MediaStore
import android.provider.OpenableColumns
import android.provider.Settings
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.InputStream
import java.io.OutputStream
import java.util.concurrent.Executors
import okhttp3.HttpUrl.Companion.toHttpUrlOrNull

class MainActivity : FlutterActivity() {
    private var videoResolver: WebVideoResolver? = null
    private var downloadVideoResolver: WebVideoResolver? = null
    private var downloadQualityResolver: WebVideoResolver? = null
    private var mihonWebSession: MihonWebSession? = null
    private var mihonSessionPending = false
    private lateinit var mihonHost: MihonHost
    private var pendingFontResult: MethodChannel.Result? = null
    private var pendingDanmakuResult: MethodChannel.Result? = null
    private var pendingMihonSettingsResult: MethodChannel.Result? = null
    private var pendingNotificationResult: MethodChannel.Result? = null
    private val mihonExecutor = Executors.newCachedThreadPool()
    private val exportExecutor = Executors.newSingleThreadExecutor()
    private val pickerExecutor = Executors.newSingleThreadExecutor()
    private var videoPipEnabled = false
    private var videoBackgroundAudio = false
    private var videoPolicyOwner: String? = null
    private var previousVolumeControlStream: Int? = null
    private var nativeForeground = false
    private var consentGeneration = 0L

    fun updateConsentGeneration(): Long = consentGeneration
    fun updateConsentCurrent(generation: Long): Boolean =
        generation == consentGeneration && nativeForeground && hasWindowFocus() &&
            !isFinishing && !isDestroyed

    // UI-thread ownership includes asynchronous validation, not just the Activity.
    internal fun reserveMihonSettingsResult(result: MethodChannel.Result): Boolean {
        if (pendingMihonSettingsResult != null) return false
        pendingMihonSettingsResult = result
        return true
    }

    internal fun takeMihonSettingsResult(expected: MethodChannel.Result? = null): MethodChannel.Result? {
        val pending = pendingMihonSettingsResult ?: return null
        if (expected != null && pending !== expected) return null
        pendingMihonSettingsResult = null
        return pending
    }

    private fun invalidateNativeConsent() {
        consentGeneration++
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (!hasFocus) invalidateNativeConsent()
    }
    private val localComicPicker by lazy { LocalComicPicker(this) }
    private val localNovelPicker by lazy { LocalNovelPicker(this) }
    private lateinit var appUpdateHost: AppUpdateHost
    private lateinit var downloadQueueHost: DownloadQueueHost
    private lateinit var backupDocumentHost: BackupDocumentHost

    private fun notificationRoute(value: Intent): String? =
        value.getStringExtra("triomi_route")?.takeIf { it == "/anime" || it == "/manga/updates" }

    override fun getInitialRoute(): String? = notificationRoute(intent) ?: super.getInitialRoute()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        appUpdateHost = AppUpdateHost(this, flutterEngine.dartExecutor.binaryMessenger)
        BackupArtifactGuard.register(applicationContext, flutterEngine.dartExecutor.binaryMessenger)
        backupDocumentHost = BackupDocumentHost(this, flutterEngine.dartExecutor.binaryMessenger)
        val platformChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "triomi/platform")
        downloadQueueHost = DownloadQueueHost(this, platformChannel, { nativeForeground },
            { result -> requestNotificationPermission(result) }, { downloadVideoResolver?.cancel() })
        JsWorkerController(this, flutterEngine)
        mihonHost = MihonHost(this)
        flutterEngine.platformViewsController.registry.registerViewFactory(
            "triomi/native-video",
            NativeVideoViewFactory(flutterEngine.dartExecutor.binaryMessenger),
        )
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "triomi/cache-management")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "browserStorageRoots" -> result.success(listOf(
                        File(applicationInfo.dataDir, "app_webview").path,
                        File(cacheDir, "WebView").path,
                    ))
                    "clearBrowserHttpCache" -> {
                        // WebView owns the HTTP cache. Never recursively delete
                        // its profile or call CookieManager/WebStorage clearing.
                        try {
                            android.webkit.WebView(this).apply {
                                clearCache(true)
                                destroy()
                            }
                            result.success(true)
                        } catch (_: Exception) {
                            result.error("cache_unavailable", "网页 HTTP 缓存未完成清理", null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        platformChannel
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "resolveSystemProxy" -> {
                        val url = call.argument<String>("url")
                        if (url == null) {
                            result.error("system_proxy_failed", "系统代理请求地址无效", null)
                        } else {
                            mihonExecutor.execute {
                                try {
                                    val route = resolveSystemProxy(url)
                                    runOnUiThread { result.success(route) }
                                } catch (_: Exception) {
                                    runOnUiThread {
                                        result.error("system_proxy_failed", "无法读取系统代理配置", null)
                                    }
                                }
                            }
                        }
                    }
                    "launchExternalUrl" -> {
                        try {
                            val url = sourceWebsiteUrl(requireNotNull(call.argument<String>("url")))
                            check(updateConsentCurrent(updateConsentGeneration())) { "return to the app before opening a browser" }
                            startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url.toString())).apply {
                                addCategory(Intent.CATEGORY_BROWSABLE)
                            })
                            result.success(true)
                        } catch (_: android.content.ActivityNotFoundException) {
                            result.error("browser_unavailable", "没有可用的外部浏览器", null)
                        } catch (_: Exception) {
                            result.error("browser_unavailable", "无法打开来源网站；地址无效或应用不在前台", null)
                        }
                    }
                    "pickLocalComic" -> localComicPicker.pick(result, call.argument<Boolean>("directory") == true)
                    "cancelLocalComicPick" -> { localComicPicker.cancel(); result.success(null) }
                    "localComicDefaultRoot" -> result.success(localComicPicker.defaultRoot())
                    "localComicStat" -> localComicPicker.stat(call, result)
                    "localComicChildren" -> localComicPicker.children(call, result)
                    "localComicOpen" -> localComicPicker.open(call, result)
                    "localComicClose" -> localComicPicker.closeFd(call, result)
                    "localComicRelease" -> localComicPicker.release(call, result)
                    "pickLocalVideoDirectory" -> localComicPicker.pick(result, directory = true, video = true)
                    "localVideoChildren" -> localComicPicker.children(call, result)
                    "localVideoRelease" -> localComicPicker.release(call, result, video = true)
                    "pickLocalNovels" -> localNovelPicker.pick(result, call.argument<Boolean>("directory") == true)
                    "cancelLocalNovelPick" -> { localNovelPicker.cancel(); result.success(null) }
                    "deleteLocalNovelPickerCopies" -> localNovelPicker.deleteCopies(call.argument<List<String>>("paths") ?: emptyList(), result)
                    "pickDanmakuXml" -> pickDanmakuXml(result)
                    "availableDiskBytes" -> {
                        try {
                            val path = requireNotNull(call.argument<String>("path"))
                            result.success(android.os.StatFs(path).availableBytes)
                        } catch (_: Exception) {
                            result.error("disk_unavailable", "cannot inspect destination disk", null)
                        }
                    }
                    "scheduleLocalBackups" -> result.success(LocalBackupJobService.schedule(this, call.arguments == true))
                    "beginMangaUpdate" -> result.success(MangaUpdatesRuntime.begin(this))
                    "endMangaUpdate" -> { MangaUpdatesRuntime.end(this); result.success(null) }
                    "beginDownloadQueue" -> downloadQueueHost.begin(result)
                    "endDownloadQueue" -> { downloadQueueHost.end(); result.success(null) }
                    "updateDownloadQueue" -> result.success(downloadQueueHost.update(call))
                    "setDownloadQueueActive" -> result.success(downloadQueueHost.setActive(call.argument<Boolean>("active") == true))
                    "canNotifyMangaUpdates" -> result.success(BackgroundUpdate.hasNotificationPermission(this))
                    "cancelMangaUpdate" -> {
                        MangaUpdatesRuntime.cancel()
                        result.success(true)
                    }
                    "mangaUpdateConstraints" -> result.success(MangaUpdatesRuntime.allowed(this,
                        call.argument<Boolean>("wifiOnly") != false, call.argument<Boolean>("batteryNotLow") != false))
                    "scheduleMangaUpdates" -> result.success(MangaUpdatesRuntime.schedule(this,
                        call.argument<Boolean>("enabled") == true, call.argument<Boolean>("wifiOnly") != false,
                        call.argument<Boolean>("batteryNotLow") != false))
                    "notifyMangaUpdate" -> {
                        MangaUpdatesRuntime.notify(this, call.argument<String>("id") ?: "manga",
                            call.argument<String>("title") ?: "漫画更新", call.argument<String>("body") ?: "",
                            call.argument<String>("coverPath"))
                        result.success(true)
                    }
                    "getVideoBrightness" -> {
                        val applicationBrightness = window.attributes.screenBrightness
                        val brightness = if (applicationBrightness >= 0f) applicationBrightness
                        else Settings.System.getInt(contentResolver,
                            Settings.System.SCREEN_BRIGHTNESS, 128) / 255f
                        result.success(brightness.coerceIn(.05f, 1f).toDouble())
                    }
                    "videoPolicy" -> {
                        val owner = call.argument<String>("owner")
                        val active = call.argument<Boolean>("active") == true
                        if (!active && owner != videoPolicyOwner) {
                            result.success(true)
                            return@setMethodCallHandler
                        }
                        if (active) {
                            if (previousVolumeControlStream == null) {
                                previousVolumeControlStream = volumeControlStream
                            }
                            volumeControlStream = AudioManager.STREAM_MUSIC
                        } else {
                            previousVolumeControlStream?.let { volumeControlStream = it }
                            previousVolumeControlStream = null
                        }
                        videoPolicyOwner = if (active) owner else null
                        videoPipEnabled = call.argument<Boolean>("pip") == true
                        videoBackgroundAudio = call.argument<Boolean>("backgroundAudio") == true
                        val brightness = call.argument<Number>("brightness")?.toFloat()
                        if (brightness != null) {
                            window.attributes = window.attributes.apply {
                                screenBrightness = if (brightness < 0) -1f else brightness.coerceIn(.05f, 1f)
                            }
                        }
                        if (call.argument<Boolean>("active") == true) {
                            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        } else {
                            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        }
                        result.success(true)
                    }
                    "enterVideoPip" -> {
                        val supported = Build.VERSION.SDK_INT >= 26 &&
                            packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)
                        result.success(supported && enterPictureInPictureMode(
                            android.app.PictureInPictureParams.Builder()
                                .setAspectRatio(android.util.Rational(16, 9)).build(),
                        ))
                    }
                    "ruleOpenSession" -> {
                        val requestGeneration = updateConsentGeneration()
                        val url = call.argument<String>("url")
                        val uri = runCatching { android.net.Uri.parse(url) }.getOrNull()
                        if (uri?.scheme != "https" || uri.host.isNullOrBlank() || uri.userInfo != null) {
                            result.error("invalid_url", "rule session requires HTTPS", null)
                        } else if (call.argument<String>("sourceId").isNullOrBlank()) {
                            result.error("invalid_source", "rule source identity is required", null)
                        } else if (!updateConsentCurrent(requestGeneration)) {
                            result.error("activity_inactive", "return to the app before opening source browser", null)
                        } else if (mihonSessionPending) {
                            result.error("session_busy", "a source browser is already open", null)
                        } else {
                            mihonSessionPending = true
                            try {
                                val session = MihonWebSession(
                                    this, url!!,
                                    call.argument<String>("userAgent").orEmpty(),
                                    ruleSourceId = call.argument<String>("sourceId"),
                                ) { saved ->
                                    mihonWebSession = null
                                    if (mihonSessionPending) {
                                        mihonSessionPending = false
                                        result.success(mapOf("ok" to true, "saved" to saved))
                                    }
                                }
                                mihonWebSession = session
                                session.show()
                            } catch (error: Exception) {
                                mihonSessionPending = false
                                mihonWebSession?.close()
                                mihonWebSession = null
                                result.error("browser_failed", "rule browser unavailable", null)
                            }
                        }
                    }
                    "ruleCookieHeader", "ruleStoreCookies" -> {
                        val url = call.argument<String>("url")
                        val target = url?.toHttpUrlOrNull()
                        if (target == null || !target.isHttps || target.host.isBlank() || target.username.isNotEmpty() || target.password.isNotEmpty()) {
                            result.error("invalid_url", "rule cookies require HTTPS", null)
                        } else {
                            val cookies = eu.kanade.tachiyomi.network.AndroidCookieJar(this)
                            val sourceId = call.argument<String>("sourceId").orEmpty()
                            if (call.method == "ruleCookieHeader") {
                                result.success(cookies.ruleCookieHeader(sourceId, target))
                            } else {
                                cookies.storeRuleCookies(sourceId, target,
                                    call.argument<List<String>>("cookies").orEmpty()) {
                                    result.success(true)
                                }
                            }
                        }
                    }
                    "mihonOpenSession" -> {
                        val requestGeneration = updateConsentGeneration()
                        val args = call.arguments as? Map<*, *>
                        if (args == null) {
                            result.error("invalid_args", "source arguments are required", null)
                        } else if (mihonSessionPending) {
                            result.error("session_busy", "a source browser is already open", null)
                        } else if (!updateConsentCurrent(requestGeneration)) {
                            result.error("activity_inactive", "return to the app before opening source browser", null)
                        } else {
                            mihonSessionPending = true
                            mihonExecutor.execute {
                                try {
                                    val info = mihonHost.request(args + ("operation" to "browserInfo"))
                                    check(info["ok"] == true) {
                                        info["error"]?.toString() ?: "source browser request failed"
                                    }
                                    runOnUiThread {
                                        if (!updateConsentCurrent(requestGeneration)) {
                                            mihonSessionPending = false
                                            result.error("activity_closed", "source browser was cancelled", null)
                                        } else {
                                            try {
                                                val session = MihonWebSession(
                                                    this, info["url"] as String, info["userAgent"] as String,
                                                ) { saved ->
                                                    mihonWebSession = null
                                                    if (mihonSessionPending) {
                                                        mihonSessionPending = false
                                                        result.success(mapOf("ok" to true, "saved" to saved))
                                                    }
                                                }
                                                mihonWebSession = session
                                                session.show()
                                            } catch (error: Exception) {
                                                mihonSessionPending = false
                                                mihonWebSession?.close()
                                                mihonWebSession = null
                                                result.error("browser_failed", error.message, null)
                                            }
                                        }
                                    }
                                } catch (error: Throwable) {
                                    runOnUiThread {
                                        mihonSessionPending = false
                                        result.error("mihon_session_failed", error.message, null)
                                    }
                                }
                            }
                        }
                    }
                    "mihonInspect" -> {
                        mihonExecutor.execute {
                            val inspected = mihonHost.inspect(
                                call.argument<String>("apkPath"),
                                call.argument<String>("packageName"),
                                call.argument<Number>("versionCode")?.toLong(),
                                call.argument<String>("signerSha256"),
                                call.argument<String>("apkSha256"),
                            )
                            runOnUiThread { result.success(inspected) }
                        }
                    }
                    "mihonInspectMetadata" -> {
                        mihonExecutor.execute {
                            val metadata = mihonHost.metadata(call.argument<String>("apkPath"),
                                call.argument<String>("packageName"), call.argument<Number>("versionCode")?.toLong())
                            runOnUiThread { result.success(metadata) }
                        }
                    }
                    "mihonSetEnabled" -> {
                        val packageName = call.argument<String>("packageName")
                        val enabled = call.argument<Boolean>("enabled")
                        if (packageName == null || enabled == null) {
                            result.error("invalid_args", "packageName and enabled are required", null)
                        } else {
                            mihonExecutor.execute {
                                val status = mihonHost.setEnabled(packageName, enabled)
                                runOnUiThread { result.success(status) }
                            }
                        }
                    }
                    "mihonUninstall" -> {
                        val packageName = call.argument<String>("packageName")
                        if (packageName == null) {
                            result.error("invalid_args", "packageName is required", null)
                        } else {
                            mihonExecutor.execute {
                                val status = mihonHost.uninstall(packageName)
                                runOnUiThread { result.success(status) }
                            }
                        }
                    }
                    "mihonOpenSettings" -> {
                        val requestGeneration = updateConsentGeneration()
                        val pkg = call.argument<String>("packageName")
                        val sourceId = call.argument<String>("sourceId")
                        if (pkg == null || sourceId == null) {
                            result.error("invalid_args", "source identity required", null)
                        } else if (!updateConsentCurrent(requestGeneration)) {
                            result.error("activity_inactive", "return to the app before opening source settings", null)
                        } else if (!reserveMihonSettingsResult(result)) {
                            result.error("settings_busy", "来源设置已打开", null)
                        } else {
                            try {
                                mihonExecutor.execute {
                                    try {
                                        mihonHost.settingsSource(pkg, sourceId)
                                        runOnUiThread {
                                            if (pendingMihonSettingsResult !== result) return@runOnUiThread
                                            if (!updateConsentCurrent(requestGeneration)) {
                                                takeMihonSettingsResult(result)?.error("activity_inactive", "source settings consent expired", null)
                                                return@runOnUiThread
                                            }
                                            try {
                                                startActivityForResult(Intent(this, MihonSettingsActivity::class.java)
                                                    .putExtra("packageName", pkg).putExtra("sourceId", sourceId), REQUEST_MIHON_SETTINGS)
                                            } catch (_: Exception) {
                                                takeMihonSettingsResult(result)?.error("settings_unavailable", "无法启动插件来源设置", null)
                                            }
                                        }
                                    } catch (error: Throwable) {
                                        runOnUiThread {
                                            takeMihonSettingsResult(result)?.error("settings_unavailable", error.message, null)
                                        }
                                    }
                                }
                            } catch (_: java.util.concurrent.RejectedExecutionException) {
                                takeMihonSettingsResult(result)?.error("activity_inactive", "source settings validation was cancelled", null)
                            }
                        }
                    }
                    "mihonRequest" -> {
                        val args = call.arguments as? Map<*, *>
                        if (args == null) {
                            result.error("invalid_args", "request arguments are required", null)
                        } else if (mihonExecutor.isShutdown) {
                            result.error("activity_inactive", "source request host is closed", null)
                        } else {
                            try {
                                val request = mihonHost.prepareRequest(args)
                                mihonExecutor.execute {
                                    try {
                                        val payload = request()
                                        runOnUiThread { result.success(payload) }
                                    } catch (error: Throwable) {
                                        runOnUiThread {
                                            result.error("mihon_request_failed", error.message ?: error.javaClass.simpleName, null)
                                        }
                                    }
                                }
                            } catch (error: Throwable) {
                                result.error("mihon_request_failed", error.message ?: error.javaClass.simpleName, null)
                            }
                        }
                    }
                    "mihonCancelRequest" -> {
                        val requestId = call.argument<String>("requestId")
                        if (requestId.isNullOrBlank()) result.error("invalid_args", "requestId is required", null)
                        else result.success(mihonHost.cancelRequest(requestId))
                    }
                    "resolveVideo" -> {
                        videoResolver?.cancel()
                        videoResolver = WebVideoResolver(this)
                        videoResolver?.resolve(call, result)
                    }
                    "resolveDownloadVideo" -> {
                        if (!nativeForeground && !downloadQueueHost.active) {
                            result.error("activity_inactive", "下载解析需要前台或活动的下载服务", null)
                        } else {
                            downloadVideoResolver?.cancel()
                            downloadVideoResolver = WebVideoResolver(this)
                            downloadVideoResolver?.resolve(call, result)
                        }
                    }
                    "cancelDownloadVideoResolve" -> {
                        downloadVideoResolver?.cancel(call.argument<String>("requestId"))
                        result.success(null)
                    }
                    "resolveDownloadQualityVideo" -> {
                        if (!nativeForeground) {
                            result.error("activity_inactive", "读取下载画质需要前台", null)
                        } else {
                            downloadQualityResolver?.cancel()
                            downloadQualityResolver = WebVideoResolver(this)
                            downloadQualityResolver?.resolve(call, result)
                        }
                    }
                    "cancelDownloadQualityVideo" -> {
                        downloadQualityResolver?.cancel(call.argument<String>("requestId"))
                        result.success(null)
                    }
                    "cancelVideoResolve" -> {
                        videoResolver?.cancel(call.argument<String>("requestId"))
                        result.success(null)
                    }
                    "pickFontFile" -> {
                        pendingFontResult = result
                        launchFontPicker()
                    }
                    "keepScreenOn" -> {
                        // 屏幕常亮：阅读器进页面时开、退出时关。
                        if (call.arguments == true) {
                            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        } else {
                            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        }
                        result.success(true)
                    }
                    "saveImageToGallery" -> {
                        saveImageToGallery(call, result)
                    }
                    "pickDirectory" -> {
                        pendingFontResult = result
                        launchDirectoryPicker()
                    }
                    "writeToTree" -> {
                        writeToTree(call, result)
                    }
                    "pickImage" -> {
                        pendingFontResult = result
                        launchImagePicker()
                    }
                    "scheduleBackgroundCheck" -> {
                        // 后台更新提醒（T7-7）：开启时注册周期任务，关闭时取消。
                        if (call.arguments == true) {
                            result.success(BackgroundUpdate.schedule(this))
                        } else {
                            BackgroundUpdate.cancel(this)
                            result.success(true)
                        }
                    }
                    "backgroundCheckScheduled" -> {
                        result.success(BackgroundUpdate.isScheduled(this))
                    }
                    "requestNotificationPermission" -> {
                        requestNotificationPermission(result)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        notificationRoute(intent)?.let { flutterEngine?.navigationChannel?.pushRouteInformation(it) }
    }

    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        if (videoPipEnabled && Build.VERSION.SDK_INT >= 26 &&
            packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)) {
            enterPictureInPictureMode(android.app.PictureInPictureParams.Builder()
                .setAspectRatio(android.util.Rational(16, 9)).build())
        }
    }

    override fun onPictureInPictureModeChanged(inPip: Boolean, configuration: android.content.res.Configuration) {
        super.onPictureInPictureModeChanged(inPip, configuration)
        NativeVideoLifecycle.active?.onPipChanged(inPip)
    }

    override fun onPause() {
        super.onPause()
        nativeForeground = false
        invalidateNativeConsent()
        val pip = Build.VERSION.SDK_INT >= 26 && isInPictureInPictureMode
        NativeVideoLifecycle.active?.onBackground(videoBackgroundAudio || pip, visiblePip = pip)
        mihonWebSession?.close()
        videoResolver?.cancel()
        downloadQualityResolver?.cancel()
        // Download-only resolver work remains authorized under the active FGS.
        // Interactive source browsers above still close on pause.
        if (!::downloadQueueHost.isInitialized || !downloadQueueHost.active) downloadVideoResolver?.cancel()
    }

    override fun onStop() {
        super.onStop()
        // Visible PiP is paused but started. Once stopped (including PiP
        // dismissal), only explicit background audio may keep playing.
        NativeVideoLifecycle.active?.onBackground(videoBackgroundAudio)
    }

    override fun onResume() {
        super.onResume()
        nativeForeground = true
        if (::downloadQueueHost.isInitialized) downloadQueueHost.onResume()
        NativeVideoLifecycle.active?.onForeground()
    }

    override fun onDestroy() {
        if (::downloadQueueHost.isInitialized) downloadQueueHost.close()
        val notificationReply = pendingNotificationResult
        pendingNotificationResult = null
        notificationReply?.success(false)
        pendingDanmakuResult?.success(null)
        pendingDanmakuResult = null
        localComicPicker.close()
        localNovelPicker.close()
        if (::appUpdateHost.isInitialized) appUpdateHost.close()
        if (::backupDocumentHost.isInitialized) backupDocumentHost.close()
        mihonWebSession?.close()
        takeMihonSettingsResult()?.success(false)
        videoResolver?.cancel()
        downloadVideoResolver?.cancel()
        downloadQualityResolver?.cancel()
        mihonExecutor.shutdownNow()
        exportExecutor.shutdownNow()
        pickerExecutor.shutdownNow()
        MangaUpdatesRuntime.end(this)
        super.onDestroy()
    }

    /** SAF 目录选择（导出目录）。 */
    private fun launchDirectoryPicker() {
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE)
        try {
            startActivityForResult(intent, REQUEST_PICK_DIRECTORY)
        } catch (error: Exception) {
            val pending = pendingFontResult
            pendingFontResult = null
            pending?.error("picker_failed", error.message, null)
        }
    }

    /** Copies exports on a storage worker, not the UI thread. */
    private fun writeToTree(call: MethodCall, result: MethodChannel.Result) {
        val treeUri = call.argument<String>("treeUri")
        val fileName = call.argument<String>("fileName") ?: "export.zip"
        val bytes = call.argument<ByteArray>("bytes")
        val sourcePath = call.argument<String>("sourcePath")
        val mime = call.argument<String>("mime") ?: "application/zip"
        if (treeUri == null || (bytes == null) == (sourcePath == null)) {
            result.error("invalid_args", "treeUri and exactly one export input are required", null)
            return
        }
        exportExecutor.execute {
            try {
                val uri = SafDocumentWriter.write(applicationContext, treeUri, fileName, mime, bytes, sourcePath)
                runOnUiThread { result.success(uri) }
            } catch (error: Exception) {
                runOnUiThread { result.error("write_failed", error.message, null) }
            }
        }
    }

    /** 保存图片到相册（MediaStore，Pictures/Triomi；Android 10+ 免存储权限）。 */
    private fun saveImageToGallery(call: MethodCall, result: MethodChannel.Result) {
        val bytes = call.argument<ByteArray>("bytes")
        val fileName = call.argument<String>("fileName") ?: "image.png"
        if (bytes == null) {
            result.error("invalid_args", "bytes is required", null)
            return
        }
        try {
            val collection = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                MediaStore.Images.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
            } else {
                MediaStore.Images.Media.EXTERNAL_CONTENT_URI
            }
            val values = ContentValues().apply {
                put(MediaStore.Images.Media.DISPLAY_NAME, fileName)
                put(MediaStore.Images.Media.MIME_TYPE, "image/png")
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    put(MediaStore.Images.Media.RELATIVE_PATH, "Pictures/Triomi")
                    put(MediaStore.Images.Media.IS_PENDING, 1)
                }
            }
            val uri = contentResolver.insert(collection, values)
            if (uri == null) {
                result.error("insert_failed", "MediaStore insert returned null", null)
                return
            }
            contentResolver.openOutputStream(uri)?.use { output ->
                output.write(bytes)
                output.flush()
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                values.clear()
                values.put(MediaStore.Images.Media.IS_PENDING, 0)
                contentResolver.update(uri, values, null, null)
            }
            result.success(uri.toString())
        } catch (error: Exception) {
            result.error("save_failed", error.message, null)
        }
    }

    private fun pickDanmakuXml(result: MethodChannel.Result) {
        if (pendingDanmakuResult != null) {
            result.error("picker_busy", "弹幕文件选择已打开", null)
            return
        }
        pendingDanmakuResult = result
        try {
            startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                addCategory(Intent.CATEGORY_OPENABLE)
                type = "*/*"
                putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("text/xml", "application/xml", "application/octet-stream"))
            }, REQUEST_PICK_DANMAKU)
        } catch (_: Exception) {
            pendingDanmakuResult = null
            result.error("picker_failed", "无法打开文件选择器", null)
        }
    }

    /** SAF 选择一张图片（评论配图）：把字节直接回给 Dart（站点要求先上传再引用）。 */
    private fun launchImagePicker() {
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "image/*"
            putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("image/*"))
        }
        try {
            startActivityForResult(intent, REQUEST_PICK_IMAGE)
        } catch (error: Exception) {
            val pending = pendingFontResult
            pendingFontResult = null
            pending?.error("picker_failed", error.message, null)
        }
    }

    /** SAF 选择字体文件（ttf/otf）。 */
    private fun launchFontPicker() {
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "*/*"
            putExtra(
                Intent.EXTRA_MIME_TYPES,
                arrayOf(
                    "font/ttf",
                    "font/otf",
                    "application/x-font-ttf",
                    "application/x-font-otf",
                    "application/octet-stream",
                ),
            )
        }
        try {
            startActivityForResult(intent, REQUEST_PICK_FONT)
        } catch (error: Exception) {
            val pending = pendingFontResult
            pendingFontResult = null
            pending?.error("picker_failed", error.message, null)
        }
    }

    /**
     * 申请通知权限（Android 13+）。低版本或已授权直接回 true；
     * 首次申请由系统弹窗，结果在 onRequestPermissionsResult 里回给 Dart。
     */
    private fun requestNotificationPermission(result: MethodChannel.Result) {
        if (pendingNotificationResult != null || !nativeForeground || isFinishing || isDestroyed) {
            result.success(false)
            return
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            result.success(true)
            return
        }
        if (BackgroundUpdate.hasNotificationPermission(this)) {
            result.success(true)
            return
        }
        pendingNotificationResult = result
        try {
            requestPermissions(
                arrayOf(android.Manifest.permission.POST_NOTIFICATIONS),
                REQUEST_NOTIFICATION,
            )
        } catch (_: RuntimeException) {
            pendingNotificationResult = null
            result.success(false)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != REQUEST_NOTIFICATION) return
        val pending = pendingNotificationResult
        pendingNotificationResult = null
        val granted = grantResults.isNotEmpty() &&
            grantResults[0] == PackageManager.PERMISSION_GRANTED
        pending?.success(granted)
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (::backupDocumentHost.isInitialized && backupDocumentHost.onActivityResult(requestCode, resultCode, data)) return
        if (localComicPicker.onActivityResult(requestCode, resultCode, data)) return
        if (localNovelPicker.onActivityResult(requestCode, resultCode, data)) return
        if (::appUpdateHost.isInitialized && appUpdateHost.onActivityResult(requestCode, resultCode, data)) return
        if (requestCode == REQUEST_PICK_DANMAKU) {
            val pending = pendingDanmakuResult ?: return
            val uri = data?.data
            if (resultCode != RESULT_OK || uri == null) {
                pendingDanmakuResult = null
                pending.success(null)
                return
            }
            exportExecutor.execute {
                val bytes = runCatching {
                    contentResolver.openInputStream(uri)?.use { input ->
                        val output = java.io.ByteArrayOutputStream()
                        val buffer = ByteArray(8192)
                        while (true) {
                            val count = input.read(buffer)
                            if (count < 0) break
                            require(output.size() + count <= 2 * 1024 * 1024)
                            output.write(buffer, 0, count)
                        }
                        output.toByteArray()
                    }
                }.getOrNull()
                runOnUiThread {
                    if (pendingDanmakuResult !== pending) return@runOnUiThread
                    pendingDanmakuResult = null
                    if (bytes == null || bytes.isEmpty()) {
                        pending.error("read_failed", "请选择可读取且不超过 2 MiB 的 XML 弹幕", null)
                    } else {
                        pending.success(bytes)
                    }
                }
            }
            return
        }
        if (requestCode == REQUEST_MIHON_SETTINGS) {
            val pending = takeMihonSettingsResult()
            if (resultCode == RESULT_OK) {
                pending?.success(true)
            } else {
                pending?.error("settings_unavailable", data?.getStringExtra("error") ?: "插件来源设置未能打开", null)
            }
            return
        }
        if (requestCode == REQUEST_PICK_DIRECTORY) {
            val pending = pendingFontResult
            pendingFontResult = null
            if (pending == null) return
            val uri: Uri? = data?.data
            if (resultCode != RESULT_OK || uri == null) {
                pending.success(null)
                return
            }
            // 持久授权：跨进程重启后仍可写入。
            try {
                contentResolver.takePersistableUriPermission(
                    uri,
                    Intent.FLAG_GRANT_READ_URI_PERMISSION or
                        Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
                )
            } catch (_: Exception) {
            }
            pending.success(uri.toString())
            return
        }
        if (requestCode == REQUEST_PICK_IMAGE) {
            val pending = pendingFontResult
            pendingFontResult = null
            if (pending == null) return
            val uri: Uri? = data?.data
            if (resultCode != RESULT_OK || uri == null) {
                // 用户取消：返回 null，调用方静默处理。
                pending.success(null)
                return
            }
            pickerExecutor.execute {
                try {
                    val output = java.io.ByteArrayOutputStream()
                    val resolver = applicationContext.contentResolver
                    val input = resolver.openInputStream(uri) ?: error("无法读取图片")
                    input.use { copyPickedFile(it, output, 8L * 1024 * 1024) }
                    val bytes = output.toByteArray()
                    val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                    BitmapFactory.decodeByteArray(bytes, 0, bytes.size, bounds)
                    require(bounds.outWidth > 0 && bounds.outHeight > 0 &&
                        bounds.outWidth.toLong() * bounds.outHeight <= 24_000_000L) { "图片无效或像素数超限" }
                    val name = queryDisplayName(uri) ?: "comment.jpg"
                    runOnUiThread {
                        if (!isDestroyed) pending.success(mapOf(
                            "bytes" to bytes,
                            "name" to name,
                            "mime" to (bounds.outMimeType ?: "image/jpeg"),
                        ))
                    }
                } catch (error: Exception) {
                    runOnUiThread { if (!isDestroyed) pending.error("read_failed", error.message, null) }
                }
            }
            return
        }
        if (requestCode != REQUEST_PICK_FONT) return
        val pending = pendingFontResult
        pendingFontResult = null
        if (pending == null) return
        val uri: Uri? = data?.data
        if (resultCode != RESULT_OK || uri == null) {
            pending.success(null)
            return
        }
        pickerExecutor.execute {
            var staging: File? = null
            try {
                val name = queryDisplayName(uri) ?: "imported-font.ttf"
                val safeName = name.replace(Regex("[^A-Za-z0-9._\\-\\u4e00-\\u9fff]"), "_")
                require(safeName.endsWith(".ttf", true) || safeName.endsWith(".otf", true)) { "只支持 TTF / OTF 字体文件" }
                val root = File(cacheDir, "picked-fonts").apply { mkdirs() }
                val folder = java.nio.file.Files.createTempDirectory(root.toPath(), "font-").toFile()
                staging = folder
                val target = File(folder, safeName)
                val input = applicationContext.contentResolver.openInputStream(uri) ?: error("无法读取字体")
                input.use { from -> target.outputStream().use { to -> copyPickedFile(from, to, 64L * 1024 * 1024) } }
                runOnUiThread {
                    if (isDestroyed) folder.deleteRecursively() else pending.success(target.absolutePath)
                }
            } catch (error: Exception) {
                staging?.deleteRecursively()
                runOnUiThread { if (!isDestroyed) pending.error("copy_failed", error.message, null) }
            }
        }
    }

    private fun copyPickedFile(input: InputStream, output: OutputStream, limit: Long) {
        val buffer = ByteArray(32 * 1024)
        var length = 0L
        while (true) {
            if (Thread.currentThread().isInterrupted) throw java.io.InterruptedIOException()
            val count = input.read(buffer)
            if (count == -1) break
            length += count
            require(length <= limit) { "文件超过 ${limit / (1024 * 1024)} MiB" }
            output.write(buffer, 0, count)
        }
        require(length > 0) { "文件内容为空" }
    }

    private fun queryDisplayName(uri: Uri): String? {
        contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { cursor ->
            if (cursor.moveToFirst()) {
                val index = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                if (index >= 0) return cursor.getString(index)
            }
        }
        return null
    }

    companion object {
        private const val REQUEST_PICK_FONT = 4101
        private const val REQUEST_PICK_DIRECTORY = 4102
        private const val REQUEST_PICK_IMAGE = 4103
        private const val REQUEST_NOTIFICATION = 4104
        private const val REQUEST_MIHON_SETTINGS = 4106
        private const val REQUEST_PICK_DANMAKU = 4107
    }
}
