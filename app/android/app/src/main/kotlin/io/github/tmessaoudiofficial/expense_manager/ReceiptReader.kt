package io.github.tmessaoudiofficial.expense_manager

import android.content.Context
import com.googlecode.tesseract.android.TessBaseAPI
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import java.io.File
import java.io.IOException

/**
 * Reads the text of a receipt, on the phone and with no network (docs/spec/06-architecture.md §6.2). The picture comes in
 * memory and is written down nowhere.
 */
internal class ReceiptReader private constructor(private val context: Context) : MethodChannel.MethodCallHandler {
    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "read") return result.notImplemented()
        val grey = call.argument<ByteArray>("grey")!!
        val width = call.argument<Int>("width")!!
        val height = call.argument<Int>("height")!!
        // The library reads as many as it is told, whatever it was given.
        require(width > 0 && height > 0 && grey.size == width * height)
        val reader = TessBaseAPI()
        try {
            val folder = languages()
            if (!reader.init(folder.path, LANGUAGES)) {
                // A copy that was cut short would fail each time: the next receipt has a new one.
                folder.deleteRecursively()
                return result.error("language", null, null)
            }
            // One column of lines: it looks for no picture and no second column.
            reader.pageSegMode = TessBaseAPI.PageSegMode.PSM_SINGLE_BLOCK
            reader.setImage(grey, width, height, 1, width)
            result.success(reader.utF8Text)
        } catch (failure: IOException) {
            result.error("language", failure.message, null)
        } finally {
            reader.recycle()
        }
    }

    /**
     * The library opens its language data by the name of a file. The phone empties this folder when the app is updated, so
     * the copy is never older than the app.
     */
    private fun languages(): File {
        val folder = File(context.codeCacheDir, "reader")
        val copy = File(folder, "tessdata/$LANGUAGES.traineddata")
        if (copy.exists()) return folder
        copy.parentFile!!.mkdirs()
        // Under its name only once it is whole.
        val half = File(copy.path + ".part")
        context.assets.open("tessdata/$LANGUAGES.traineddata").use { from -> half.outputStream().use { from.copyTo(it) } }
        if (!half.renameTo(copy)) throw IOException("rename")
        return folder
    }

    companion object {
        private const val LANGUAGES = "fra"

        /** One receipt at a time, and never on the thread that draws. */
        fun listen(messenger: BinaryMessenger, context: Context) {
            val queue = messenger.makeBackgroundTaskQueue()
            MethodChannel(messenger, "expense_manager/receipt_reader", StandardMethodCodec.INSTANCE, queue)
                .setMethodCallHandler(ReceiptReader(context))
        }
    }
}
