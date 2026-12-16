package com.alex.pumplex

import android.app.Activity
import android.content.Intent
import android.os.Build
import android.view.View
import android.view.WindowInsets
import android.view.WindowInsetsController
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * "pumplex/files": save / open text files through Android's own file
 * screens (Storage Access Framework). No permissions, no plugins.
 */
class MainActivity : FlutterActivity() {
    /**
     * The phone's bars (D675): the status bar (clock, network, battery)
     * shows; the navigation bar stays hidden and a swipe from the edge shows
     * it for a moment (the swipe still reaches the app, as before). Flutter's
     * SystemUiMode cannot hide only one bar this way, so Dart sets no mode and
     * this runs after Flutter's own resume and on every focus.
     */
    private fun statusBarOnly() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            window.setDecorFitsSystemWindows(false)
            window.insetsController?.apply {
                show(WindowInsets.Type.statusBars())
                hide(WindowInsets.Type.navigationBars())
                systemBarsBehavior = WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
            }
        } else {
            @Suppress("DEPRECATION")
            window.decorView.systemUiVisibility = View.SYSTEM_UI_FLAG_LAYOUT_STABLE or
                View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN or
                View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION or
                View.SYSTEM_UI_FLAG_HIDE_NAVIGATION or
                View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
        }
    }

    override fun onPostResume() {
        super.onPostResume()
        statusBarOnly()
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) statusBarOnly()
    }
    private var pending: MethodChannel.Result? = null
    private var pendingContent: String = ""

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "pumplex/files")
            .setMethodCallHandler { call, result ->
                // A link or the version never waits for a file screen.
                when (call.method) {
                    "openLink" -> {
                        result.success(openLink(call.argument<String>("url") ?: ""))
                        return@setMethodCallHandler
                    }
                    "appVersion" -> {
                        result.success(packageManager.getPackageInfo(packageName, 0).versionName ?: "")
                        return@setMethodCallHandler
                    }
                }
                if (pending != null) {
                    result.error("busy", "Another file screen is already open", null)
                    return@setMethodCallHandler
                }
                when (call.method) {
                    "saveText" -> {
                        pending = result
                        pendingContent = call.argument<String>("content") ?: ""
                        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = call.argument<String>("mime") ?: "text/plain"
                            putExtra(Intent.EXTRA_TITLE, call.argument<String>("name") ?: "export.txt")
                        }
                        startActivityForResult(intent, SAVE_REQUEST)
                    }
                    "openText" -> {
                        pending = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "*/*"
                        }
                        startActivityForResult(intent, OPEN_REQUEST)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /** ACTION_VIEW for https, ACTION_SENDTO for mailto. False if no app can open it. */
    private fun openLink(url: String): Boolean {
        val uri = android.net.Uri.parse(url)
        if (uri.scheme != "mailto" && uri.scheme != "https") return false
        val action = if (uri.scheme == "mailto") Intent.ACTION_SENDTO else Intent.ACTION_VIEW
        return try {
            startActivity(Intent(action, uri))
            true
        } catch (e: android.content.ActivityNotFoundException) {
            false
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != SAVE_REQUEST && requestCode != OPEN_REQUEST) return
        val result = pending ?: return
        val content = pendingContent
        pending = null
        pendingContent = ""

        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(if (requestCode == SAVE_REQUEST) false else null)
            return
        }
        try {
            if (requestCode == SAVE_REQUEST) {
                val out = contentResolver.openOutputStream(uri, "w")
                    ?: throw java.io.IOException("Could not open the file for writing")
                out.use { it.write(content.toByteArray(Charsets.UTF_8)) }
                result.success(true)
            } else {
                val input = contentResolver.openInputStream(uri)
                    ?: throw java.io.IOException("Could not open the file")
                result.success(input.use { it.readBytes().toString(Charsets.UTF_8) })
            }
        } catch (e: Exception) {
            result.error("io", e.message, null)
        }
    }

    companion object {
        private const val SAVE_REQUEST = 4201
        private const val OPEN_REQUEST = 4202
    }
}
