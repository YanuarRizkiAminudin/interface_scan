package com.yanuar.interface_scan

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.opencv.android.OpenCVLoader
import org.opencv.core.Core
import org.opencv.core.Mat
import org.opencv.core.MatOfDouble
import org.opencv.core.Size
import org.opencv.imgcodecs.Imgcodecs
import org.opencv.imgproc.Imgproc
import kotlin.math.roundToInt

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(
            messenger,
            "interfacescan/image_analysis",
            io.flutter.plugin.common.StandardMethodCodec.INSTANCE,
            messenger.makeBackgroundTaskQueue(),
        ).setMethodCallHandler { call, result ->
            if (call.method != "analyze") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val path = call.argument<String>("path")
            if (path.isNullOrBlank()) {
                result.error("invalid_path", "A screenshot path is required.", null)
                return@setMethodCallHandler
            }
            try {
                check(OpenCVLoader.initLocal()) { "OpenCV could not be loaded." }
                result.success(analyze(path))
            } catch (error: Exception) {
                result.error("image_analysis_failed", error.message, null)
            } catch (error: LinkageError) {
                result.error("opencv_unavailable", error.message, null)
            }
        }
    }

    private fun analyze(path: String): Map<String, Any> {
        val source = Imgcodecs.imread(path, Imgcodecs.IMREAD_COLOR)
        val resized = Mat()
        val gray = Mat()
        val edges = Mat()
        val labels = Mat()
        val mean = MatOfDouble()
        val deviation = MatOfDouble()
        try {
            require(!source.empty()) { "The screenshot could not be decoded." }
            val scale = minOf(1.0, 640.0 / maxOf(source.cols(), source.rows()))
            val width = (source.cols() * scale).roundToInt().coerceAtLeast(1)
            val height = (source.rows() * scale).roundToInt().coerceAtLeast(1)
            Imgproc.resize(source, resized, Size(width.toDouble(), height.toDouble()), 0.0, 0.0, Imgproc.INTER_AREA)
            Imgproc.cvtColor(resized, gray, Imgproc.COLOR_BGR2GRAY)
            Imgproc.Canny(gray, edges, 50.0, 150.0)
            val area = width.toDouble() * height
            val extrema = Core.minMaxLoc(gray)
            val total = extrema.minVal + extrema.maxVal

            var lowDetail = 0
            var tiles = 0
            for (y in 0 until height step 16) {
                for (x in 0 until width step 16) {
                    val tile = gray.submat(y, minOf(y + 16, height), x, minOf(x + 16, width))
                    try {
                        Core.meanStdDev(tile, mean, deviation)
                        val sigma = deviation.toArray().first()
                        if (sigma * sigma < 80) lowDetail++
                        tiles++
                    } finally {
                        tile.release()
                    }
                }
            }
            return mapOf(
                "edgeDensity" to Core.countNonZero(edges) / area,
                "lowDetailAreaRatio" to lowDetail.toDouble() / tiles,
                "contrastScore" to (if (total == 0.0) 0.0 else (extrema.maxVal - extrema.minVal) / total),
                "contourDensity" to (Imgproc.connectedComponents(edges, labels, 8) - 1) * 10000.0 / area,
                "meanLuminance" to Core.mean(gray).`val`[0],
                "imageWidth" to source.cols(),
                "imageHeight" to source.rows(),
                "analyzedWidth" to width,
                "analyzedHeight" to height,
                "engine" to "OpenCV 4.12.0",
            )
        } finally {
            listOf(source, resized, gray, edges, labels, mean, deviation).forEach { it.release() }
        }
    }
}