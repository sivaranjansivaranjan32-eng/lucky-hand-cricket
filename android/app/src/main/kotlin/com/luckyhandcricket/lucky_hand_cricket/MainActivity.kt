package com.luckyhandcricket.lucky_hand_cricket

import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Typeface
import android.graphics.pdf.PdfDocument
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.SoundPool
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.provider.MediaStore
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    private val channelName = "lucky_hand_cricket/device"
    private var soundPool: SoundPool? = null
    private val soundIds = mutableMapOf<String, Int>()
    private val loadedSounds = mutableSetOf<Int>()
    private var crowdPlayer: MediaPlayer? = null
    private var currentCrowdVolume = 0.45f

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        initSoundPool()

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "playSound" -> {
                            val name = call.argument<String>("name") ?: ""
                            val volume = (call.argument<Double>("volume") ?: 0.8).toFloat().coerceIn(0f, 1f)
                            playSound(name, volume)
                            result.success(true)
                        }
                        "startCrowd" -> {
                            val volume = (call.argument<Double>("volume") ?: 0.35).toFloat().coerceIn(0f, 1f)
                            startCrowdLoop(volume)
                            result.success(true)
                        }
                        "setCrowdVolume" -> {
                            val volume = (call.argument<Double>("volume") ?: 0.35).toFloat().coerceIn(0f, 1f)
                            currentCrowdVolume = volume
                            crowdPlayer?.setVolume(volume, volume)
                            result.success(true)
                        }
                        "stopCrowd" -> {
                            stopCrowdLoop()
                            result.success(true)
                        }
                        "vibrate" -> {
                            val pattern = call.argument<String>("pattern") ?: "tap"
                            triggerVibration(pattern)
                            result.success(true)
                        }
                        "saveFile" -> {
                            val fileName = call.argument<String>("fileName") ?: "Lucky-Hand-Cricket.txt"
                            val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
                            val bytes = call.argument<ByteArray>("bytes") ?: ByteArray(0)
                            val savedPath = saveToDownloads(fileName, mimeType, bytes)
                            result.success(savedPath)
                        }
                        "shareFile" -> {
                            val fileName = call.argument<String>("fileName") ?: "Lucky-Hand-Cricket-Scorecard.png"
                            val mimeType = call.argument<String>("mimeType") ?: "image/png"
                            val bytes = call.argument<ByteArray>("bytes") ?: ByteArray(0)
                            val text = call.argument<String>("text") ?: ""
                            val subject = call.argument<String>("subject") ?: "Lucky Hand Cricket Match Scorecard"
                            shareFile(fileName, mimeType, bytes, text, subject)
                            result.success(true)
                        }
                        "shareText" -> {
                            val text = call.argument<String>("text") ?: ""
                            val subject = call.argument<String>("subject") ?: "Lucky Hand Cricket"
                            shareText(text, subject)
                            result.success(true)
                        }
                        "generateScorecardPdf" -> {
                            val title = call.argument<String>("title") ?: "Lucky Hand Cricket Scorecard"
                            val subtitle = call.argument<String>("subtitle") ?: ""
                            val lines = call.argument<List<String>>("lines") ?: emptyList()
                            val pngBytes = call.argument<ByteArray>("logoBytes")
                            val pdfBytes = buildScorecardPdf(title, subtitle, lines, pngBytes)
                            result.success(pdfBytes)
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("DEVICE_ERR", e.message ?: "Native action failed", null)
                }
            }
    }

    private fun initSoundPool() {
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        soundPool = SoundPool.Builder()
            .setMaxStreams(6)
            .setAudioAttributes(attrs)
            .build().apply {
                setOnLoadCompleteListener { _, sampleId, status ->
                    if (status == 0) loadedSounds.add(sampleId)
                }
            }

        val soundFiles = listOf(
            "ball_delivery",
            "bat_hit",
            "dot_defense",
            "boundary_four",
            "boundary_six",
            "wicket",
            "match_win",
            "match_start",
            "room_join"
        )
        val cacheDir = File(cacheDir, "lhc_sounds").apply { mkdirs() }
        for (name in soundFiles) {
            try {
                val outFile = extractAssetToFile("flutter_assets/assets/sounds/$name.wav", File(cacheDir, "$name.wav"))
                if (outFile != null) {
                    val sid = soundPool?.load(outFile.absolutePath, 1) ?: 0
                    if (sid > 0) soundIds[name] = sid
                }
            } catch (_: Exception) {
            }
        }
    }

    private fun extractAssetToFile(assetPath: String, target: File): File? {
        return try {
            if (!target.exists() || target.length() == 0L) {
                assets.open(assetPath).use { input ->
                    FileOutputStream(target).use { output ->
                        input.copyTo(output)
                    }
                }
            }
            target
        } catch (_: Exception) {
            null
        }
    }

    private fun playSound(name: String, volume: Float) {
        if (volume <= 0.01f) return
        val pool = soundPool ?: return
        val sid = soundIds[name]
        if (sid != null && loadedSounds.contains(sid)) {
            pool.play(sid, volume, volume, 1, 0, 1.0f)
            return
        }
        // Fallback: one-shot MediaPlayer if SoundPool hasn't finished loading yet
        try {
            val cacheDir = File(cacheDir, "lhc_sounds").apply { mkdirs() }
            val file = extractAssetToFile("flutter_assets/assets/sounds/$name.wav", File(cacheDir, "$name.wav")) ?: return
            val mp = MediaPlayer()
            mp.setDataSource(file.absolutePath)
            mp.setVolume(volume, volume)
            mp.setOnCompletionListener { it.release() }
            mp.prepare()
            mp.start()
        } catch (_: Exception) {
        }
    }

    private fun startCrowdLoop(volume: Float) {
        currentCrowdVolume = volume
        if (volume <= 0.01f) {
            stopCrowdLoop()
            return
        }
        try {
            if (crowdPlayer != null) {
                crowdPlayer?.setVolume(volume, volume)
                if (crowdPlayer?.isPlaying != true) crowdPlayer?.start()
                return
            }
            val cacheDir = File(cacheDir, "lhc_sounds").apply { mkdirs() }
            val file = extractAssetToFile("flutter_assets/assets/sounds/crowd_bed.wav", File(cacheDir, "crowd_bed.wav")) ?: return
            crowdPlayer = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_GAME)
                        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                        .build()
                )
                setDataSource(file.absolutePath)
                isLooping = true
                setVolume(volume, volume)
                prepare()
                start()
            }
        } catch (_: Exception) {
        }
    }

    private fun stopCrowdLoop() {
        try {
            crowdPlayer?.stop()
            crowdPlayer?.release()
        } catch (_: Exception) {
        }
        crowdPlayer = null
    }

    private fun triggerVibration(pattern: String) {
        val vibrator: Vibrator? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val mgr = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
            mgr?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
        if (vibrator == null || !vibrator.hasVibrator()) return

        val (timings, amps) = when (pattern) {
            "bowl" -> longArrayOf(0, 65, 55, 45) to intArrayOf(0, 150, 0, 120)
            "hit" -> longArrayOf(0, 50) to intArrayOf(0, 180)
            "boundary" -> longArrayOf(0, 80, 60, 130) to intArrayOf(0, 210, 0, 255)
            "wicket" -> longArrayOf(0, 110, 60, 110, 60, 180) to intArrayOf(0, 255, 0, 220, 0, 255)
            else -> longArrayOf(0, 35) to intArrayOf(0, 120)
        }

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vibrator.vibrate(VibrationEffect.createWaveform(timings, amps, -1))
            } else {
                @Suppress("DEPRECATION")
                vibrator.vibrate(timings, -1)
            }
        } catch (_: Exception) {
        }
    }

    private fun saveToDownloads(fileName: String, mimeType: String, bytes: ByteArray): String {
        val safeName = fileName.replace(Regex("[^a-zA-Z0-9._-]"), "_")
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val values = ContentValues().apply {
                put(MediaStore.Downloads.DISPLAY_NAME, safeName)
                put(MediaStore.Downloads.MIME_TYPE, mimeType)
                put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS + "/LuckyHandCricket")
                put(MediaStore.Downloads.IS_PENDING, 1)
            }
            val resolver = contentResolver
            val uri: Uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                ?: throw IllegalStateException("Could not create file in Downloads")
            resolver.openOutputStream(uri)?.use { out ->
                out.write(bytes)
                out.flush()
            } ?: throw IllegalStateException("Could not open Downloads output stream")
            values.clear()
            values.put(MediaStore.Downloads.IS_PENDING, 0)
            resolver.update(uri, values, null, null)
            return "Downloads/LuckyHandCricket/$safeName"
        } else {
            @Suppress("DEPRECATION")
            val dir = File(
                Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS),
                "LuckyHandCricket"
            )
            if (!dir.exists()) dir.mkdirs()
            val outFile = File(dir, safeName)
            FileOutputStream(outFile).use { it.write(bytes) }
            return outFile.absolutePath
        }
    }

    private fun shareFile(
        fileName: String,
        mimeType: String,
        bytes: ByteArray,
        text: String,
        subject: String
    ) {
        val safeName = fileName.replace(Regex("[^a-zA-Z0-9._-]"), "_")
        val shareDir = File(cacheDir, "scorecards").apply { mkdirs() }
        val file = File(shareDir, safeName)
        FileOutputStream(file).use { it.write(bytes) }

        val uri = FileProvider.getUriForFile(this, "$packageName.fileprovider", file)
        val intent = Intent(Intent.ACTION_SEND).apply {
            type = mimeType
            putExtra(Intent.EXTRA_STREAM, uri)
            putExtra(Intent.EXTRA_SUBJECT, subject)
            if (text.isNotEmpty()) putExtra(Intent.EXTRA_TEXT, text)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        startActivity(Intent.createChooser(intent, "Share Scorecard"))
    }

    private fun shareText(text: String, subject: String) {
        val intent = Intent(Intent.ACTION_SEND).apply {
            type = "text/plain"
            putExtra(Intent.EXTRA_SUBJECT, subject)
            putExtra(Intent.EXTRA_TEXT, text)
        }
        startActivity(Intent.createChooser(intent, "Share Match Summary"))
    }

    private fun buildScorecardPdf(
        title: String,
        subtitle: String,
        lines: List<String>,
        logoBytes: ByteArray?
    ): ByteArray {
        val doc = PdfDocument()
        val pageWidth = 595
        val pageHeight = 842
        var pageNum = 1
        var pageInfo = PdfDocument.PageInfo.Builder(pageWidth, pageHeight, pageNum).create()
        var page = doc.startPage(pageInfo)
        var canvas = page.canvas

        val bgPaint = Paint().apply { color = Color.parseColor("#0A1F18") }
        val goldPaint = Paint().apply { color = Color.parseColor("#F6C445") }
        val cardPaint = Paint().apply { color = Color.parseColor("#123327") }
        val textWhite = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
            textSize = 11.5f
            typeface = Typeface.create(Typeface.MONOSPACE, Typeface.NORMAL)
        }
        val headingPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.parseColor("#F6C445")
            textSize = 13f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
        }
        val titlePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
            textSize = 20f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
        }
        val subPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.parseColor("#CBE2D8")
            textSize = 11.5f
        }

        fun drawHeader(c: Canvas) {
            c.drawRect(0f, 0f, pageWidth.toFloat(), pageHeight.toFloat(), bgPaint)
            c.drawRoundRect(RectF(24f, 24f, (pageWidth - 24).toFloat(), 110f), 14f, 14f, cardPaint)
            c.drawRect(24f, 106f, (pageWidth - 24).toFloat(), 110f, goldPaint)
            var tx = 44f
            if (logoBytes != null && logoBytes.isNotEmpty()) {
                val bmp = BitmapFactory.decodeByteArray(logoBytes, 0, logoBytes.size)
                if (bmp != null) {
                    c.drawBitmap(bmp, null, RectF(38f, 38f, 94f, 94f), null)
                    tx = 110f
                }
            }
            c.drawText(title, tx, 64f, titlePaint)
            c.drawText(subtitle, tx, 86f, subPaint)
        }

        drawHeader(canvas)
        var y = 140f
        for (raw in lines) {
            if (y > pageHeight - 54f) {
                doc.finishPage(page)
                pageNum++
                pageInfo = PdfDocument.PageInfo.Builder(pageWidth, pageHeight, pageNum).create()
                page = doc.startPage(pageInfo)
                canvas = page.canvas
                drawHeader(canvas)
                y = 140f
            }
            when {
                raw.startsWith("## ") -> {
                    y += 8f
                    canvas.drawText(raw.removePrefix("## "), 32f, y, headingPaint)
                    y += 18f
                }
                raw.isBlank() -> {
                    y += 10f
                }
                else -> {
                    canvas.drawText(raw, 32f, y, textWhite)
                    y += 16f
                }
            }
        }
        val footerPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.parseColor("#8AB0A0")
            textSize = 9.5f
        }
        canvas.drawText("Generated by Lucky Hand Cricket • Free-Play Accessible Cricket", 32f, (pageHeight - 24).toFloat(), footerPaint)
        doc.finishPage(page)

        val out = ByteArrayOutputStream()
        doc.writeTo(out)
        doc.close()
        return out.toByteArray()
    }

    override fun onDestroy() {
        stopCrowdLoop()
        soundPool?.release()
        soundPool = null
        super.onDestroy()
    }
}
