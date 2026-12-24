package io.github.hyperionhxh.triomi

import android.app.Activity
import android.app.Dialog
import android.graphics.Color
import android.os.Build
import android.view.WindowInsets
import android.view.WindowInsetsController
import android.view.ViewGroup
import android.webkit.WebResourceRequest
import android.webkit.WebResourceError
import android.webkit.WebResourceResponse
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import android.widget.ProgressBar
import eu.kanade.tachiyomi.network.AndroidCookieJar
import okhttp3.HttpUrl.Companion.toHttpUrlOrNull

private const val challengeDocument = """
    (() => !!document.querySelector('script[src^="/cdn-cgi/challenge-platform/"], #challenge-running, #challenge-stage'))()
"""

/** Validate a homepage before handing it to a browser; never export login URLs. */
internal fun sourceWebsiteUrl(value: String): okhttp3.HttpUrl {
    require(value.none { it <= ' ' || it == '\\' }) { "website URL contains invalid characters" }
    val url = requireNotNull(value.toHttpUrlOrNull()) { "source website must use HTTP(S)" }
    require(url.username.isEmpty() && url.password.isEmpty()) { "website URL must not contain credentials" }
    val sensitive = Regex("(^|[_\\-.])(access.?token|refresh.?token|id.?token|token|auth|authorization|password|passwd|secret|credential|cookie|session|sessionid|jwt|signature|sig|api.?key|key)($|[_\\-.])", RegexOption.IGNORE_CASE)
    require(url.queryParameterNames.none { sensitive.containsMatchIn(it) }) { "website URL contains authentication parameters" }
    val fragment = url.fragment.orEmpty()
    val fragmentParameters = listOf(fragment, fragment.substringAfter('?', ""))
    require(fragmentParameters.none { parameters ->
        ("https://source.invalid/?" + parameters).toHttpUrlOrNull()
            ?.queryParameterNames?.any { sensitive.containsMatchIn(it) } == true
    }) { "website URL contains authentication parameters" }
    return url
}

/** Visible source login/verification. Completion means session saved, not challenge solved. */
class MihonWebSession(
    private val activity: Activity,
    url: String,
    userAgent: String,
    private val ruleSourceId: String? = null,
    private val onComplete: (Boolean) -> Unit,
) {
    private val origin = sourceWebsiteUrl(url)
    private val cookies = AndroidCookieJar(activity)
    private val dialog = Dialog(activity, android.R.style.Theme_Material_Light_NoActionBar)
    private val webView = WebView(activity)
    private val hosts = mutableSetOf(origin.host)
    private var saved = false
    private var finished = false
    private var initialLoadAllowed = true

    init {
        val layout = LinearLayout(activity).apply { orientation = LinearLayout.VERTICAL }
        layout.setOnApplyWindowInsetsListener { view, insets ->
            if (Build.VERSION.SDK_INT >= 30) {
                val safe = insets.getInsets(WindowInsets.Type.systemBars() or WindowInsets.Type.ime())
                view.setPadding(safe.left, safe.top, safe.right, safe.bottom)
            } else {
                @Suppress("DEPRECATION")
                view.setPadding(insets.systemWindowInsetLeft, insets.systemWindowInsetTop,
                    insets.systemWindowInsetRight, insets.systemWindowInsetBottom)
            }
            insets
        }
        val address = TextView(activity).apply {
            text = origin.host
            setTextColor(Color.DKGRAY)
            setPadding(16, 12, 16, 12)
        }
        val tools = LinearLayout(activity)
        val status = TextView(activity).apply { setPadding(16, 8, 16, 8) }
        val progress = ProgressBar(activity, null, android.R.attr.progressBarStyleHorizontal)
        fun button(label: String, action: () -> Unit): Button = Button(activity).apply {
            text = label
            setOnClickListener { action() }
            tools.addView(this, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f))
        }
        var loadingUrl: String? = null
        var failedUrl: String? = null
        var navigationGeneration = 0
        lateinit var save: Button
        fun showStatus(message: String) {
            loadingUrl = null
            navigationGeneration++
            save.isEnabled = false
            status.text = message
            status.visibility = android.view.View.VISIBLE
            progress.visibility = android.view.View.GONE
        }
        val loadingTimeout = Runnable {
            initialLoadAllowed = false
            showStatus("加载超时，请刷新或返回")
            webView.stopLoading()
        }
        val verificationTimeout = Runnable { showStatus("验证未完成，请刷新或返回") }
        button("返回") { if (webView.canGoBack()) webView.goBack() else dialog.dismiss() }
        button("刷新") {
            initialLoadAllowed = false
            if (ruleSourceId != null) {
                loadingUrl = null
                failedUrl = null
                navigationGeneration++
                save.isEnabled = false
                webView.removeCallbacks(loadingTimeout)
                webView.removeCallbacks(verificationTimeout)
                webView.postDelayed(loadingTimeout, 30_000)
            }
            if (webView.url == null) webView.loadUrl(origin.toString()) else webView.reload()
        }
        save = button("保存会话") {
            if (ruleSourceId == null) cookies.useBrowserSession(hosts)
            else cookies.useRuleBrowserSession(ruleSourceId, setOf(origin.host))
            saved = true
            dialog.dismiss()
        }
        if (ruleSourceId != null) {
            save.isEnabled = false
            webView.postDelayed(loadingTimeout, 30_000)
        }
        layout.addView(address)
        layout.addView(tools)
        layout.addView(progress, LinearLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT, (3 * activity.resources.displayMetrics.density).toInt(),
        ))
        layout.addView(status)
        layout.addView(webView, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))
        dialog.setContentView(layout)
        dialog.setOnDismissListener {
            if (!finished) {
                finished = true
                webView.removeCallbacks(loadingTimeout)
                webView.removeCallbacks(verificationTimeout)
                webView.stopLoading()
                webView.destroy()
                onComplete(saved)
            }
        }
        webView.settings.apply {
            javaScriptEnabled = true
            domStorageEnabled = true
            userAgentString = userAgent
            allowFileAccess = false
            allowContentAccess = false
        }
        webView.webViewClient = object : WebViewClient() {
            override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest): Boolean =
                request.url.toString().toHttpUrlOrNull()?.let {
                    it.username.isNotEmpty() || it.password.isNotEmpty() ||
                        (ruleSourceId != null && !it.isHttps)
                } ?: true

            override fun onPageStarted(view: WebView, url: String, favicon: android.graphics.Bitmap?) {
                if (ruleSourceId != null && url == failedUrl) return
                failedUrl = null
                status.visibility = android.view.View.GONE
                progress.visibility = android.view.View.VISIBLE
                if (ruleSourceId != null) {
                    loadingUrl = url
                    navigationGeneration++
                    save.isEnabled = false
                    webView.removeCallbacks(loadingTimeout)
                    webView.removeCallbacks(verificationTimeout)
                    webView.postDelayed(loadingTimeout, 30_000)
                }
                url.toHttpUrlOrNull()?.let {
                    hosts.add(it.host)
                    address.text = it.host
                }
            }

            override fun onPageFinished(view: WebView, url: String) {
                if (ruleSourceId != null) {
                    if (url == failedUrl) {
                        failedUrl = null
                        return
                    }
                    if (url != loadingUrl || url != view.url) return
                    val target = url.toHttpUrlOrNull()
                    if (target == null || target.scheme != origin.scheme || target.host != origin.host || target.port != origin.port) {
                        webView.removeCallbacks(loadingTimeout)
                        showStatus("返回来源网站后才能保存")
                        return
                    }
                    val generation = navigationGeneration
                    view.evaluateJavascript(challengeDocument) { challenge ->
                        if (finished || generation != navigationGeneration || url != loadingUrl || url != view.url) {
                            return@evaluateJavascript
                        }
                        webView.removeCallbacks(loadingTimeout)
                        when (challenge) {
                            "true" -> {
                                showStatus("等待网站验证")
                                webView.postDelayed(verificationTimeout, 30_000)
                            }
                            "false" -> {
                                loadingUrl = null
                                save.isEnabled = true
                                progress.visibility = android.view.View.GONE
                            }
                            else -> showStatus("无法读取站点响应，请刷新或返回")
                        }
                    }
                    return
                }
                progress.visibility = android.view.View.GONE
            }

            override fun onReceivedHttpError(view: WebView, request: WebResourceRequest, response: WebResourceResponse) {
                if (ruleSourceId == null || !request.isForMainFrame) return
                failedUrl = request.url.toString()
                webView.removeCallbacks(loadingTimeout)
                val challenge = response.responseHeaders?.entries?.any { (name, value) ->
                    name.equals("cf-mitigated", ignoreCase = true) && value.trim().equals("challenge", ignoreCase = true)
                } == true
                showStatus(if (challenge) "等待网站验证" else "网站加载失败（HTTP ${response.statusCode}）")
                if (challenge) webView.postDelayed(verificationTimeout, 30_000)
            }

            override fun onReceivedError(view: WebView, request: WebResourceRequest, error: WebResourceError) {
                if (!request.isForMainFrame || request.url.toString() == failedUrl) return
                failedUrl = request.url.toString()
                webView.removeCallbacks(loadingTimeout)
                showStatus("网站加载失败（${error.errorCode}）")
                if (ruleSourceId == null) save.isEnabled = true
            }
        }
    }

    fun show() {
        dialog.show()
        dialog.window?.setLayout(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT)
        dialog.window?.let { window ->
            if (Build.VERSION.SDK_INT >= 30) {
                val appearance = WindowInsetsController.APPEARANCE_LIGHT_STATUS_BARS or
                    WindowInsetsController.APPEARANCE_LIGHT_NAVIGATION_BARS
                window.insetsController?.setSystemBarsAppearance(appearance, appearance)
            } else {
                @Suppress("DEPRECATION")
                window.decorView.systemUiVisibility = android.view.View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR or
                    if (Build.VERSION.SDK_INT >= 26) android.view.View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR else 0
            }
        }
        cookies.prepareBrowser(origin) {
            if (!finished && initialLoadAllowed) webView.loadUrl(origin.toString())
        }
    }

    fun close() = dialog.dismiss()
}
