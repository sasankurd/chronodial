package com.sasankurd.chronodial

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Lets the Flutter Settings screen configure the home screen widgets.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "chronodial/widgets")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setPrefs" -> {
                        WidgetPrefs.save(this, call.argument("numerals"), call.argument("calendar"))
                        ChronoWidget.refreshAll(this)
                        result.success(true)
                    }
                    "setPhoto" -> {
                        val path = call.argument<String>("path")
                        val ok = path != null && runCatching { WidgetPrefs.savePhoto(this, path) }.getOrDefault(false)
                        ChronoWidget.refreshAll(this)
                        result.success(ok)
                    }
                    "clearPhoto" -> {
                        WidgetPrefs.photoFile(this).delete()
                        ChronoWidget.refreshAll(this)
                        result.success(true)
                    }
                    "hasPhoto" -> result.success(WidgetPrefs.photoFile(this).exists())
                    else -> result.notImplemented()
                }
            }
    }
}
