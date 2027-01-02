package io.github.tmessaoudiofficial.expense_manager

import android.content.ContentResolver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import java.io.ByteArrayOutputStream
import java.io.IOException
import java.util.concurrent.atomic.AtomicReference

/**
 * A picture or a PDF that the user shares with this app (docs/spec/06-architecture.md §6.3). Any app of the phone can send
 * anything here: what comes is read in memory up to a limit, written down nowhere, and the name it was given is not used.
 */
internal class SharedFile(private val context: Context) : MethodChannel.MethodCallHandler {
    /** Only the last one: nobody shares two at a time. */
    private val waiting = AtomicReference<Uri?>()
    private var channel: MethodChannel? = null

    fun offer(intent: Intent) {
        waiting.set(fileOf(intent) ?: return)
        channel?.invokeMethod("came", null)
    }

    /** Never on the thread that draws: the other app can take its time to give it. */
    fun listen(messenger: BinaryMessenger) {
        val queue = messenger.makeBackgroundTaskQueue()
        channel = MethodChannel(messenger, "expense_manager/shared", StandardMethodCodec.INSTANCE, queue)
            .also { it.setMethodCallHandler(this) }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "take") return result.notImplemented()
        val file = waiting.getAndSet(null) ?: return result.success(null)
        try {
            val bytes = read(file, call.arguments<Int>()!!)
            if (bytes == null) result.error("tooLarge", null, null) else result.success(bytes)
        } catch (_: IOException) {
            result.error("notRead", null, null)
        } catch (_: RuntimeException) {
            // The other app is gone or refuses, and the failures of its own code come here too.
            result.error("notRead", null, null)
        } catch (_: OutOfMemoryError) {
            result.error("tooLarge", null, null)
        }
    }

    /** Null when it is longer than [largest]. The other app may say any length: what comes is counted. */
    private fun read(file: Uri, largest: Int): ByteArray? {
        val from = context.contentResolver.openInputStream(file) ?: throw IOException("nothing")
        return from.use {
            val read = ByteArrayOutputStream()
            val piece = ByteArray(64 * 1024)
            while (true) {
                val length = it.read(piece)
                if (length < 0) break
                if (read.size() + length > largest) return null
                read.write(piece, 0, length)
            }
            read.toByteArray()
        }
    }

    private fun fileOf(intent: Intent): Uri? {
        if (intent.action != Intent.ACTION_SEND) return null
        val type = intent.type ?: return null
        if (type != "application/pdf" && !type.startsWith("image/")) return null
        val file = try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
            } else {
                @Suppress("DEPRECATION")
                intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)
            }
        } catch (_: RuntimeException) {
            null // Something else under that name.
        }
        return file?.takeIf(::isOfAnotherApp)
    }

    /** A path, or a file of this app that another one names, would be read with the rights of this one. */
    private fun isOfAnotherApp(file: Uri): Boolean {
        if (file.scheme != ContentResolver.SCHEME_CONTENT) return false
        // The system reads "10@name" as "name", for a user of the phone.
        val owner = file.authority?.substringAfterLast('@') ?: return false
        return context.packageManager.resolveContentProvider(owner, 0)?.packageName != context.packageName
    }
}
