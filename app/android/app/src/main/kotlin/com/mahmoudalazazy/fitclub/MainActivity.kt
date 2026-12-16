package com.mahmoudalazazy.fitclub

import android.app.Activity
import android.content.Intent
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * The phone's own camera, asked for a small clip.
 *
 * A form-check clip only has to show a lift, and the phone's camera app writes
 * a very large file at its default quality. This opens the same camera with
 * MediaStore.EXTRA_VIDEO_QUALITY set to 0, which is the low setting the camera
 * app itself offers, so what comes back is a fraction of the size before it
 * ever reaches the network. No transcoding: the phone records small.
 *
 * If the camera app refuses the extra or the user cancels, the Dart side falls
 * back to its own picker, so a phone that behaves differently still sends.
 */
class MainActivity : FlutterActivity() {
    private val channelName = "fitclub/camera"
    private var pending: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "recordLowQuality" -> recordLowQuality(result)
                    else -> result.notImplemented()
                }
            }
    }

    private fun recordLowQuality(result: MethodChannel.Result) {
        if (pending != null) {
            result.error("busy", "The camera is already open.", null)
            return
        }
        val intent = Intent(MediaStore.ACTION_VIDEO_CAPTURE).apply {
            putExtra(MediaStore.EXTRA_VIDEO_QUALITY, 0)
            // Three minutes is the longest a form check needs, and the camera
            // app respects this even before the file exists.
            putExtra(MediaStore.EXTRA_DURATION_LIMIT, 180)
        }
        if (intent.resolveActivity(packageManager) == null) {
            result.error("no_camera", "This phone has no camera app.", null)
            return
        }
        pending = result
        try {
            startActivityForResult(intent, REQUEST_VIDEO)
        } catch (e: Exception) {
            pending = null
            result.error("camera_failed", e.message ?: "The camera did not open.", null)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != REQUEST_VIDEO) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val result = pending
        pending = null
        if (result == null) return
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            // A cancel is not a failure: the Dart side treats null as "nothing
            // came back" and leaves the screen as it was.
            result.success(null)
            return
        }
        result.success(uri.toString())
    }

    companion object {
        private const val REQUEST_VIDEO = 4317
    }
}
