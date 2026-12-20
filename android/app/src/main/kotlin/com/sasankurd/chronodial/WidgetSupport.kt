package com.sasankurd.chronodial

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.os.Build
import android.widget.RemoteViews
import java.io.File
import java.util.Calendar

/** Settings the Flutter app writes for the home screen widgets. */
object WidgetPrefs {
    private const val FILE = "chronodial_widgets"
    const val KEY_NUMERALS = "numerals"   // "latin" | "arabic"
    const val KEY_CALENDAR = "calendar"   // "gregorian" | "hijri"

    private fun prefs(c: Context) = c.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    fun arabicDigits(c: Context) = prefs(c).getString(KEY_NUMERALS, "latin") == "arabic"
    fun hijri(c: Context) = prefs(c).getString(KEY_CALENDAR, "gregorian") == "hijri"

    fun save(c: Context, numerals: String?, calendar: String?) {
        prefs(c).edit().apply {
            if (numerals != null) putString(KEY_NUMERALS, numerals)
            if (calendar != null) putString(KEY_CALENDAR, calendar)
        }.apply()
    }

    fun photoFile(c: Context) = File(c.filesDir, "widget_photo.jpg")

    /** Copies and downsizes the chosen photo so the widget stays within memory limits. */
    fun savePhoto(c: Context, sourcePath: String): Boolean {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(sourcePath, bounds)
        if (bounds.outWidth <= 0) return false
        var sample = 1
        while (bounds.outWidth / sample > 1600 || bounds.outHeight / sample > 1600) sample *= 2
        val bmp = BitmapFactory.decodeFile(sourcePath, BitmapFactory.Options().apply { inSampleSize = sample })
            ?: return false
        val scale = minOf(1f, 900f / maxOf(bmp.width, bmp.height))
        val out = if (scale < 1f) Bitmap.createScaledBitmap(bmp, (bmp.width * scale).toInt(), (bmp.height * scale).toInt(), true) else bmp
        photoFile(c).outputStream().use { out.compress(Bitmap.CompressFormat.JPEG, 88, it) }
        return true
    }

    fun loadPhoto(c: Context): Bitmap? {
        val f = photoFile(c)
        return if (f.exists()) BitmapFactory.decodeFile(f.path) else null
    }
}

/** Gregorian / Hijri (Umm al-Qura) dates with Western or Eastern Arabic digits. */
object DateText {
    private const val EAST = "٠١٢٣٤٥٦٧٨٩"
    private val enMonths = listOf("January", "February", "March", "April", "May", "June", "July",
        "August", "September", "October", "November", "December")
    // Month names as used in Iraq and the Levant.
    private val arMonths = listOf("كانون الثاني", "شباط", "آذار", "نيسان", "أيار", "حزيران", "تموز",
        "آب", "أيلول", "تشرين الأول", "تشرين الثاني", "كانون الأول")
    private val hijriEn = listOf("Muharram", "Safar", "Rabi' al-Awwal", "Rabi' al-Thani", "Jumada al-Ula",
        "Jumada al-Akhirah", "Rajab", "Sha'ban", "Ramadan", "Shawwal", "Dhu al-Qi'dah", "Dhu al-Hijjah")
    private val hijriEnShort = listOf("MUH", "SAF", "RAB I", "RAB II", "JUM I", "JUM II", "RAJ", "SHA",
        "RAM", "SHW", "DHQ", "DHH")
    private val hijriAr = listOf("محرم", "صفر", "ربيع الأول", "ربيع الآخر", "جمادى الأولى", "جمادى الآخرة",
        "رجب", "شعبان", "رمضان", "شوال", "ذو القعدة", "ذو الحجة")
    private val enDays = listOf("Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday")
    private val arDays = listOf("الأحد", "الاثنين", "الثلاثاء", "الأربعاء", "الخميس", "الجمعة", "السبت")
    val enDaysShort = listOf("SU", "MO", "TU", "WE", "TH", "FR", "SA")
    val arDaysShort = listOf("ح", "ن", "ث", "ر", "خ", "ج", "س")

    data class Parts(val day: Int, val month: Int, val year: Int)

    fun digits(s: String, arabic: Boolean): String =
        if (!arabic) s else buildString { s.forEach { ch -> append(if (ch in '0'..'9') EAST[ch - '0'] else ch) } }

    fun gregorian(now: Calendar) = Parts(now.get(Calendar.DAY_OF_MONTH), now.get(Calendar.MONTH) + 1, now.get(Calendar.YEAR))

    fun hijri(now: Calendar): Parts? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) return null
        val cal = android.icu.util.IslamicCalendar()
        cal.calculationType = android.icu.util.IslamicCalendar.CalculationType.ISLAMIC_UMALQURA
        cal.timeInMillis = now.timeInMillis
        return Parts(
            cal.get(android.icu.util.Calendar.DAY_OF_MONTH),
            cal.get(android.icu.util.Calendar.MONTH) + 1,
            cal.get(android.icu.util.Calendar.YEAR),
        )
    }

    private fun full(p: Parts, isHijri: Boolean, arabic: Boolean): String {
        val month = when {
            isHijri && arabic -> hijriAr[p.month - 1]
            isHijri -> hijriEn[p.month - 1]
            arabic -> arMonths[p.month - 1]
            else -> enMonths[p.month - 1]
        }
        val suffix = if (isHijri) (if (arabic) " هـ" else " AH") else ""
        return digits("${p.day} $month ${p.year}$suffix", arabic)
    }

    /** Date in the calendar the person chose. */
    fun primary(c: Context, now: Calendar = Calendar.getInstance()): String {
        val arabic = WidgetPrefs.arabicDigits(c)
        val h = if (WidgetPrefs.hijri(c)) hijri(now) else null
        return if (h != null) full(h, true, arabic) else full(gregorian(now), false, arabic)
    }

    /** The other calendar, shown smaller. */
    fun secondary(c: Context, now: Calendar = Calendar.getInstance()): String {
        val arabic = WidgetPrefs.arabicDigits(c)
        val h = hijri(now) ?: return ""
        return if (WidgetPrefs.hijri(c)) full(gregorian(now), false, arabic) else full(h, true, arabic)
    }

    fun weekday(c: Context, now: Calendar = Calendar.getInstance()): String {
        val i = now.get(Calendar.DAY_OF_WEEK) - 1
        return if (WidgetPrefs.arabicDigits(c)) arDays[i] else enDays[i]
    }

    /** Big day + short month, e.g. "20 DEC" or "29 JUM II". */
    fun dayMonthShort(c: Context, now: Calendar = Calendar.getInstance()): Pair<String, String> {
        val arabic = WidgetPrefs.arabicDigits(c)
        val h = if (WidgetPrefs.hijri(c)) hijri(now) else null
        return if (h != null) {
            val m = if (arabic) hijriAr[h.month - 1] else hijriEnShort[h.month - 1]
            digits("${h.day} $m", arabic) to digits("${h.year}", arabic)
        } else {
            val g = gregorian(now)
            val m = if (arabic) arMonths[g.month - 1] else enMonths[g.month - 1].take(3).uppercase()
            digits("${g.day} $m", arabic) to digits("${g.year}", arabic)
        }
    }

    fun weekOfYear(c: Context, now: Calendar = Calendar.getInstance()) =
        digits(now.get(Calendar.WEEK_OF_YEAR).toString(), WidgetPrefs.arabicDigits(c))
}

/** Shared behaviour for every ChronoDial widget. */
abstract class ChronoWidget : AppWidgetProvider() {
    abstract val layout: Int
    open fun bind(context: Context, views: RemoteViews) {}

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) {
            val views = RemoteViews(context.packageName, layout)
            views.setOnClickPendingIntent(R.id.widget_root, openApp(context))
            bind(context, views)
            manager.updateAppWidget(id, views)
        }
        scheduleMidnight(context)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        when (intent.action) {
            Intent.ACTION_TIME_CHANGED, Intent.ACTION_TIMEZONE_CHANGED,
            Intent.ACTION_DATE_CHANGED, ACTION_REFRESH -> {
                val manager = AppWidgetManager.getInstance(context)
                val ids = manager.getAppWidgetIds(ComponentName(context, javaClass))
                if (ids.isNotEmpty()) onUpdate(context, manager, ids)
            }
            ACTION_MIDNIGHT -> refreshAll(context)
        }
    }

    companion object {
        const val ACTION_REFRESH = "com.sasankurd.chronodial.REFRESH_WIDGETS"
        private const val ACTION_MIDNIGHT = "com.sasankurd.chronodial.MIDNIGHT"

        val providers: List<Class<out ChronoWidget>> = listOf(
            TankWidget::class.java, CelestialWidget::class.java, AtlasWidget::class.java,
            MedinaWidget::class.java, MinimalAnalogWidget::class.java, MinimalDigitalWidget::class.java,
            DotMatrixWidget::class.java, HudWidget::class.java, RedCardWidget::class.java,
            PhotoWidget::class.java,
        )

        /** Redraws every placed widget (after a settings change in the app). */
        fun refreshAll(context: Context) {
            for (cls in providers) {
                context.sendBroadcast(Intent(context, cls).setAction(ACTION_REFRESH))
            }
        }

        fun openApp(context: Context): PendingIntent = PendingIntent.getActivity(
            context, 0,
            Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )

        /** Wakes the widgets just after midnight so the date turns over on time. */
        private fun scheduleMidnight(context: Context) {
            val next = Calendar.getInstance().apply {
                add(Calendar.DAY_OF_MONTH, 1)
                set(Calendar.HOUR_OF_DAY, 0); set(Calendar.MINUTE, 0); set(Calendar.SECOND, 30)
            }
            val pi = PendingIntent.getBroadcast(
                context, 7,
                Intent(context, HudWidget::class.java).setAction(ACTION_MIDNIGHT),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            am.set(AlarmManager.RTC, next.timeInMillis, pi)
        }
    }
}
