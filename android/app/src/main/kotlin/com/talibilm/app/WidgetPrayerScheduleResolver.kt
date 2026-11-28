package com.talibilm.app

import android.content.Context
import android.content.SharedPreferences
import android.content.res.Configuration
import android.os.Build
import org.json.JSONObject
import java.util.Calendar
import java.util.Locale
import java.util.TimeZone
import kotlin.math.abs
import kotlin.math.acos
import kotlin.math.asin
import kotlin.math.atan
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.round
import kotlin.math.sin
import kotlin.math.tan

/**
 * Resolves 24-hour & multi-day prayer schedules, Arabic Hijri dates, regional
 * calculation parameters, and dark/light theme preferences for native Android widgets.
 */
internal object WidgetPrayerScheduleResolver {

    data class ResolvedSchedule(
        val fajrMs: Long,
        val dhuhrMs: Long,
        val asrMs: Long,
        val maghribMs: Long,
        val ishaMs: Long,
        val tomorrowFajrMs: Long,
        val scheduleValidForToday: Boolean,
        val isFridayOverride: Boolean?,
        val dayHijriOverride: String?
    )

    private val latinLettersRegex = Regex("[A-Za-z]")

    private val hijriMonthsAr = arrayOf(
        "محرم", "صفر", "ربيع الأول", "ربيع الآخر",
        "جمادى الأولى", "جمادى الآخرة", "رجب", "شعبان",
        "رمضان", "شوال", "ذو القعدة", "ذو الحجة"
    )

    fun loadJsonPayload(prefs: SharedPreferences): JSONObject? {
        val raw = getSafeString(prefs, "prayer_data_json", "")
        if (raw.isEmpty()) return null
        return try {
            JSONObject(raw)
        } catch (_: Exception) {
            null
        }
    }

    fun resolveSchedule(prefs: SharedPreferences, json: JSONObject?, nowMs: Long): ResolvedSchedule {
        val cal = Calendar.getInstance().apply { timeInMillis = nowMs }
        val todayKey = dateKey(cal)
        val tomorrowCal = Calendar.getInstance().apply {
            timeInMillis = nowMs
            add(Calendar.DAY_OF_YEAR, 1)
        }
        val tomorrowKey = dateKey(tomorrowCal)

        val scheduleDays = json?.optJSONObject("schedule_days")
        val todayEntry = scheduleDays?.optJSONObject(todayKey)
        val tomorrowEntry = scheduleDays?.optJSONObject(tomorrowKey)

        var fajrMs = todayEntry?.optLong("fajr_epoch_ms", 0L)?.takeIf { it > 0L }
            ?: getSafeLong(prefs, json, "prayer_fajr_epoch_ms", "fajr", 0L)
        var dhuhrMs = todayEntry?.optLong("dhuhr_epoch_ms", 0L)?.takeIf { it > 0L }
            ?: getSafeLong(prefs, json, "prayer_dhuhr_epoch_ms", "dhuhr", 0L)
        var asrMs = todayEntry?.optLong("asr_epoch_ms", 0L)?.takeIf { it > 0L }
            ?: getSafeLong(prefs, json, "prayer_asr_epoch_ms", "asr", 0L)
        var maghribMs = todayEntry?.optLong("maghrib_epoch_ms", 0L)?.takeIf { it > 0L }
            ?: getSafeLong(prefs, json, "prayer_maghrib_epoch_ms", "maghrib", 0L)
        var ishaMs = todayEntry?.optLong("isha_epoch_ms", 0L)?.takeIf { it > 0L }
            ?: getSafeLong(prefs, json, "prayer_isha_epoch_ms", "isha", 0L)
        var tomorrowFajrMs = tomorrowEntry?.optLong("fajr_epoch_ms", 0L)?.takeIf { it > 0L }
            ?: getSafeLong(prefs, json, "prayer_tomorrow_fajr_epoch_ms", null, 0L)

        val dayHijriOverride = todayEntry?.optString("hijri", "")?.takeIf {
            it.isNotEmpty() && !latinLettersRegex.containsMatchIn(it)
        }
        val isFridayOverride = if (todayEntry != null && todayEntry.has("is_friday")) {
            todayEntry.optBoolean("is_friday")
        } else {
            null
        }

        val scheduleValidForToday = isScheduleSaneAndValidForToday(
            now = nowMs,
            fajrMs = fajrMs,
            dhuhrMs = dhuhrMs,
            asrMs = asrMs,
            maghribMs = maghribMs,
            ishaMs = ishaMs
        )

        if (!scheduleValidForToday) {
            val tzOffsetHours = TimeZone.getDefault().getOffset(nowMs) / 3_600_000.0
            val coords = resolveCoordinates(prefs, json, tzOffsetHours)
            val countryCode = getSafeString(prefs, "country_code", "").ifEmpty {
                json?.optString("country_code", "") ?: ""
            }.uppercase(Locale.US)
            val calcMethod = getSafeString(prefs, "calculation_method", "").ifEmpty {
                json?.optString("calculation_method", "") ?: ""
            }.lowercase(Locale.US)
            val madhab = getSafeString(prefs, "madhab", "").ifEmpty {
                json?.optString("madhab", "") ?: ""
            }.lowercase(Locale.US)
            val city = getSafeString(prefs, "location_city", "").ifEmpty {
                json?.optString("city", "") ?: ""
            }
            val isTunisia = calcMethod == "tunisia" ||
                countryCode == "TN" ||
                city.contains("تونس") ||
                city.contains("صفاقس")
            val isHanafi = madhab == "hanafi"

            val todayCalc = calculateSolarPrayers(
                dateMs = nowMs,
                latitude = coords.first,
                longitude = coords.second,
                timezoneOffsetHours = tzOffsetHours,
                isTunisia = isTunisia,
                isHanafi = isHanafi,
                countryCode = countryCode
            )
            val tomorrowCalc = calculateSolarPrayers(
                dateMs = nowMs + 86_400_000L,
                latitude = coords.first,
                longitude = coords.second,
                timezoneOffsetHours = tzOffsetHours,
                isTunisia = isTunisia,
                isHanafi = isHanafi,
                countryCode = countryCode
            )

            fajrMs = todayCalc["fajr"] ?: fajrMs
            dhuhrMs = todayCalc["dhuhr"] ?: dhuhrMs
            asrMs = todayCalc["asr"] ?: asrMs
            maghribMs = todayCalc["maghrib"] ?: maghribMs
            ishaMs = todayCalc["isha"] ?: ishaMs
            tomorrowFajrMs = tomorrowCalc["fajr"] ?: (fajrMs + 86_400_000L)
        } else if (tomorrowFajrMs <= 0L || tomorrowFajrMs <= ishaMs) {
            tomorrowFajrMs = fajrMs + 86_400_000L
        }

        return ResolvedSchedule(
            fajrMs = fajrMs,
            dhuhrMs = dhuhrMs,
            asrMs = asrMs,
            maghribMs = maghribMs,
            ishaMs = ishaMs,
            tomorrowFajrMs = tomorrowFajrMs,
            scheduleValidForToday = scheduleValidForToday,
            isFridayOverride = isFridayOverride,
            dayHijriOverride = dayHijriOverride
        )
    }

    fun resolveHijriDate(
        prefs: SharedPreferences,
        json: JSONObject?,
        nowMs: Long,
        scheduleValidForToday: Boolean,
        dayHijriOverride: String?
    ): String {
        if (!dayHijriOverride.isNullOrEmpty() && !latinLettersRegex.containsMatchIn(dayHijriOverride)) {
            return dayHijriOverride
        }
        if (scheduleValidForToday) {
            val saved = getSafeString(prefs, "hijri_date", "").ifEmpty {
                json?.optString("hijri", "") ?: ""
            }
            if (saved.isNotEmpty() &&
                saved != "طالب العلم" &&
                !latinLettersRegex.containsMatchIn(saved)
            ) {
                return saved
            }
        }

        // Autonomous ICU Umm al-Qura Hijri formatting (Android 7.0+ / API 24+)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            try {
                val uLocale = android.icu.util.ULocale("ar@calendar=islamic-umalqura")
                val cal = android.icu.util.Calendar.getInstance(uLocale)
                cal.timeInMillis = nowMs
                val day = cal.get(android.icu.util.Calendar.DAY_OF_MONTH)
                val month = cal.get(android.icu.util.Calendar.MONTH)
                val year = cal.get(android.icu.util.Calendar.YEAR)
                if (month in 0..11) {
                    return String.format(Locale.US, "%d %s %d هـ", day, hijriMonthsAr[month], year)
                }
            } catch (_: Throwable) {}
        }

        // Pure-Kotlin Kuwaiti / Tabular Islamic calendar fallback for Android 5/6 (API 21-23)
        return computeTabularHijriDate(nowMs)
    }

    private fun computeTabularHijriDate(nowMs: Long): String {
        val cal = Calendar.getInstance().apply { timeInMillis = nowMs }
        val gYear = cal.get(Calendar.YEAR)
        val gMonth = cal.get(Calendar.MONTH) + 1
        val gDay = cal.get(Calendar.DAY_OF_MONTH)

        var y = gYear
        var m = gMonth
        if (m < 3) {
            y -= 1
            m += 12
        }
        val a = y / 100
        var b = 2 - a + (a / 4)
        if (y < 1583) b = 0
        val jd = floor(365.25 * (y + 4716)).toLong() +
            floor(30.6001 * (m + 1)).toLong() +
            gDay + b - 1524L

        val iYearLen = 10631.0 / 30.0
        val epochAstro = 1948084L
        val shift1 = 8.01 / 60.0

        var z = (jd - epochAstro).toDouble()
        val cyc = floor(z / 10631.0).toLong()
        z -= 10631.0 * cyc
        val j = floor((z - shift1) / iYearLen).toLong()
        val iy = 30 * cyc + j
        z -= floor(j * iYearLen + shift1)
        var im = floor((z + 28.5001) / 29.5).toInt()
        if (im == 13) im = 12
        val id = (z - floor(29.5 * im - 29)).toInt().coerceIn(1, 30)
        val monthIdx = (im - 1).coerceIn(0, 11)
        return String.format(Locale.US, "%d %s %d هـ", id, hijriMonthsAr[monthIdx], iy)
    }

    fun resolveCityName(prefs: SharedPreferences, json: JSONObject?): String {
        val saved = getSafeString(prefs, "location_city", "").ifEmpty {
            json?.optString("city", "") ?: ""
        }
        if (saved.isNotEmpty() && saved != "الموقع الحالي") return saved
        val tzId = TimeZone.getDefault().id
        return when {
            tzId.contains("Algiers", ignoreCase = true) -> "الجزائر"
            tzId.contains("Tunis", ignoreCase = true) -> "تونس"
            tzId.contains("Casablanca", ignoreCase = true) -> "الدار البيضاء"
            tzId.contains("Cairo", ignoreCase = true) -> "القاهرة"
            tzId.contains("Riyadh", ignoreCase = true) -> "الرياض"
            tzId.contains("Dubai", ignoreCase = true) -> "دبي"
            tzId.contains("Kuwait", ignoreCase = true) -> "الكويت"
            tzId.contains("Qatar", ignoreCase = true) -> "الدوحة"
            tzId.contains("Amman", ignoreCase = true) -> "عمّان"
            tzId.contains("Baghdad", ignoreCase = true) -> "بغداد"
            tzId.contains("Istanbul", ignoreCase = true) -> "إسطنبول"
            tzId.contains("Jakarta", ignoreCase = true) -> "جاكرتا"
            tzId.contains("Kuala_Lumpur", ignoreCase = true) -> "كوالالمبور"
            tzId.contains("London", ignoreCase = true) -> "لندن"
            tzId.contains("Paris", ignoreCase = true) -> "باريس"
            else -> "مكة المكرمة"
        }
    }

    fun resolveIsDark(context: Context, prefs: SharedPreferences): Boolean {
        val isSystemDark = try {
            (context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK) ==
                Configuration.UI_MODE_NIGHT_YES
        } catch (_: Exception) {
            false
        }

        val mode = getSafeString(prefs, "prayer_widget_theme_mode", "auto")
        if (mode == "light") return false
        if (mode == "dark") return true

        try {
            prefs.edit().putBoolean("last_seen_system_night", isSystemDark).apply()
        } catch (_: Exception) {}

        val appTheme = getSafeString(prefs, "theme_mode", "system")
        return when (appTheme) {
            "light" -> false
            "dark" -> true
            else -> isSystemDark
        }
    }

    private fun isScheduleSaneAndValidForToday(
        now: Long,
        fajrMs: Long,
        dhuhrMs: Long,
        asrMs: Long,
        maghribMs: Long,
        ishaMs: Long
    ): Boolean {
        if (fajrMs <= 0L || dhuhrMs <= 0L || asrMs <= 0L || maghribMs <= 0L || ishaMs <= 0L) {
            return false
        }
        if (!isSameCalendarDay(fajrMs, now) || !isSameCalendarDay(dhuhrMs, now)) {
            return false
        }
        if (!(fajrMs < dhuhrMs && dhuhrMs < asrMs && asrMs < maghribMs && maghribMs < ishaMs)) {
            return false
        }
        val fajrHour = Calendar.getInstance().apply { timeInMillis = fajrMs }.get(Calendar.HOUR_OF_DAY)
        val dhuhrHour = Calendar.getInstance().apply { timeInMillis = dhuhrMs }.get(Calendar.HOUR_OF_DAY)
        return fajrHour in 2..8 && dhuhrHour in 10..15
    }

    private fun isSameCalendarDay(ms1: Long, ms2: Long): Boolean {
        val c1 = Calendar.getInstance().apply { timeInMillis = ms1 }
        val c2 = Calendar.getInstance().apply { timeInMillis = ms2 }
        return c1.get(Calendar.YEAR) == c2.get(Calendar.YEAR) &&
            c1.get(Calendar.DAY_OF_YEAR) == c2.get(Calendar.DAY_OF_YEAR)
    }

    private fun dateKey(cal: Calendar): String = String.format(
        Locale.US,
        "%04d-%02d-%02d",
        cal.get(Calendar.YEAR),
        cal.get(Calendar.MONTH) + 1,
        cal.get(Calendar.DAY_OF_MONTH)
    )

    private fun resolveCoordinates(
        prefs: SharedPreferences,
        json: JSONObject?,
        tzOffsetHours: Double
    ): Pair<Double, Double> {
        val lat = getSafeDouble(prefs, json, "location_latitude", "latitude")
        val lon = getSafeDouble(prefs, json, "location_longitude", "longitude")
        val isEmulatorMock = abs(lat - 37.422) < 0.05 && abs(lon - (-122.084)) < 0.05 &&
            (tzOffsetHours < -8.5 || tzOffsetHours > -6.5)

        if ((lat != 0.0 || lon != 0.0) && !isEmulatorMock) {
            return Pair(lat, lon)
        }
        val tzId = TimeZone.getDefault().id
        return when {
            tzId.contains("Algiers", ignoreCase = true) -> Pair(36.7538, 3.0588)
            tzId.contains("Tunis", ignoreCase = true) -> Pair(36.8065, 10.1815)
            tzId.contains("Casablanca", ignoreCase = true) -> Pair(33.5731, -7.5898)
            tzId.contains("Cairo", ignoreCase = true) -> Pair(30.0444, 31.2357)
            tzId.contains("Riyadh", ignoreCase = true) -> Pair(24.7136, 46.6753)
            tzId.contains("Dubai", ignoreCase = true) -> Pair(25.2048, 55.2708)
            tzId.contains("Kuwait", ignoreCase = true) -> Pair(29.3759, 47.9774)
            tzId.contains("Qatar", ignoreCase = true) -> Pair(25.2854, 51.5310)
            tzId.contains("Amman", ignoreCase = true) -> Pair(31.9454, 35.9284)
            tzId.contains("Baghdad", ignoreCase = true) -> Pair(33.3152, 44.3661)
            tzId.contains("Istanbul", ignoreCase = true) -> Pair(41.0082, 28.9784)
            tzId.contains("Jakarta", ignoreCase = true) -> Pair(-6.2088, 106.8456)
            tzId.contains("Kuala_Lumpur", ignoreCase = true) -> Pair(3.1390, 101.6869)
            tzId.contains("London", ignoreCase = true) -> Pair(51.5072, -0.1276)
            tzId.contains("Paris", ignoreCase = true) -> Pair(48.8566, 2.3522)
            else -> Pair(21.4225, 39.8262)
        }
    }

    /**
     * Autonomous country-aware Jean Meeus solar prayer calculator with high-latitude safeguard.
     */
    private fun calculateSolarPrayers(
        dateMs: Long,
        latitude: Double,
        longitude: Double,
        timezoneOffsetHours: Double,
        isTunisia: Boolean,
        isHanafi: Boolean,
        countryCode: String
    ): Map<String, Long> {
        val cal = Calendar.getInstance().apply { timeInMillis = dateMs }
        var y = cal.get(Calendar.YEAR).toDouble()
        var m = (cal.get(Calendar.MONTH) + 1).toDouble()
        val d = cal.get(Calendar.DAY_OF_MONTH).toDouble()

        if (m <= 2.0) {
            y -= 1.0
            m += 12.0
        }
        val a = floor(y / 100.0)
        val b = 2.0 - a + floor(a / 4.0)
        val jd = floor(365.25 * (y + 4716.0)) + floor(30.6001 * (m + 1.0)) + d + b - 1524.5

        val t = (jd - 2451545.0) / 36525.0
        val l0 = (280.46646 + 36000.76983 * t) % 360.0
        val mSun = (357.52911 + 35999.05029 * t) % 360.0
        val mRad = Math.toRadians(mSun)
        val c = (1.914602 - 0.004817 * t) * sin(mRad) +
            0.019993 * sin(2.0 * mRad) +
            0.000289 * sin(3.0 * mRad)
        val trueLong = l0 + c
        val lambdaRad = Math.toRadians(trueLong)

        val eps = Math.toRadians(23.439291 - 0.0130042 * t)
        val declination = asin(sin(eps) * sin(lambdaRad))

        val yTan = tan(eps / 2.0) * tan(eps / 2.0)
        val eotMinutes = 4.0 * Math.toDegrees(
            yTan * sin(2.0 * lambdaRad) -
                2.0 * 0.016708634 * sin(mRad) +
                4.0 * 0.016708634 * yTan * sin(mRad) * cos(2.0 * lambdaRad) -
                0.5 * yTan * yTan * sin(4.0 * lambdaRad) -
                1.25 * 0.016708634 * 0.016708634 * sin(2.0 * mRad)
        )

        val effectiveTz = if (abs(timezoneOffsetHours - (longitude / 15.0)) > 2.5) {
            if (abs(latitude - 21.4) < 1.0 && abs(longitude - 39.8) < 1.0) 3.0 else round(longitude / 15.0)
        } else {
            timezoneOffsetHours
        }

        val solarNoonHours = 12.0 + effectiveTz - (longitude / 15.0) - (eotMinutes / 60.0)
        val latRad = Math.toRadians(latitude)

        data class MethodParams(
            val fajrAngle: Double,
            val ishaAngle: Double,
            val ishaIntervalMin: Double?,
            val dhuhrAdj: Double,
            val asrAdj: Double,
            val maghribAdj: Double,
            val ishaAdj: Double
        )

        val params = when {
            isTunisia -> MethodParams(-18.0, -18.0, null, 6.0, 1.0, 3.0, 1.0)
            countryCode in setOf("SA", "YE") -> MethodParams(-18.5, -18.5, 90.0, 0.0, 0.0, 0.0, 0.0)
            countryCode in setOf("EG", "SD", "LY", "SY", "LB", "JO", "PS") ->
                MethodParams(-19.5, -17.5, null, 1.0, 0.0, 0.0, 0.0)
            countryCode == "AE" -> MethodParams(-18.2, -18.2, null, 3.0, 3.0, 3.0, 0.0)
            countryCode == "QA" -> MethodParams(-18.0, -18.0, 90.0, 0.0, 0.0, 0.0, 0.0)
            countryCode == "KW" -> MethodParams(-18.0, -17.5, null, 0.0, 0.0, 0.0, 0.0)
            countryCode == "TR" -> MethodParams(-18.0, -17.0, null, 5.0, 4.0, 7.0, 0.0)
            countryCode in setOf("US", "CA") -> MethodParams(-15.0, -15.0, null, 1.0, 0.0, 0.0, 0.0)
            countryCode in setOf("PK", "IN", "BD", "AF") -> MethodParams(-18.0, -18.0, null, 1.0, 0.0, 0.0, 0.0)
            countryCode in setOf("SG", "MY", "ID") -> MethodParams(-20.0, -18.0, null, 1.0, 0.0, 0.0, 0.0)
            else -> MethodParams(-18.0, -17.0, null, 1.0, 0.0, 0.0, 0.0)
        }

        fun hourAngle(altitudeDeg: Double): Double? {
            val altRad = Math.toRadians(altitudeDeg)
            val cosH = (sin(altRad) - sin(latRad) * sin(declination)) / (cos(latRad) * cos(declination))
            if (cosH < -1.0 || cosH > 1.0) return null
            return Math.toDegrees(acos(cosH))
        }

        fun msFromHours(hours: Double): Long {
            var adj = hours % 24.0
            if (adj < 0) adj += 24.0
            val h = floor(adj).toInt()
            val mFloat = (adj - h) * 60.0
            val min = floor(mFloat).toInt()
            val sec = floor((mFloat - min) * 60.0).toInt()
            val cObj = Calendar.getInstance().apply {
                timeInMillis = dateMs
                set(Calendar.HOUR_OF_DAY, h)
                set(Calendar.MINUTE, min)
                set(Calendar.SECOND, sec)
                set(Calendar.MILLISECOND, 0)
            }
            return cObj.timeInMillis
        }

        val hSunrise = hourAngle(-0.8333) ?: 90.0
        val sunriseHours = solarNoonHours - (hSunrise / 15.0)
        val sunsetHours = solarNoonHours + (hSunrise / 15.0)
        val nightDurationHours = (24.0 - sunsetHours) + sunriseHours

        val rawFajr = hourAngle(params.fajrAngle)?.let { solarNoonHours - (it / 15.0) }
        val safeFajrHours = if (rawFajr != null && rawFajr >= 2.0 && sunriseHours - rawFajr <= nightDurationHours * 0.5) {
            rawFajr
        } else {
            sunriseHours - (nightDurationHours / 7.0)
        }

        val shadowFactor = if (isHanafi) 2.0 else 1.0
        val asrAltDeg = Math.toDegrees(atan(1.0 / (shadowFactor + tan(abs(latRad - declination)))))
        val hAsr = hourAngle(asrAltDeg) ?: 45.0

        val dhuhrHours = solarNoonHours + (params.dhuhrAdj / 60.0)
        val asrHours = solarNoonHours + (hAsr / 15.0) + (params.asrAdj / 60.0)
        val maghribHours = sunsetHours + (params.maghribAdj / 60.0)

        val ishaHours = if (params.ishaIntervalMin != null) {
            maghribHours + (params.ishaIntervalMin / 60.0)
        } else {
            val rawIsha = hourAngle(params.ishaAngle)?.let { solarNoonHours + (it / 15.0) + (params.ishaAdj / 60.0) }
            if (rawIsha != null && rawIsha <= 23.8 && rawIsha - maghribHours <= nightDurationHours * 0.5) {
                rawIsha
            } else {
                maghribHours + (nightDurationHours / 7.0)
            }
        }

        return mapOf(
            "fajr" to msFromHours(safeFajrHours),
            "dhuhr" to msFromHours(dhuhrHours),
            "asr" to msFromHours(asrHours),
            "maghrib" to msFromHours(maghribHours),
            "isha" to msFromHours(ishaHours)
        )
    }

    fun getSafeLong(
        prefs: SharedPreferences,
        json: JSONObject?,
        key: String,
        prayerSlug: String?,
        defaultVal: Long
    ): Long {
        val keys = listOf(key, "flutter.$key")
        for (k in keys) {
            if (prefs.contains(k)) {
                try {
                    val v = prefs.getLong(k, defaultVal)
                    if (v > 0L) return v
                } catch (_: ClassCastException) {
                    try {
                        val v = prefs.getInt(k, defaultVal.toInt()).toLong()
                        if (v > 0L) return v
                    } catch (_: Exception) {}
                }
            }
        }
        if (json != null) {
            if (prayerSlug != null) {
                val pObj = json.optJSONObject("prayers")?.optJSONObject(prayerSlug)
                val v = pObj?.optLong("epoch_ms", 0L) ?: 0L
                if (v > 0L) return v
            }
            val direct = json.optLong(key, 0L)
            if (direct > 0L) return direct
        }
        return defaultVal
    }

    fun getSafeDouble(
        prefs: SharedPreferences,
        json: JSONObject?,
        key: String,
        jsonKey: String
    ): Double {
        val keys = listOf(key, "flutter.$key")
        for (k in keys) {
            if (prefs.contains(k)) {
                try {
                    val raw = prefs.all[k]
                    if (raw is Double && !raw.isNaN() && raw != 0.0) return raw
                    if (raw is Float && !raw.isNaN() && raw != 0f) return raw.toDouble()
                    if (raw is Long && raw != 0L) {
                        val bitsDouble = Double.fromBits(raw)
                        if (!bitsDouble.isNaN() && abs(bitsDouble) <= 180.0 && bitsDouble != 0.0) {
                            return bitsDouble
                        }
                    }
                    val str = raw?.toString() ?: ""
                    val cleaned = str.replace("VGhpcyBpcyB0aGUgcHJlZml4IGZvciBEb3VibGUu", "")
                    val parsed = cleaned.toDoubleOrNull()
                    if (parsed != null && !parsed.isNaN() && parsed != 0.0 && abs(parsed) <= 180.0) {
                        return parsed
                    }
                } catch (_: Exception) {}
            }
        }
        if (json != null && json.has(jsonKey)) {
            val d = json.optDouble(jsonKey, 0.0)
            if (!d.isNaN() && d != 0.0) return d
        }
        return 0.0
    }

    fun getSafeInt(prefs: SharedPreferences, key: String, defaultVal: Int): Int {
        val keys = listOf(key, "flutter.$key")
        for (k in keys) {
            if (prefs.contains(k)) {
                try {
                    return prefs.getInt(k, defaultVal)
                } catch (_: ClassCastException) {
                    try {
                        return prefs.getLong(k, defaultVal.toLong()).toInt()
                    } catch (_: Exception) {}
                }
            }
        }
        return defaultVal
    }

    fun getSafeString(prefs: SharedPreferences, key: String, defaultVal: String): String {
        val keys = listOf(key, "flutter.$key")
        for (k in keys) {
            if (prefs.contains(k)) {
                try {
                    val s = prefs.getString(k, defaultVal)
                    if (s != null) return s
                } catch (_: Exception) {}
            }
        }
        return defaultVal
    }
}
