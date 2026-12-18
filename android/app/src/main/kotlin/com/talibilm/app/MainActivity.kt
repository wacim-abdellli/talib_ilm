package com.talibilm.app

import android.app.UiModeManager
import android.content.ComponentCallbacks
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import com.ryanheise.audioservice.AudioServiceActivity
import es.antonborri.home_widget.HomeWidgetPlugin
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    private val channelName = "com.talibilm.app/dhikr_overlay"
    private var nativeCompassHandler: NativeCompassHandler? = null

    companion object {
        private const val PREF_LAST_NATIVE_NIGHT_MODE = "last_native_app_night_mode"
        private var configCallbacksRegistered = false

        fun applyApplicationNightMode(
            context: Context,
            mode: String,
            force: Boolean = false
        ) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return
            try {
                val widgetData = HomeWidgetPlugin.getData(context)
                val prevMode = widgetData.getString(PREF_LAST_NATIVE_NIGHT_MODE, null)
                if (!force && prevMode == mode) return
                widgetData.edit().putString(PREF_LAST_NATIVE_NIGHT_MODE, mode).apply()

                val uiModeManager = context.getSystemService(UiModeManager::class.java)
                val nightMode = when (mode) {
                    "dark" -> UiModeManager.MODE_NIGHT_YES
                    "light" -> UiModeManager.MODE_NIGHT_NO
                    else -> UiModeManager.MODE_NIGHT_AUTO
                }
                uiModeManager?.setApplicationNightMode(nightMode)
            } catch (_: Exception) {}
        }

        fun syncSystemUiModeAndRefreshWidgets(context: Context, newConfig: Configuration) {
            try {
                val isNight = (newConfig.uiMode and Configuration.UI_MODE_NIGHT_MASK) ==
                    Configuration.UI_MODE_NIGHT_YES
                val widgetData = HomeWidgetPlugin.getData(context)
                val prevNight = if (widgetData.contains("last_seen_system_night")) {
                    widgetData.getBoolean("last_seen_system_night", !isNight)
                } else {
                    !isNight
                }
                val isUserSelectedWidget = widgetData.getBoolean("widget_theme_user_selected", false)
                if (prevNight != isNight) {
                    val editor = widgetData.edit()
                        .putBoolean("last_seen_system_night", isNight)
                    if (!isUserSelectedWidget) {
                        editor
                            .putBoolean("widget_is_dark", isNight)
                            .putString("prayer_widget_theme_mode", if (isNight) "dark" else "light")
                    }
                    editor.apply()
                }
            } catch (_: Exception) {}
            WidgetChronometerHelper.refreshAllWidgets(context)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            splashScreen.setOnExitAnimationListener { splashScreenView ->
                splashScreenView.remove()
            }
        }
    }

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        syncSystemUiModeAndRefreshWidgets(applicationContext, newConfig)
    }

    override fun onDestroy() {
        nativeCompassHandler?.dispose()
        nativeCompassHandler = null
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        nativeCompassHandler?.dispose()
        val compassHandler = NativeCompassHandler(applicationContext).also {
            nativeCompassHandler = it
        }
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "com.talibilm.app/qibla_compass")
            .setStreamHandler(compassHandler)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.talibilm.app/qibla_compass_info")
            .setMethodCallHandler(compassHandler)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.talibilm.app/app_theme")
            .setMethodCallHandler { call, result ->
                if (call.method == "setApplicationNightMode") {
                    val mode = call.argument<String>("mode") ?: "system"
                    val force = call.argument<Boolean>("force") ?: false
                    applyApplicationNightMode(applicationContext, mode, force)
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
        if (!configCallbacksRegistered) {
            configCallbacksRegistered = true
            val appCtx = applicationContext
            appCtx.registerComponentCallbacks(object : ComponentCallbacks {
                override fun onConfigurationChanged(newConfig: Configuration) {
                    syncSystemUiModeAndRefreshWidgets(appCtx, newConfig)
                }

                override fun onLowMemory() {}
            })
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasOverlayPermission" -> result.success(
                        Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(this)
                    )
                    "requestOverlayPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            try {
                                val intent = Intent(
                                    Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                    Uri.parse("package:$packageName"),
                                )
                                startActivity(intent)
                                result.success(true)
                            } catch (_: Exception) {
                                result.success(false)
                            }
                        } else {
                            result.success(true)
                        }
                    }
                    "startOverlayService" -> {
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(this)) {
                            try {
                                val args = call.arguments as? Map<*, *>
                                val resetFirstTrigger = args?.get("resetFirstTrigger") as? Boolean ?: false
                                if (resetFirstTrigger) {
                                    DhikrOverlayScheduler.resetForImmediateSession(this)
                                }
                                DhikrOverlayScheduler.scheduleNext(
                                    this,
                                    delayMsOverride = if (resetFirstTrigger) 12_000L else null,
                                )
                                val serviceIntent = Intent(this, DhikrOverlayService::class.java).apply {
                                    action = DhikrOverlayService.ACTION_START
                                    putExtra(DhikrOverlayService.EXTRA_KICKOFF_FAST, resetFirstTrigger)
                                }
                                try {
                                    startService(serviceIntent)
                                } catch (_: Exception) {
                                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                        startForegroundService(serviceIntent)
                                    }
                                }
                                result.success(true)
                            } catch (_: Exception) {
                                result.success(false)
                            }
                        } else result.success(false)
                    }
                    "showOverlayTest" -> {
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(this)) {
                            try {
                                val args = call.arguments as? Map<*, *>
                                val label = args?.get("label") as? String
                                val text = args?.get("text") as? String
                                val meaning = args?.get("meaning") as? String
                                val intent = Intent(this, DhikrOverlayService::class.java).apply {
                                    action = DhikrOverlayService.ACTION_SHOW_NOW
                                    putExtra(DhikrOverlayService.EXTRA_LABEL, label)
                                    putExtra(DhikrOverlayService.EXTRA_TEXT, text)
                                    putExtra(DhikrOverlayService.EXTRA_MEANING, meaning)
                                    (args?.get("colorTheme") as? String)?.let {
                                        putExtra(DhikrOverlayStyleResolver.EXTRA_COLOR_THEME, it)
                                    }
                                    (args?.get("fontSize") as? String)?.let {
                                        putExtra(DhikrOverlayStyleResolver.EXTRA_FONT_SIZE, it)
                                    }
                                    (args?.get("fontFamily") as? String)?.let {
                                        putExtra(DhikrOverlayStyleResolver.EXTRA_FONT_FAMILY, it)
                                    }
                                    (args?.get("cardWidth") as? String)?.let {
                                        putExtra(DhikrOverlayStyleResolver.EXTRA_CARD_WIDTH, it)
                                    }
                                    (args?.get("opacityPct") as? Number)?.toInt()?.let {
                                        putExtra(DhikrOverlayStyleResolver.EXTRA_OPACITY_PCT, it)
                                    }
                                    (args?.get("position") as? String)?.let {
                                        putExtra(DhikrOverlayStyleResolver.EXTRA_POSITION, it)
                                    }
                                    (args?.get("durationSec") as? Number)?.toInt()?.let {
                                        putExtra(DhikrOverlayStyleResolver.EXTRA_DURATION_SEC, it)
                                    }
                                    (args?.get("showCategory") as? Boolean)?.let {
                                        putExtra(DhikrOverlayStyleResolver.EXTRA_SHOW_CATEGORY, it)
                                    }
                                    (args?.get("showMeaning") as? Boolean)?.let {
                                        putExtra(DhikrOverlayStyleResolver.EXTRA_SHOW_MEANING, it)
                                    }
                                    (args?.get("centerText") as? Boolean)?.let {
                                        putExtra(DhikrOverlayStyleResolver.EXTRA_CENTER_TEXT, it)
                                    }
                                    (args?.get("showProgress") as? Boolean)?.let {
                                        putExtra(DhikrOverlayStyleResolver.EXTRA_SHOW_PROGRESS, it)
                                    }
                                }
                                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                    startForegroundService(intent)
                                } else {
                                    startService(intent)
                                }
                                result.success(true)
                            } catch (_: Exception) {
                                result.success(false)
                            }
                        } else result.success(false)
                    }
                    "stopOverlayService" -> {
                        try {
                            DhikrOverlayScheduler.cancel(this)
                            stopService(Intent(this, DhikrOverlayService::class.java))
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
