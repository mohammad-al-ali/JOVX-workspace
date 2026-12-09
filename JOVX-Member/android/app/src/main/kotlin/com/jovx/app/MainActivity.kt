package com.jovx.app

import android.app.Activity
import android.os.Bundle
import android.os.Build
import android.app.NotificationManager
import android.app.NotificationChannel
import android.content.ClipData
import android.content.ContentValues
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.ColorMatrix
import android.graphics.ColorMatrixColorFilter
import android.graphics.Paint
import android.graphics.Matrix
import android.net.Uri
import android.os.SystemClock
import android.provider.MediaStore
import android.provider.Settings
import android.util.Base64
import androidx.exifinterface.media.ExifInterface
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileOutputStream
import java.util.UUID
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

// FlutterFragmentActivity: the system biometric prompt (local_auth) needs a FragmentActivity.
class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val CHANNEL = "jovx/media_picker"
        private const val REQUEST_PICK_IMAGE = 7417
        private const val REQUEST_CAPTURE_IMAGE = 7418
        private const val NOTIFICATION_CHANNEL_GENERAL = "jovx_general"
        private const val NOTIFICATION_CHANNEL_IMPORTANT = "jovx_important"
    }

    private var pendingImageResult: MethodChannel.Result? = null
    private var pendingMode: String = "file"
    private var pendingSquare: Boolean = false
    private var pendingMaxBytes: Int = 900_000
    private var pendingMaxDimension: Int = 1200
    private var pendingEnhance: Boolean = false
    private var pendingCaptureUri: Uri? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        ensureNotificationChannels()
    }

    private fun ensureNotificationChannels() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return

        val manager = getSystemService(NotificationManager::class.java)
        val general = NotificationChannel(
            NOTIFICATION_CHANNEL_GENERAL,
            "JOVX",
            NotificationManager.IMPORTANCE_DEFAULT
        ).apply {
            description = "عروض وتحديثات JOVX"
            enableVibration(true)
        }
        val important = NotificationChannel(
            NOTIFICATION_CHANNEL_IMPORTANT,
            "JOVX مهم",
            NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = "الجوائز والطلبات والتنبيهات المهمة"
            enableVibration(true)
        }
        manager.createNotificationChannels(listOf(general, important))
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        AppUpdateVerifier.register(flutterEngine.dartExecutor.binaryMessenger, this)

        // Offline card codes follow the clock that keeps running during sleep
        // and ignores changes to the wall clock.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "jovx/clock"
        ).setMethodCallHandler { call, result ->
            if (call.method != "read") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val boot = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                Settings.Global.getInt(contentResolver, Settings.Global.BOOT_COUNT, -1)
            } else {
                -1
            }
            result.success(
                mapOf("elapsed" to SystemClock.elapsedRealtime(), "boot" to boot)
            )
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "pickImage" -> openPicker(
                    result = result,
                    mode = "file",
                    square = false,
                    maxBytes = 10_000_000,
                    maxDimension = 2400,
                    enhance = false
                )
                "pickProductImageFile" -> openPicker(
                    result = result,
                    mode = "jpeg_file",
                    square = false,
                    maxBytes = (call.argument<Int>("maxBytes") ?: 1_450_000)
                        .coerceIn(300_000, 1_500_000),
                    maxDimension = (call.argument<Int>("maxDimension") ?: 1600)
                        .coerceIn(800, 1600),
                    enhance = false
                )
                "pickJpegDataUri" -> openPicker(
                    result = result,
                    mode = "jpeg_data_uri",
                    square = call.argument<Boolean>("square") ?: false,
                    maxBytes = (call.argument<Int>("maxBytes") ?: 900_000)
                        .coerceIn(100_000, 1_900_000),
                    maxDimension = (call.argument<Int>("maxDimension") ?: 1200)
                        .coerceIn(512, 2000),
                    enhance = call.argument<Boolean>("enhance") ?: false
                )
                "captureJpegDataUri" -> openCamera(
                    result = result,
                    square = call.argument<Boolean>("square") ?: false,
                    maxBytes = (call.argument<Int>("maxBytes") ?: 900_000)
                        .coerceIn(100_000, 1_900_000),
                    maxDimension = (call.argument<Int>("maxDimension") ?: 1200)
                        .coerceIn(512, 2000),
                    enhance = call.argument<Boolean>("enhance") ?: false
                )
                else -> result.notImplemented()
            }
        }
    }

    private fun openPicker(
        result: MethodChannel.Result,
        mode: String,
        square: Boolean,
        maxBytes: Int,
        maxDimension: Int,
        enhance: Boolean
    ) {
        if (pendingImageResult != null) {
            result.error("PICKER_BUSY", "Image picker is already open.", null)
            return
        }

        pendingImageResult = result
        pendingMode = mode
        pendingSquare = square
        pendingMaxBytes = maxBytes
        pendingMaxDimension = maxDimension
        pendingEnhance = enhance

        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "image/*"
        }

        try {
            startActivityForResult(intent, REQUEST_PICK_IMAGE)
        } catch (error: Exception) {
            clearPending()
            result.error(
                "PICKER_UNAVAILABLE",
                error.message ?: "No image picker available.",
                null
            )
        }
    }

    private fun openCamera(
        result: MethodChannel.Result,
        square: Boolean,
        maxBytes: Int,
        maxDimension: Int,
        enhance: Boolean
    ) {
        if (pendingImageResult != null) {
            result.error("PICKER_BUSY", "Image picker is already open.", null)
            return
        }

        val values = ContentValues().apply {
            put(MediaStore.Images.Media.DISPLAY_NAME, "jovx-${UUID.randomUUID()}.jpg")
            put(MediaStore.Images.Media.MIME_TYPE, "image/jpeg")
        }
        val uri = try {
            contentResolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values)
        } catch (_: Exception) {
            null
        }
        if (uri == null) {
            result.error("CAMERA_STORAGE_UNAVAILABLE", "Cannot prepare camera output.", null)
            return
        }

        val intent = Intent(MediaStore.ACTION_IMAGE_CAPTURE).apply {
            putExtra(MediaStore.EXTRA_OUTPUT, uri)
            addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_READ_URI_PERMISSION)
            clipData = ClipData.newRawUri("JOVX capture", uri)
        }
        if (intent.resolveActivity(packageManager) == null) {
            contentResolver.delete(uri, null, null)
            result.error("CAMERA_UNAVAILABLE", "No camera application is available.", null)
            return
        }

        pendingImageResult = result
        pendingMode = "camera_jpeg_data_uri"
        pendingSquare = square
        pendingMaxBytes = maxBytes
        pendingMaxDimension = maxDimension
        pendingEnhance = enhance
        pendingCaptureUri = uri

        try {
            startActivityForResult(intent, REQUEST_CAPTURE_IMAGE)
        } catch (error: Exception) {
            contentResolver.delete(uri, null, null)
            clearPending()
            result.error("CAMERA_UNAVAILABLE", error.message ?: "Cannot open camera.", null)
        }
    }

    @Deprecated("Kept for broad Android device support.")
    override fun onActivityResult(
        requestCode: Int,
        resultCode: Int,
        data: Intent?
    ) {
        if (requestCode != REQUEST_PICK_IMAGE && requestCode != REQUEST_CAPTURE_IMAGE) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }

        val result = pendingImageResult
        val mode = pendingMode
        val square = pendingSquare
        val maxBytes = pendingMaxBytes
        val maxDimension = pendingMaxDimension
        val enhance = pendingEnhance
        val captureUri = pendingCaptureUri
        clearPending()

        if (result == null) {
            captureUri?.let { runCatching { contentResolver.delete(it, null, null) } }
            return
        }

        if (resultCode != Activity.RESULT_OK) {
            captureUri?.let { runCatching { contentResolver.delete(it, null, null) } }
            result.success(null)
            return
        }

        val uri = if (requestCode == REQUEST_CAPTURE_IMAGE) captureUri else data?.data
        if (uri == null) {
            result.error("PICKER_EMPTY", "No image selected.", null)
            return
        }

        try {
            if (mode == "jpeg_data_uri" || mode == "camera_jpeg_data_uri") {
                result.success(
                    jpegDataUri(
                        uri = uri,
                        square = square,
                        maxBytes = maxBytes,
                        maxDimension = maxDimension,
                        enhance = enhance
                    )
                )
            } else if (mode == "jpeg_file") {
                result.success(
                    jpegFile(
                        uri = uri,
                        square = square,
                        maxBytes = maxBytes,
                        maxDimension = maxDimension,
                        enhance = enhance
                    )
                )
            } else {
                result.success(copyUriToCache(uri))
            }
        } catch (error: OutOfMemoryError) {
            result.error(
                "IMAGE_TOO_LARGE",
                "Selected image is too large to process.",
                null
            )
        } catch (error: Exception) {
            result.error(
                "PICKER_PROCESS_FAILED",
                error.message ?: "Failed to process selected image.",
                null
            )
        } finally {
            if (requestCode == REQUEST_CAPTURE_IMAGE) {
                runCatching { contentResolver.delete(uri, null, null) }
            }
        }
    }

    private fun clearPending() {
        pendingImageResult = null
        pendingMode = "file"
        pendingSquare = false
        pendingMaxBytes = 900_000
        pendingMaxDimension = 1200
        pendingEnhance = false
        pendingCaptureUri = null
    }

    private fun copyUriToCache(uri: Uri): String {
        val mime = contentResolver.getType(uri).orEmpty().lowercase()
        val extension = when {
            mime.contains("png") -> "png"
            mime.contains("webp") -> "webp"
            else -> "jpg"
        }

        val dir = File(cacheDir, "jovx-product-images")
        if (!dir.exists()) dir.mkdirs()

        val file = File(dir, "${UUID.randomUUID()}.$extension")

        contentResolver.openInputStream(uri).use { input ->
            requireNotNull(input) { "Selected image cannot be opened." }
            FileOutputStream(file).use { output -> input.copyTo(output) }
        }

        if (!file.exists() || file.length() < 16L) {
            throw IllegalStateException("Selected image is empty.")
        }

        return file.absolutePath
    }

    private fun jpegDataUri(
        uri: Uri,
        square: Boolean,
        maxBytes: Int,
        maxDimension: Int,
        enhance: Boolean
    ): String {
        val bytes = jpegBytes(
            uri = uri,
            square = square,
            maxBytes = maxBytes,
            maxDimension = maxDimension,
            enhance = enhance
        )
        val encoded = Base64.encodeToString(bytes, Base64.NO_WRAP)
        return "data:image/jpeg;base64,$encoded"
    }

    private fun jpegFile(
        uri: Uri,
        square: Boolean,
        maxBytes: Int,
        maxDimension: Int,
        enhance: Boolean
    ): String {
        val bytes = jpegBytes(
            uri = uri,
            square = square,
            maxBytes = maxBytes,
            maxDimension = maxDimension,
            enhance = enhance
        )
        val dir = File(cacheDir, "jovx-product-images")
        if (!dir.exists() && !dir.mkdirs()) {
            throw IllegalStateException("Cannot create the product image cache.")
        }
        val file = File(dir, "${UUID.randomUUID()}.jpg")
        FileOutputStream(file).use { output -> output.write(bytes) }
        if (!file.exists() || file.length() < 16L || file.length() > maxBytes) {
            runCatching { file.delete() }
            throw IllegalStateException("Processed image file is invalid.")
        }
        return file.absolutePath
    }

    private fun jpegBytes(
        uri: Uri,
        square: Boolean,
        maxBytes: Int,
        maxDimension: Int,
        enhance: Boolean
    ): ByteArray {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        contentResolver.openInputStream(uri).use { input ->
            requireNotNull(input) { "Selected image cannot be opened." }
            BitmapFactory.decodeStream(input, null, bounds)
        }

        if (bounds.outWidth <= 0 || bounds.outHeight <= 0) {
            throw IllegalStateException("Selected file is not a readable image.")
        }

        var sample = 1
        while (max(bounds.outWidth, bounds.outHeight) / sample > 2600) {
            sample *= 2
        }

        val options = BitmapFactory.Options().apply {
            inSampleSize = sample
            inPreferredConfig = Bitmap.Config.ARGB_8888
        }

        var bitmap = contentResolver.openInputStream(uri).use { input ->
            requireNotNull(input) { "Selected image cannot be opened." }
            BitmapFactory.decodeStream(input, null, options)
        } ?: throw IllegalStateException("Selected image cannot be decoded.")

        bitmap = applyExifOrientation(bitmap, readExifOrientation(uri))

        if (square && bitmap.width != bitmap.height) {
            val side = min(bitmap.width, bitmap.height)
            val left = (bitmap.width - side) / 2
            val top = (bitmap.height - side) / 2
            val cropped = Bitmap.createBitmap(bitmap, left, top, side, side)
            if (cropped !== bitmap) bitmap.recycle()
            bitmap = cropped
        }

        bitmap = scaleDown(bitmap, maxDimension)
        if (enhance) bitmap = enhanceForCatalog(bitmap)
        var quality = 88
        var bytes = compress(bitmap, quality)

        while (bytes.size > maxBytes && quality > 56) {
            quality -= 7
            bytes = compress(bitmap, quality)
        }

        var shrinkPass = 0
        while (bytes.size > maxBytes && shrinkPass < 3) {
            shrinkPass += 1
            val target = (max(bitmap.width, bitmap.height) * 0.82).roundToInt()
                .coerceAtLeast(420)
            bitmap = scaleDown(bitmap, target)
            quality = 76
            bytes = compress(bitmap, quality)
        }

        if (bytes.size > maxBytes) {
            bitmap.recycle()
            throw IllegalStateException("Processed image is still too large.")
        }

        bitmap.recycle()
        return bytes
    }

    private fun readExifOrientation(uri: Uri): Int {
        return try {
            contentResolver.openInputStream(uri).use { input ->
                if (input == null) return ExifInterface.ORIENTATION_NORMAL
                ExifInterface(input).getAttributeInt(
                    ExifInterface.TAG_ORIENTATION,
                    ExifInterface.ORIENTATION_NORMAL
                )
            }
        } catch (_: Exception) {
            ExifInterface.ORIENTATION_NORMAL
        }
    }

    private fun applyExifOrientation(source: Bitmap, orientation: Int): Bitmap {
        val matrix = Matrix()
        when (orientation) {
            ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> matrix.setScale(-1f, 1f)
            ExifInterface.ORIENTATION_ROTATE_180 -> matrix.setRotate(180f)
            ExifInterface.ORIENTATION_FLIP_VERTICAL -> {
                matrix.setRotate(180f)
                matrix.postScale(-1f, 1f)
            }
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
            else -> return source
        }

        val corrected = Bitmap.createBitmap(
            source,
            0,
            0,
            source.width,
            source.height,
            matrix,
            true
        )
        if (corrected !== source) source.recycle()
        return corrected
    }

    private fun enhanceForCatalog(source: Bitmap): Bitmap {
        val output = Bitmap.createBitmap(
            source.width,
            source.height,
            Bitmap.Config.ARGB_8888
        )
        val contrast = 1.035f
        val offset = (1f - contrast) * 128f
        val contrastMatrix = ColorMatrix(
            floatArrayOf(
                contrast, 0f, 0f, 0f, offset,
                0f, contrast, 0f, 0f, offset,
                0f, 0f, contrast, 0f, offset,
                0f, 0f, 0f, 1f, 0f
            )
        )
        val matrix = ColorMatrix().apply {
            setSaturation(1.025f)
            postConcat(contrastMatrix)
        }
        val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG).apply {
            colorFilter = ColorMatrixColorFilter(matrix)
        }
        Canvas(output).drawBitmap(source, 0f, 0f, paint)
        if (output !== source) source.recycle()
        return output
    }

    private fun scaleDown(source: Bitmap, maxDimension: Int): Bitmap {
        val largest = max(source.width, source.height)
        if (largest <= maxDimension) return source

        val ratio = maxDimension.toDouble() / largest.toDouble()
        val width = (source.width * ratio).roundToInt().coerceAtLeast(1)
        val height = (source.height * ratio).roundToInt().coerceAtLeast(1)
        val scaled = Bitmap.createScaledBitmap(source, width, height, true)
        if (scaled !== source) source.recycle()
        return scaled
    }

    private fun compress(bitmap: Bitmap, quality: Int): ByteArray {
        val stream = ByteArrayOutputStream()
        if (!bitmap.compress(Bitmap.CompressFormat.JPEG, quality, stream)) {
            throw IllegalStateException("Image compression failed.")
        }
        return stream.toByteArray()
    }
}
