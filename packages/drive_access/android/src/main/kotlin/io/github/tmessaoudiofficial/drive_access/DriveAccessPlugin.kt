package io.github.tmessaoudiofficial.drive_access

import android.accounts.Account
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.IntentSender
import android.os.Build
import com.google.android.gms.auth.api.identity.AuthorizationRequest
import com.google.android.gms.auth.api.identity.AuthorizationResult
import com.google.android.gms.auth.api.identity.ClearTokenRequest
import com.google.android.gms.auth.api.identity.Identity
import com.google.android.gms.common.ConnectionResult
import com.google.android.gms.common.GoogleApiAvailabilityLight
import com.google.android.gms.common.api.ApiException
import com.google.android.gms.common.api.CommonStatusCodes
import com.google.android.gms.common.api.Scope
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry

/**
 * Asks Google's services on the phone for a token that opens the files this app made on Drive, and no other file.
 * No token is kept or logged here, and no reason of a failure is: it can hold the name of an account.
 */
class DriveAccessPlugin :
    FlutterPlugin,
    ActivityAware,
    MethodChannel.MethodCallHandler,
    PluginRegistry.ActivityResultListener {
    private var channel: MethodChannel? = null
    private lateinit var context: Context
    private var page: ActivityPluginBinding? = null
    private var waiting: MethodChannel.Result? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "drive_access").also { it.setMethodCallHandler(this) }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
    }

    override fun onMethodCall(
        call: MethodCall,
        result: MethodChannel.Result,
    ) {
        when (call.method) {
            "connect" -> connect(result)
            "token" -> token(call.arguments as String, result)
            "forget" -> forget(call.arguments as String, result)
            "phone" -> result.success("${Build.MANUFACTURER} ${Build.MODEL}".trim())
            else -> result.notImplemented()
        }
    }

    private fun request(): AuthorizationRequest.Builder =
        AuthorizationRequest.builder().setRequestedScopes(listOf(Scope(DRIVE_FILE)))

    private fun connect(result: MethodChannel.Result) {
        val activity = page?.activity
        if (activity == null) {
            result.error(UNAVAILABLE, null, null)
            return
        }
        // One that never got its answer does not block the next one.
        waiting?.error(UNAVAILABLE, null, null)
        waiting = result
        Identity
            .getAuthorizationClient(activity)
            // The user says which account each time: after they disconnected, they may want another one.
            .authorize(request().setPrompt(AuthorizationRequest.Prompt.SELECT_ACCOUNT).build())
            .addOnSuccessListener { answer ->
                if (waiting !== result) return@addOnSuccessListener
                if (answer.hasResolution()) show(answer, activity) else finish(answer)
            }.addOnFailureListener { if (waiting === result) fail(it) }
    }

    private fun show(
        answer: AuthorizationResult,
        activity: Activity,
    ) {
        val sender = answer.pendingIntent?.intentSender
        if (sender == null) {
            fail(null)
            return
        }
        try {
            activity.startIntentSenderForResult(sender, PAGE, null, 0, 0, 0)
        } catch (error: IntentSender.SendIntentException) {
            fail(error)
        }
    }

    override fun onActivityResult(
        requestCode: Int,
        resultCode: Int,
        data: Intent?,
    ): Boolean {
        if (requestCode != PAGE) return false
        if (resultCode != Activity.RESULT_OK || data == null) {
            waiting?.error(NEEDS_USER, null, null)
            waiting = null
            return true
        }
        try {
            finish(Identity.getAuthorizationClient(context).getAuthorizationResultFromIntent(data))
        } catch (error: ApiException) {
            fail(error)
        }
        return true
    }

    private fun finish(answer: AuthorizationResult) {
        give(answer, waiting)
        waiting = null
    }

    private fun fail(error: Exception?) {
        refuse(error, waiting)
        waiting = null
    }

    private fun token(
        account: String,
        result: MethodChannel.Result,
    ) {
        Identity
            .getAuthorizationClient(context)
            .authorize(request().setAccount(Account(account, "com.google")).build())
            .addOnSuccessListener { answer ->
                if (answer.hasResolution()) result.error(NEEDS_USER, null, null) else give(answer, result)
            }.addOnFailureListener { refuse(it, result) }
    }

    private fun give(
        answer: AuthorizationResult,
        result: MethodChannel.Result?,
    ) {
        val token = answer.accessToken
        val isAllowed = answer.grantedScopes.contains(DRIVE_FILE)
        if (token == null || !isAllowed) result?.error(NEEDS_USER, null, null) else result?.success(token)
    }

    private fun refuse(
        error: Exception?,
        result: MethodChannel.Result?,
    ) {
        val needsUser =
            when ((error as? ApiException)?.statusCode) {
                CommonStatusCodes.CANCELED,
                CommonStatusCodes.INVALID_ACCOUNT,
                CommonStatusCodes.RESOLUTION_REQUIRED,
                CommonStatusCodes.SIGN_IN_REQUIRED,
                -> true

                else -> false
            }
        val hasServices =
            GoogleApiAvailabilityLight.getInstance().isGooglePlayServicesAvailable(context) == ConnectionResult.SUCCESS
        val code =
            when {
                !hasServices -> NO_SERVICES
                needsUser -> NEEDS_USER
                else -> UNAVAILABLE
            }
        result?.error(code, null, null)
    }

    private fun forget(
        token: String,
        result: MethodChannel.Result,
    ) {
        Identity
            .getAuthorizationClient(context)
            .clearToken(ClearTokenRequest.builder().setToken(token).build())
            .addOnCompleteListener { result.success(null) }
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        page = binding.also { it.addActivityResultListener(this) }
    }

    override fun onDetachedFromActivity() {
        page?.removeActivityResultListener(this)
        page = null
        // Whoever asked is gone with the page, or asks again.
        waiting?.error(NEEDS_USER, null, null)
        waiting = null
    }

    // The page turned: the same user comes back to it with an answer.
    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) = onAttachedToActivity(binding)

    override fun onDetachedFromActivityForConfigChanges() {
        page?.removeActivityResultListener(this)
        page = null
    }

    private companion object {
        const val DRIVE_FILE = "https://www.googleapis.com/auth/drive.file"
        const val PAGE = 0x4452
        const val NEEDS_USER = "needs_user"
        const val UNAVAILABLE = "unavailable"
        const val NO_SERVICES = "no_services"
    }
}
