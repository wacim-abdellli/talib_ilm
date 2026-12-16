package com.talibilm.app

import android.content.Context
import android.hardware.GeomagneticField
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.hardware.display.DisplayManager
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.view.Display
import android.view.Surface
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlin.math.abs
import kotlin.math.acos
import kotlin.math.sqrt

/**
 * Null-safe, drift-guarded native Android compass & geomagnetic provider.
 *
 * Replaces fragile third-party rotation-vector-only logic with:
 * - Safe DisplayManager & SensorManager access (zero NPEs on foldable/headless devices)
 * - Dedicated magnetometer calibration tracking (never polluted by accelerometer status)
 * - 3D low-pass vector filtering + SensorManager.getRotationMatrix backup
 * - Gyro-drift watchdog that falls back to geomagnetic+accel if rotation vector diverges > 25 deg
 * - Live magnetic field strength |B| (microteslas) & tilt/pitch/roll angles
 * - Android GeomagneticField true-north declination lookup
 */
class NativeCompassHandler(context: Context) :
    EventChannel.StreamHandler,
    MethodChannel.MethodCallHandler,
    SensorEventListener {

    private val appContext = context.applicationContext
    private val mainHandler = Handler(Looper.getMainLooper())

    private val sensorManager: SensorManager? =
        appContext.getSystemService(Context.SENSOR_SERVICE) as? SensorManager
    private val displayManager: DisplayManager? =
        appContext.getSystemService(Context.DISPLAY_SERVICE) as? DisplayManager

    private val rotationVectorSensor: Sensor? =
        sensorManager?.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
    private val accelSensor: Sensor? =
        sensorManager?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
    private val magSensor: Sensor? =
        sensorManager?.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)

    private var eventSink: EventChannel.EventSink? = null
    private var isRegistered = false

    private val filteredAccel = FloatArray(3)
    private val filteredMag = FloatArray(3)
    private var rotationVector = FloatArray(4)
    private var hasAccel = false
    private var hasMag = false
    private var hasRv = false
    private var lastRvTimeMs = 0L
    private var smoothedFieldUt = 0.0

    private var magAccuracyStatus = SensorManager.SENSOR_STATUS_ACCURACY_MEDIUM
    private var hasMagAccuracyEvent = false
    private var rvAccuracyStatus = SensorManager.SENSOR_STATUS_ACCURACY_MEDIUM

    private val rvRotMatrix = FloatArray(9)
    private val magRotMatrix = FloatArray(9)
    private val adjustedMatrix = FloatArray(9)
    private val orientationAngles = FloatArray(3)

    private var nextEmitTimeMs = 0L
    private var divergenceStartMs = 0L
    private var rotationVectorBroken = false
    private var isUprightRv = false
    private var isUprightMag = false

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method == "getGeomagneticInfo") {
            val lat = call.argument<Number>("lat")?.toDouble()
            val lon = call.argument<Number>("lon")?.toDouble()
            if (lat == null || lon == null || !lat.isFinite() || !lon.isFinite()) {
                result.error("INVALID_ARGS", "lat and lon required", null)
                return
            }
            try {
                val field = GeomagneticField(
                    lat.toFloat(),
                    lon.toFloat(),
                    0f,
                    System.currentTimeMillis(),
                )
                result.success(
                    mapOf(
                        "declinationDeg" to field.declination.toDouble(),
                        // GeomagneticField.fieldStrength is in nanoteslas (nT); 1000 nT = 1 uT
                        "fieldStrengthUt" to (field.fieldStrength.toDouble() / 1000.0),
                    ),
                )
            } catch (e: Exception) {
                result.error("GEOMAG_FAILED", e.message, null)
            }
        } else {
            result.notImplemented()
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        unregisterSensors()
        resetState()
        eventSink = events

        val sm = sensorManager
        if (sm == null || (magSensor == null && rotationVectorSensor == null)) {
            emitSafe(mapOf("available" to false))
            return
        }

        try {
            var anyRegistered = false
            rotationVectorSensor?.let {
                sm.registerListener(this, it, SENSOR_DELAY_MICROS)
                anyRegistered = true
            }
            accelSensor?.let {
                sm.registerListener(this, it, SENSOR_DELAY_MICROS)
            }
            magSensor?.let {
                sm.registerListener(this, it, SENSOR_DELAY_MICROS)
                anyRegistered = true
            }
            isRegistered = anyRegistered
            if (!anyRegistered) {
                emitSafe(mapOf("available" to false))
            }
        } catch (_: Exception) {
            emitSafe(mapOf("available" to false))
        }
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
        unregisterSensors()
    }

    fun dispose() {
        eventSink = null
        unregisterSensors()
    }

    private fun unregisterSensors() {
        if (!isRegistered) return
        try {
            sensorManager?.unregisterListener(this)
        } catch (_: Exception) {}
        isRegistered = false
    }

    private fun resetState() {
        hasAccel = false
        hasMag = false
        hasRv = false
        lastRvTimeMs = 0L
        smoothedFieldUt = 0.0
        hasMagAccuracyEvent = false
        magAccuracyStatus = SensorManager.SENSOR_STATUS_ACCURACY_MEDIUM
        rvAccuracyStatus = SensorManager.SENSOR_STATUS_ACCURACY_MEDIUM
        nextEmitTimeMs = 0L
        divergenceStartMs = 0L
        rotationVectorBroken = false
        isUprightRv = false
        isUprightMag = false
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {
        when (sensor?.type) {
            Sensor.TYPE_MAGNETIC_FIELD -> {
                magAccuracyStatus = accuracy
                hasMagAccuracyEvent = true
            }
            Sensor.TYPE_ROTATION_VECTOR -> {
                rvAccuracyStatus = accuracy
            }
        }
    }

    override fun onSensorChanged(event: SensorEvent?) {
        val ev = event ?: return
        val values = ev.values ?: return
        when (ev.sensor?.type) {
            Sensor.TYPE_ROTATION_VECTOR -> {
                if (values.size >= 3) {
                    val copyLen = minOf(values.size, 4)
                    if (rotationVector.size != copyLen) {
                        rotationVector = FloatArray(copyLen)
                    }
                    System.arraycopy(values, 0, rotationVector, 0, copyLen)
                    hasRv = true
                    lastRvTimeMs = SystemClock.elapsedRealtime()
                    computeAndEmit()
                }
            }
            Sensor.TYPE_ACCELEROMETER -> {
                if (values.size >= 3) {
                    if (!hasAccel) {
                        System.arraycopy(values, 0, filteredAccel, 0, 3)
                        hasAccel = true
                    } else {
                        for (i in 0..2) {
                            filteredAccel[i] += ACCEL_ALPHA * (values[i] - filteredAccel[i])
                        }
                    }
                    computeAndEmit()
                }
            }
            Sensor.TYPE_MAGNETIC_FIELD -> {
                if (values.size >= 3) {
                    val bx = values[0].toDouble()
                    val by = values[1].toDouble()
                    val bz = values[2].toDouble()
                    val rawFieldUt = sqrt(bx * bx + by * by + bz * bz)
                    if (rawFieldUt.isFinite()) {
                        smoothedFieldUt = if (smoothedFieldUt <= 0.0) {
                            rawFieldUt
                        } else {
                            smoothedFieldUt + 0.35 * (rawFieldUt - smoothedFieldUt)
                        }
                    }
                    if (!hasMag) {
                        System.arraycopy(values, 0, filteredMag, 0, 3)
                        hasMag = true
                    } else {
                        for (i in 0..2) {
                            filteredMag[i] += MAG_ALPHA * (values[i] - filteredMag[i])
                        }
                    }
                    computeAndEmit()
                }
            }
        }
    }

    private fun computeAndEmit() {
        if (eventSink == null) return
        val now = SystemClock.elapsedRealtime()
        if (now < nextEmitTimeMs) return

        val displayRot = safeDisplayRotation()

        var magSample: OrientationSample? = null
        if (hasAccel && hasMag &&
            SensorManager.getRotationMatrix(magRotMatrix, null, filteredAccel, filteredMag)
        ) {
            val res = extractOrientation(magRotMatrix, displayRot, isUprightMag)
            magSample = res?.first
            if (res != null) isUprightMag = res.second
        }

        var rvSample: OrientationSample? = null
        if (hasRv && (now - lastRvTimeMs) < 900L) {
            try {
                SensorManager.getRotationMatrixFromVector(rvRotMatrix, rotationVector)
                val res = extractOrientation(rvRotMatrix, displayRot, isUprightRv)
                rvSample = res?.first
                if (res != null) isUprightRv = res.second
            } catch (_: Exception) {
                hasRv = false
            }
        }

        if (rvSample != null && magSample != null) {
            val fieldHealthy = smoothedFieldUt in 18.0..80.0
            if (magSample.tiltDeg < 45.0 && fieldHealthy) {
                val diff = angularDiffDeg(rvSample.azimuthDeg, magSample.azimuthDeg)
                if (diff > 25.0) {
                    if (divergenceStartMs == 0L) {
                        divergenceStartMs = now
                    } else if ((now - divergenceStartMs) > 1500L) {
                        rotationVectorBroken = true
                    }
                } else {
                    divergenceStartMs = 0L
                }
            } else {
                divergenceStartMs = 0L
            }
        }

        val chosen: OrientationSample
        val source: String
        if (rvSample != null && !rotationVectorBroken) {
            chosen = rvSample
            source = "rotation_vector"
        } else if (magSample != null) {
            chosen = magSample
            source = "geomagnetic_accel_mag"
        } else if (rvSample != null) {
            chosen = rvSample
            source = "rotation_vector"
        } else {
            return
        }

        val effectiveAccuracy = when {
            hasMagAccuracyEvent -> magAccuracyStatus
            magSensor != null -> magAccuracyStatus
            else -> rvAccuracyStatus
        }

        val accuracyDeg = when (effectiveAccuracy) {
            SensorManager.SENSOR_STATUS_ACCURACY_HIGH -> 15.0
            SensorManager.SENSOR_STATUS_ACCURACY_MEDIUM -> 30.0
            SensorManager.SENSOR_STATUS_ACCURACY_LOW -> 45.0
            else -> -1.0
        }

        nextEmitTimeMs = now + EMIT_INTERVAL_MS

        emitSafe(
            mapOf(
                "available" to true,
                "magneticHeading" to chosen.azimuthDeg,
                "isTrueNorth" to false,
                "accuracyDeg" to accuracyDeg,
                "fieldStrengthUt" to if (hasMag) smoothedFieldUt else null,
                "pitchDeg" to (magSample?.pitchDeg ?: chosen.pitchDeg),
                "rollDeg" to (magSample?.rollDeg ?: chosen.rollDeg),
                "tiltDeg" to (magSample?.tiltDeg ?: chosen.tiltDeg),
                "source" to source,
            ),
        )
    }

    @Suppress("DEPRECATION")
    private fun safeDisplayRotation(): Int {
        return try {
            displayManager?.getDisplay(Display.DEFAULT_DISPLAY)?.rotation ?: Surface.ROTATION_0
        } catch (_: Exception) {
            Surface.ROTATION_0
        }
    }

    @Suppress("SuspiciousNameCombination")
    private fun extractOrientation(
        rotMatrix: FloatArray,
        displayRot: Int,
        wasUpright: Boolean,
    ): Pair<OrientationSample, Boolean>? {
        var worldAxisX: Int
        var worldAxisY: Int
        when (displayRot) {
            Surface.ROTATION_90 -> {
                worldAxisX = SensorManager.AXIS_Y
                worldAxisY = SensorManager.AXIS_MINUS_X
            }
            Surface.ROTATION_180 -> {
                worldAxisX = SensorManager.AXIS_MINUS_X
                worldAxisY = SensorManager.AXIS_MINUS_Y
            }
            Surface.ROTATION_270 -> {
                worldAxisX = SensorManager.AXIS_MINUS_Y
                worldAxisY = SensorManager.AXIS_X
            }
            else -> {
                worldAxisX = SensorManager.AXIS_X
                worldAxisY = SensorManager.AXIS_Y
            }
        }

        if (!SensorManager.remapCoordinateSystem(rotMatrix, worldAxisX, worldAxisY, adjustedMatrix)) {
            return null
        }
        SensorManager.getOrientation(adjustedMatrix, orientationAngles)

        val rawPitchRad = orientationAngles[1].toDouble()
        val rawRollRad = orientationAngles[2].toDouble()
        if (!orientationAngles[0].isFinite() || !rawPitchRad.isFinite() || !rawRollRad.isFinite()) {
            return null
        }

        // Hysteresis prevents rapid flipping right around 68 degrees upright tilt
        val uprightThresholdDeg = if (wasUpright) 62.0 else 70.0
        val isUpright = rawPitchRad < -Math.toRadians(uprightThresholdDeg)
        if (isUpright) {
            // Device held upright viewing the screen: keep screen-right worldAxisX
            // and point forward horizon out the back camera (AXIS_MINUS_Z).
            worldAxisY = SensorManager.AXIS_MINUS_Z
            if (SensorManager.remapCoordinateSystem(rotMatrix, worldAxisX, worldAxisY, adjustedMatrix)) {
                SensorManager.getOrientation(adjustedMatrix, orientationAngles)
            }
        }

        val rawAzimuthDeg = Math.toDegrees(orientationAngles[0].toDouble())
        val azimuthDeg = ((rawAzimuthDeg % 360.0) + 360.0) % 360.0
        val pitchDeg = Math.toDegrees(-rawPitchRad)
        val rollDeg = Math.toDegrees(rawRollRad)

        // Compute tilt from horizontal using gravity z-component in rotMatrix[8]
        val cosTilt = rotMatrix[8].toDouble().coerceIn(-1.0, 1.0)
        val tiltDeg = Math.toDegrees(acos(abs(cosTilt)))

        if (!azimuthDeg.isFinite()) return null

        return Pair(
            OrientationSample(
                azimuthDeg = azimuthDeg,
                pitchDeg = pitchDeg,
                rollDeg = rollDeg,
                tiltDeg = tiltDeg,
            ),
            isUpright,
        )
    }

    private fun angularDiffDeg(a: Double, b: Double): Double {
        var diff = abs((a - b) % 360.0)
        if (diff > 180.0) diff = 360.0 - diff
        return diff
    }

    private fun emitSafe(payload: Map<String, Any?>) {
        val sink = eventSink ?: return
        mainHandler.post {
            try {
                if (eventSink === sink) {
                    sink.success(payload)
                }
            } catch (_: Exception) {}
        }
    }

    private data class OrientationSample(
        val azimuthDeg: Double,
        val pitchDeg: Double,
        val rollDeg: Double,
        val tiltDeg: Double,
    )

    companion object {
        private const val SENSOR_DELAY_MICROS = 25 * 1000 // ~40 Hz
        private const val EMIT_INTERVAL_MS = 32L // ~31 fps
        private const val ACCEL_ALPHA = 0.20f
        private const val MAG_ALPHA = 0.28f
    }
}
