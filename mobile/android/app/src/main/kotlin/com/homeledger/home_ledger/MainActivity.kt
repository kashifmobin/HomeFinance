package com.homeledger.home_ledger

import android.content.Context
import android.content.Intent
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// FlutterFragmentActivity (not FlutterActivity) so local_auth can show the BiometricPrompt (AUTH-02).
//
// Launch actions (FAST-07): the home-screen widget and the Quick Settings tile start this
// activity with EXTRA_ACTION ("quick-add"). Flutter reads it over the "home_ledger/launch"
// channel (LaunchSources in lib/core/launch), which only accepts known actions.
class MainActivity : FlutterFragmentActivity() {
    private var channel: MethodChannel? = null
    private var pending: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        pending = actionFrom(intent)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).also {
            it.setMethodCallHandler { call, result ->
                if (call.method == "takeInitialAction") {
                    result.success(pending)
                    pending = null
                } else {
                    result.notImplemented()
                }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val action = actionFrom(intent) ?: return
        val ch = channel
        if (ch == null) pending = action else ch.invokeMethod("action", action)
    }

    companion object {
        private const val CHANNEL = "home_ledger/launch"
        const val EXTRA_ACTION = "com.homeledger.LAUNCH_ACTION"

        fun actionFrom(intent: Intent?): String? = intent?.getStringExtra(EXTRA_ACTION)

        /** Opens the app (behind the app lock, if on) and asks it to run [action]. */
        fun intentFor(context: Context, action: String): Intent =
            Intent(context, MainActivity::class.java).apply {
                putExtra(EXTRA_ACTION, action)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            }
    }
}
