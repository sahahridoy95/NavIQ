package com.naviq.app

import android.content.ActivityNotFoundException
import android.content.ContentValues
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.provider.MediaStore
import android.provider.Settings
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest

class MainActivity : FlutterActivity() {
    private var player: MediaPlayer? = null
    private var oldVolume: Int? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "naviq/alarm")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "ring" -> ring(call.argument<String>("title") ?: "NavIQ")
                    "stop" -> silence()
                    // Opens the dialer only; the user presses call.
                    "dial" -> try {
                        startActivity(
                            Intent(Intent.ACTION_DIAL, Uri.parse("tel:" + call.argument<String>("number")))
                        )
                    } catch (e: ActivityNotFoundException) {
                        return@setMethodCallHandler result.error("no_dialer", e.message, null)
                    }
                    "install" -> return@setMethodCallHandler try {
                        result.success(install(call.argument<String>("path")!!, call.argument<String>("sha256")!!))
                    } catch (e: Exception) {
                        result.error("install", e.message, null)
                    }
                    "saveDownload" -> return@setMethodCallHandler try {
                        result.success(saveDownload(call.argument<String>("name")!!, call.argument<String>("content")!!))
                    } catch (e: Exception) {
                        result.error("save", e.message, null)
                    }
                    "openUrl" -> try {
                        val uri = Uri.parse(call.argument<String>("url"))
                        require(uri.scheme == "https")
                        startActivity(Intent(Intent.ACTION_VIEW, uri))
                    } catch (e: Exception) {
                        return@setMethodCallHandler result.error("open", e.message, null)
                    }
                    "sms" -> try {
                        startActivity(
                            Intent(Intent.ACTION_SENDTO, Uri.parse("smsto:" + call.argument<String>("to")))
                                .putExtra("sms_body", call.argument<String>("body"))
                        )
                    } catch (e: ActivityNotFoundException) {
                        return@setMethodCallHandler result.error("no_sms", e.message, null)
                    }
                    "share" -> startActivity(
                        Intent.createChooser(
                            Intent(Intent.ACTION_SEND).setType("text/plain")
                                .putExtra(Intent.EXTRA_TEXT, call.argument<String>("text")),
                            null,
                        )
                    )
                    "moveToBack" -> moveTaskToBack(true)
                    "askNotifications" -> if (Build.VERSION.SDK_INT >= 33) {
                        requestPermissions(arrayOf("android.permission.POST_NOTIFICATIONS"), 1)
                    }
                    else -> return@setMethodCallHandler result.notImplemented()
                }
                result.success(null)
            }
    }

    /** Writes a file to the public Download folder; needs Android 10+. */
    private fun saveDownload(name: String, content: String): Boolean {
        if (Build.VERSION.SDK_INT < 29) return false
        val values = ContentValues().apply {
            put(MediaStore.Downloads.DISPLAY_NAME, name)
            put(MediaStore.Downloads.MIME_TYPE, "application/gpx+xml")
        }
        val uri = contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
            ?: return false
        contentResolver.openOutputStream(uri)?.use { it.write(content.toByteArray()) } ?: return false
        return true
    }

    /** Checks the download, then hands it to Android's installer. */
    private fun install(path: String, sha256: String): String {
        val file = File(path)
        val digest = MessageDigest.getInstance("SHA-256")
        file.inputStream().use { input ->
            val buffer = ByteArray(65536)
            while (true) {
                val read = input.read(buffer)
                if (read < 0) break
                digest.update(buffer, 0, read)
            }
        }
        if (digest.digest().joinToString("") { "%02x".format(it) } != sha256) return "corrupt"
        if (Build.VERSION.SDK_INT >= 26 && !packageManager.canRequestPackageInstalls()) {
            startActivity(
                Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:$packageName"))
            )
            return "permission"
        }
        val uri = FileProvider.getUriForFile(this, "$packageName.updates", file)
        startActivity(
            Intent(Intent.ACTION_VIEW)
                .setDataAndType(uri, "application/vnd.android.package-archive")
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        )
        return "ok"
    }

    private fun ring(title: String) {
        silence()
        val attributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ALARM)
            .build()
        // Make sure a muted alarm volume cannot keep the traveller asleep.
        val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val wanted = audio.getStreamMaxVolume(AudioManager.STREAM_ALARM) * 7 / 10
        val current = audio.getStreamVolume(AudioManager.STREAM_ALARM)
        if (current < wanted) {
            oldVolume = current
            audio.setStreamVolume(AudioManager.STREAM_ALARM, wanted, 0)
        }
        val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
        player = try {
            MediaPlayer().apply {
                setAudioAttributes(attributes)
                setDataSource(this@MainActivity, uri)
                isLooping = true
                prepare()
                start()
            }
        } catch (e: Exception) {
            null // Vibration and the notification still fire.
        }
        val vibrator = getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        val pattern = longArrayOf(0, 800, 400)
        @Suppress("DEPRECATION")
        if (Build.VERSION.SDK_INT >= 26) {
            vibrator.vibrate(VibrationEffect.createWaveform(pattern, 0), attributes)
        } else {
            vibrator.vibrate(pattern, 0, attributes)
        }
        notifyArrival(title)
    }

    private fun notifyArrival(title: String) {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val open = PendingIntent.getActivity(
            this, 0,
            Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        @Suppress("DEPRECATION")
        val builder = if (Build.VERSION.SDK_INT >= 26) {
            manager.createNotificationChannel(
                NotificationChannel("arrival", "Arrival alarm", NotificationManager.IMPORTANCE_HIGH)
            )
            Notification.Builder(this, "arrival")
        } else {
            Notification.Builder(this).setPriority(Notification.PRIORITY_MAX)
        }
        manager.notify(
            7,
            builder.setSmallIcon(applicationInfo.icon)
                .setContentTitle(title)
                .setCategory(Notification.CATEGORY_ALARM)
                .setContentIntent(open)
                .setFullScreenIntent(open, true)
                .setOngoing(true)
                .build(),
        )
    }

    private fun silence() {
        player?.release()
        player = null
        (getSystemService(Context.VIBRATOR_SERVICE) as Vibrator).cancel()
        (getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).cancel(7)
        oldVolume?.let {
            (getSystemService(Context.AUDIO_SERVICE) as AudioManager)
                .setStreamVolume(AudioManager.STREAM_ALARM, it, 0)
        }
        oldVolume = null
    }

    override fun onDestroy() {
        silence()
        super.onDestroy()
    }
}
