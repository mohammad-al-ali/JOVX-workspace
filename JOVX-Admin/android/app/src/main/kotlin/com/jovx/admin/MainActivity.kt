
package com.jovx.admin

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.ImageDecoder
import android.graphics.Matrix
import android.media.MediaMetadataRetriever
import androidx.exifinterface.media.ExifInterface
import android.os.Build
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import kotlin.math.max
import kotlin.math.roundToInt

// FlutterFragmentActivity: the system biometric prompt (local_auth) needs a FragmentActivity.
class MainActivity : FlutterFragmentActivity() {
    private val mediaChannel = "jovx/admin_media_picker"
    private val imageRequestCode = 4811
    private val videoRequestCode = 4812
    private var pendingImageResult: MethodChannel.Result? = null
    private var pendingVideoResult: MethodChannel.Result? = null
    private var pendingTargetSide = 1920
    private var pendingJpegQuality = 88

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        AppUpdateVerifier.register(flutterEngine.dartExecutor.binaryMessenger, this)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "jovx/admin_whatsapp")
            .setMethodCallHandler { call, result ->
                if (call.method != "open") { result.notImplemented(); return@setMethodCallHandler }
                val phone = call.argument<String>("phone") ?: ""
                val message = call.argument<String>("message") ?: ""
                if (!Regex("^[1-9][0-9]{7,14}$").matches(phone) || message.isBlank()) {
                    result.error("INVALID_DRAFT", "Invalid WhatsApp draft", null)
                    return@setMethodCallHandler
                }
                val uri = Uri.parse("https://wa.me/$phone").buildUpon().appendQueryParameter("text", message).build()
                try {
                    startActivity(Intent(Intent.ACTION_VIEW, uri))
                    result.success(true)
                } catch (error: Exception) {
                    result.error("WHATSAPP_OPEN_FAILED", error.message, null)
                }
            }


        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            mediaChannel
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "pickImage" -> openImagePicker(result, targetSide = 1920, jpegQuality = 88)
                "pickPartnerImage" -> openImagePicker(result, targetSide = 2400, jpegQuality = 92)
                "pickProductImage" -> openImagePicker(result, targetSide = 2200, jpegQuality = 92)
                "pickVideo" -> openVideoPicker(result)
                "cropPartnerImage" -> cropPartnerImage(call.arguments, result)
                "cropProductImage" -> cropProductImage(call.arguments, result)
                "cropAdImage" -> cropAdImage(call.arguments, result)
                else -> result.notImplemented()
            }
        }
    }


    private fun normalizeExif(bitmap: Bitmap, orientation: Int): Bitmap {
        val matrix = Matrix()
        when (orientation) {
            ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> matrix.setScale(-1f, 1f)
            ExifInterface.ORIENTATION_ROTATE_180 -> matrix.setRotate(180f)
            ExifInterface.ORIENTATION_FLIP_VERTICAL -> matrix.setScale(1f, -1f)
            ExifInterface.ORIENTATION_TRANSPOSE -> {
                matrix.setRotate(90f)
                matrix.postScale(-1f, 1f)
            }
            ExifInterface.ORIENTATION_ROTATE_90 -> matrix.setRotate(90f)
            ExifInterface.ORIENTATION_TRANSVERSE -> {
                matrix.setRotate(-90f)
                matrix.postScale(-1f, 1f)
            }
            ExifInterface.ORIENTATION_ROTATE_270 -> matrix.setRotate(270f)
            else -> return bitmap
        }
        val normalized = Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, matrix, true)
        if (normalized !== bitmap && !bitmap.isRecycled) bitmap.recycle()
        return normalized
    }

    private fun jpegWithinLimit(bitmap: Bitmap, outFile: File, startQuality: Int, maxBytes: Long = 2L * 1024L * 1024L): Boolean {
        val qualities = listOf(startQuality, 86, 82, 78, 74, 70, 66).distinct().filter { it in 45..100 }
        for (quality in qualities) {
            outFile.outputStream().use { output ->
                if (!bitmap.compress(Bitmap.CompressFormat.JPEG, quality, output)) return false
            }
            if (outFile.length() in 1..maxBytes) return true
        }
        return false
    }

    private fun cropProductImage(arguments: Any?, result: MethodChannel.Result) {
        val args = arguments as? Map<*, *>
        val sourcePath = args?.get("sourcePath") as? String
        val left = (args?.get("left") as? Number)?.toDouble()
        val top = (args?.get("top") as? Number)?.toDouble()
        val width = (args?.get("width") as? Number)?.toDouble()
        val height = (args?.get("height") as? Number)?.toDouble()

        if (sourcePath.isNullOrBlank()) {
            result.error("CROP_FILE_NOT_FOUND", "Source image path is missing.", null)
            return
        }
        if (left == null || top == null || width == null || height == null ||
            !left.isFinite() || !top.isFinite() || !width.isFinite() || !height.isFinite() ||
            width <= 0.0 || height <= 0.0) {
            result.error("CROP_INVALID", "Crop rectangle is invalid.", null)
            return
        }

        val sourceFile = File(sourcePath)
        if (!sourceFile.exists() || !sourceFile.isFile) {
            result.error("CROP_FILE_NOT_FOUND", "Source image no longer exists.", null)
            return
        }

        var bitmap: Bitmap? = null
        var cropped: Bitmap? = null
        var outputBitmap: Bitmap? = null
        try {
            val decoded = BitmapFactory.decodeFile(sourcePath)
                ?: error("Unable to decode source image.")
            bitmap = decoded

            val cropLeft = left.roundToInt().coerceIn(0, decoded.width - 1)
            val cropTop = top.roundToInt().coerceIn(0, decoded.height - 1)
            val cropWidth = width.roundToInt().coerceAtLeast(1).coerceAtMost(decoded.width - cropLeft)
            val cropHeight = height.roundToInt().coerceAtLeast(1).coerceAtMost(decoded.height - cropTop)
            if (cropWidth <= 0 || cropHeight <= 0) {
                result.error("CROP_INVALID", "Crop rectangle falls outside the image.", null)
                return
            }

            val croppedBitmap = Bitmap.createBitmap(decoded, cropLeft, cropTop, cropWidth, cropHeight)
            cropped = croppedBitmap
            val finalBitmap = Bitmap.createScaledBitmap(croppedBitmap, 1200, 1200, true)
            outputBitmap = finalBitmap

            val outFile = File(cacheDir, "jovx-grocery-product-${System.currentTimeMillis()}.jpg")
            if (!jpegWithinLimit(finalBitmap, outFile, 90)) {
                outFile.delete()
                result.error("CROP_ENCODE_FAILED", "Cropped image could not be compressed below the upload limit.", null)
                return
            }
            result.success(outFile.absolutePath)
        } catch (error: Exception) {
            result.error("CROP_FAILED", error.message, null)
        } finally {
            outputBitmap?.let { value -> if (value !== cropped && !value.isRecycled) value.recycle() }
            cropped?.let { value -> if (value !== bitmap && !value.isRecycled) value.recycle() }
            bitmap?.let { value -> if (!value.isRecycled) value.recycle() }
        }
    }

    private fun cropAdImage(arguments: Any?, result: MethodChannel.Result) {
        val args = arguments as? Map<*, *>
        val sourcePath = args?.get("sourcePath") as? String
        val left = (args?.get("left") as? Number)?.toDouble()
        val top = (args?.get("top") as? Number)?.toDouble()
        val width = (args?.get("width") as? Number)?.toDouble()
        val height = (args?.get("height") as? Number)?.toDouble()
        val outWidth = (args?.get("outputWidth") as? Number)?.toInt()
        val outHeight = (args?.get("outputHeight") as? Number)?.toInt()

        if (sourcePath.isNullOrBlank()) {
            result.error("CROP_FILE_NOT_FOUND", "Source image path is missing.", null)
            return
        }
        if (left == null || top == null || width == null || height == null ||
            !left.isFinite() || !top.isFinite() || !width.isFinite() || !height.isFinite() ||
            width <= 0.0 || height <= 0.0 ||
            outWidth == null || outHeight == null || outWidth !in 1..2400 || outHeight !in 1..2400) {
            result.error("CROP_INVALID", "Crop rectangle is invalid.", null)
            return
        }

        val sourceFile = File(sourcePath)
        if (!sourceFile.exists() || !sourceFile.isFile) {
            result.error("CROP_FILE_NOT_FOUND", "Source image no longer exists.", null)
            return
        }

        var bitmap: Bitmap? = null
        var cropped: Bitmap? = null
        var outputBitmap: Bitmap? = null
        try {
            val decoded = BitmapFactory.decodeFile(sourcePath)
                ?: error("Unable to decode source image.")
            bitmap = decoded

            val cropLeft = left.roundToInt().coerceIn(0, decoded.width - 1)
            val cropTop = top.roundToInt().coerceIn(0, decoded.height - 1)
            val cropWidth = width.roundToInt().coerceAtLeast(1).coerceAtMost(decoded.width - cropLeft)
            val cropHeight = height.roundToInt().coerceAtLeast(1).coerceAtMost(decoded.height - cropTop)

            val croppedBitmap = Bitmap.createBitmap(decoded, cropLeft, cropTop, cropWidth, cropHeight)
            cropped = croppedBitmap
            val finalBitmap = Bitmap.createScaledBitmap(croppedBitmap, outWidth, outHeight, true)
            outputBitmap = finalBitmap

            val outFile = File(cacheDir, "jovx-ad-crop-${System.currentTimeMillis()}.jpg")
            if (!jpegWithinLimit(finalBitmap, outFile, 90)) {
                outFile.delete()
                result.error("CROP_ENCODE_FAILED", "Cropped image could not be compressed below the upload limit.", null)
                return
            }
            result.success(outFile.absolutePath)
        } catch (error: Exception) {
            result.error("CROP_FAILED", error.message, null)
        } finally {
            outputBitmap?.let { value -> if (value !== cropped && !value.isRecycled) value.recycle() }
            cropped?.let { value -> if (value !== bitmap && !value.isRecycled) value.recycle() }
            bitmap?.let { value -> if (!value.isRecycled) value.recycle() }
        }
    }

    private fun cropPartnerImage(arguments: Any?, result: MethodChannel.Result) {
        val args = arguments as? Map<*, *>
        val sourcePath = args?.get("sourcePath") as? String
        val left = (args?.get("left") as? Number)?.toDouble()
        val top = (args?.get("top") as? Number)?.toDouble()
        val width = (args?.get("width") as? Number)?.toDouble()
        val height = (args?.get("height") as? Number)?.toDouble()

        if (sourcePath.isNullOrBlank()) {
            result.error("CROP_FILE_NOT_FOUND", "Source image path is missing.", null)
            return
        }
        if (left == null || top == null || width == null || height == null ||
            !left.isFinite() || !top.isFinite() || !width.isFinite() || !height.isFinite() ||
            width <= 0.0 || height <= 0.0) {
            result.error("CROP_INVALID", "Crop rectangle is invalid.", null)
            return
        }

        val sourceFile = File(sourcePath)
        if (!sourceFile.exists() || !sourceFile.isFile) {
            result.error("CROP_FILE_NOT_FOUND", "Source image no longer exists.", null)
            return
        }

        var bitmap: Bitmap? = null
        var cropped: Bitmap? = null
        var outputBitmap: Bitmap? = null
        try {
            val decoded = BitmapFactory.decodeFile(sourcePath)
                ?: error("Unable to decode source image.")
            bitmap = decoded

            val cropLeft = left.roundToInt().coerceIn(0, decoded.width - 1)
            val cropTop = top.roundToInt().coerceIn(0, decoded.height - 1)
            val cropWidth = width.roundToInt()
                .coerceAtLeast(1)
                .coerceAtMost(decoded.width - cropLeft)
            val cropHeight = height.roundToInt()
                .coerceAtLeast(1)
                .coerceAtMost(decoded.height - cropTop)

            if (cropWidth <= 0 || cropHeight <= 0) {
                result.error("CROP_INVALID", "Crop rectangle falls outside the image.", null)
                return
            }

            val croppedBitmap = Bitmap.createBitmap(decoded, cropLeft, cropTop, cropWidth, cropHeight)
            cropped = croppedBitmap
            val finalBitmap = Bitmap.createScaledBitmap(croppedBitmap, 1280, 720, true)
            outputBitmap = finalBitmap

            val outFile = File(cacheDir, "jovx-partner-crop-${System.currentTimeMillis()}.jpg")
            outFile.outputStream().use { output ->
                check(finalBitmap.compress(Bitmap.CompressFormat.JPEG, 86, output)) {
                    "Unable to encode cropped image."
                }
            }

            if (outFile.length() <= 0L || outFile.length() > 2L * 1024L * 1024L) {
                outFile.delete()
                result.error("CROP_ENCODE_FAILED", "Cropped image size is invalid.", null)
                return
            }
            result.success(outFile.absolutePath)
        } catch (error: Exception) {
            result.error("CROP_FAILED", error.message, null)
        } finally {
            outputBitmap?.let { value ->
                if (value !== cropped && !value.isRecycled) value.recycle()
            }
            cropped?.let { value ->
                if (value !== bitmap && !value.isRecycled) value.recycle()
            }
            bitmap?.let { value ->
                if (!value.isRecycled) value.recycle()
            }
        }
    }

    private fun openImagePicker(result: MethodChannel.Result, targetSide: Int, jpegQuality: Int) {
        if (pendingImageResult != null) {
            result.error(
                "PICKER_BUSY",
                "Image picker is already open.",
                null
            )
            return
        }

        pendingImageResult = result
        pendingTargetSide = targetSide
        pendingJpegQuality = jpegQuality

        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "image/*"
        }

        try {
            startActivityForResult(intent, imageRequestCode)
        } catch (error: Exception) {
            pendingImageResult = null
            result.error(
                "PICKER_OPEN_FAILED",
                error.message,
                null
            )
        }
    }

    private fun openVideoPicker(result: MethodChannel.Result) {
        if (pendingVideoResult != null || pendingImageResult != null) {
            result.error("PICKER_BUSY", "Media picker is already open.", null)
            return
        }
        pendingVideoResult = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "video/mp4"
        }
        try { startActivityForResult(intent, videoRequestCode) }
        catch (error: Exception) {
            pendingVideoResult = null
            result.error("PICKER_OPEN_FAILED", error.message, null)
        }
    }

    private fun copyVideoToCache(uri: Uri): Map<String, Any> {
        val maxBytes = 20_000_000L
        contentResolver.openAssetFileDescriptor(uri, "r")?.use { afd ->
            if (afd.length > maxBytes) error("Selected video is larger than 20 MB.")
        }
        val mime = contentResolver.getType(uri)?.lowercase() ?: ""
        if (mime.isNotBlank() && mime != "video/mp4") error("Only MP4 video is supported.")
        val retriever = MediaMetadataRetriever()
        try {
            retriever.setDataSource(this, uri)
            val durationMs = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull()
                ?: error("Unable to read video duration.")
            val durationSeconds = ((durationMs + 999L) / 1000L).toInt()
            require(durationSeconds in 5..120) { "Video duration must be between 5 and 120 seconds." }
            val outFile = File(cacheDir, "jovx-ad-video-${System.currentTimeMillis()}.mp4")
            var total = 0L
            contentResolver.openInputStream(uri).use { input ->
                requireNotNull(input) { "Unable to open selected video." }
                outFile.outputStream().use { output ->
                    val buffer = ByteArray(64 * 1024)
                    while (true) {
                        val read = input.read(buffer)
                        if (read <= 0) break
                        total += read
                        if (total > maxBytes) {
                            outFile.delete()
                            error("Selected video is larger than 20 MB.")
                        }
                        output.write(buffer, 0, read)
                    }
                }
            }
            require(total > 16L) { "Selected video is empty." }
            return mapOf("path" to outFile.absolutePath, "duration_seconds" to durationSeconds)
        } finally { retriever.release() }
    }

    @Deprecated("Deprecated in Android API, retained for FlutterActivity compatibility.")
    override fun onActivityResult(
        requestCode: Int,
        resultCode: Int,
        data: Intent?
    ) {
        super.onActivityResult(requestCode, resultCode, data)

        if (requestCode == videoRequestCode) {
            val result = pendingVideoResult
            pendingVideoResult = null
            if (result == null) return
            if (resultCode != Activity.RESULT_OK) { result.success(null); return }
            val uri = data?.data
            if (uri == null) { result.success(null); return }
            try { result.success(copyVideoToCache(uri)) }
            catch (error: Exception) { result.error("PICKER_VIDEO_FAILED", error.message, null) }
            return
        }

        if (requestCode != imageRequestCode) return
        val result = pendingImageResult
        pendingImageResult = null
        if (result == null) return
        if (resultCode != Activity.RESULT_OK) { result.success(null); return }
        val uri = data?.data
        if (uri == null) { result.success(null); return }
        try { result.success(copyToCache(uri, pendingTargetSide, pendingJpegQuality)) }
        catch (error: Exception) { result.error("PICKER_COPY_FAILED", error.message, null) }
    }

    private fun copyToCache(uri: Uri, targetSide: Int, jpegQuality: Int): String {
        val maxSourceBytes = 25L * 1024L * 1024L
        contentResolver.openAssetFileDescriptor(uri, "r")?.use { afd ->
            if (afd.length > maxSourceBytes) {
                error("Selected image is larger than 25 MB.")
            }
        }

        val maxDimension = 12000
        val maxPixels = 40_000_000L

        fun validateDimensions(width: Int, height: Int) {
            require(width > 0 && height > 0) { "Unable to read image dimensions." }
            require(width <= maxDimension && height <= maxDimension) {
                "Image dimensions are too large."
            }
            require(width.toLong() * height.toLong() <= maxPixels) {
                "Image pixel count is too large."
            }
        }

        val bitmap = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val source = ImageDecoder.createSource(contentResolver, uri)
            ImageDecoder.decodeBitmap(source) { decoder, info, _ ->
                val width = info.size.width
                val height = info.size.height
                validateDimensions(width, height)
                val longest = max(width, height)
                if (longest > targetSide) {
                    val scale = targetSide.toDouble() / longest.toDouble()
                    decoder.setTargetSize(
                        max(1, (width * scale).toInt()),
                        max(1, (height * scale).toInt())
                    )
                }
                decoder.isMutableRequired = false
            }
        } else {
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            contentResolver.openInputStream(uri).use { input ->
                requireNotNull(input) { "Unable to open selected image." }
                BitmapFactory.decodeStream(input, null, bounds)
            }
            validateDimensions(bounds.outWidth, bounds.outHeight)
            var sample = 1
            var longest = max(bounds.outWidth, bounds.outHeight)
            while (longest / sample > targetSide * 2) sample *= 2
            val options = BitmapFactory.Options().apply { inSampleSize = sample }
            val decoded = contentResolver.openInputStream(uri).use { input ->
                requireNotNull(input) { "Unable to open selected image." }
                requireNotNull(BitmapFactory.decodeStream(input, null, options)) {
                    "Unsupported image format on this Android version."
                }
            }
            val orientation = try {
                contentResolver.openInputStream(uri).use { input ->
                    if (input == null) ExifInterface.ORIENTATION_NORMAL
                    else ExifInterface(input).getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)
                }
            } catch (_: Exception) {
                ExifInterface.ORIENTATION_NORMAL
            }
            normalizeExif(decoded, orientation)
        }

        val longest = max(bitmap.width, bitmap.height)
        val normalized = if (longest > targetSide) {
            val scale = targetSide.toFloat() / longest.toFloat()
            val width = (bitmap.width * scale).toInt().coerceAtLeast(1)
            val height = (bitmap.height * scale).toInt().coerceAtLeast(1)
            Bitmap.createScaledBitmap(bitmap, width, height, true)
        } else {
            bitmap
        }

        val outFile = File(cacheDir, "jovx-admin-${System.currentTimeMillis()}.jpg")
        outFile.outputStream().use { output ->
            check(normalized.compress(Bitmap.CompressFormat.JPEG, jpegQuality, output)) {
                "Unable to encode selected image."
            }
        }
        if (normalized !== bitmap) normalized.recycle()
        bitmap.recycle()
        return outFile.absolutePath
    }
}
