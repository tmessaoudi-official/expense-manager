package io.github.tmessaoudiofficial.expense_manager

import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** The question for a finger or a face (`TRU-001`) needs an activity that can hold fragments. */
class MainActivity : FlutterFragmentActivity() {
    private val shared by lazy { SharedFile(applicationContext) }

    override fun onCreate(savedInstanceState: Bundle?) {
        // No amount in the task switcher, whatever the settings (docs/spec/06-architecture.md §6.4).
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            setRecentsScreenshotEnabled(false)
        } else {
            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
        super.onCreate(savedInstanceState)
        // Not once more when Android makes the screen again, or when the user comes back from the list of open apps.
        val isAgain = savedInstanceState != null || intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        if (!isAgain) shared.offer(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        shared.offer(intent)
    }

    /** Screenshots are blocked while the user hides the amounts (`TRU-004`). Before Android 13 they always are. */
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        ReceiptReader.listen(flutterEngine.dartExecutor.binaryMessenger, applicationContext)
        shared.listen(flutterEngine.dartExecutor.binaryMessenger)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "expense_manager/screen").setMethodCallHandler { call, result ->
            when (call.method) {
                "areScreenshotsAlwaysBlocked" -> result.success(Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU)
                "blockScreenshots" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        if (call.arguments == true) {
                            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        } else {
                            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        }
                    }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }
}
