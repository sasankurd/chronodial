package com.sasankurd.chronodial

import android.content.Context
import android.graphics.Color
import android.view.View
import android.widget.RemoteViews
import java.util.Calendar

// ---- Pure analog faces: the clock views tick on their own. ------------------

class TankWidget : ChronoWidget() { override val layout = R.layout.widget_tank }
class CelestialWidget : ChronoWidget() { override val layout = R.layout.widget_celestial }
class AtlasWidget : ChronoWidget() { override val layout = R.layout.widget_atlas }
class MedinaWidget : ChronoWidget() { override val layout = R.layout.widget_medina }
class DotMatrixWidget : ChronoWidget() { override val layout = R.layout.widget_dot }

/** Shows the Arabic-numeral or English-numeral clock, per the app setting. */
private fun RemoteViews.chooseClock(context: Context) {
    val arabic = WidgetPrefs.arabicDigits(context)
    setViewVisibility(R.id.clock_ar, if (arabic) View.VISIBLE else View.GONE)
    setViewVisibility(R.id.clock_en, if (arabic) View.GONE else View.VISIBLE)
}

class MinimalAnalogWidget : ChronoWidget() {
    override val layout = R.layout.widget_min_analog
    override fun bind(context: Context, views: RemoteViews) = views.chooseClock(context)
}

class MinimalDigitalWidget : ChronoWidget() {
    override val layout = R.layout.widget_min_digital
    override fun bind(context: Context, views: RemoteViews) {
        views.chooseClock(context)
        views.setTextViewText(R.id.date_primary, "${DateText.weekday(context)}  ·  ${DateText.primary(context)}")
        val second = DateText.secondary(context)
        views.setTextViewText(R.id.date_secondary, second)
        views.setViewVisibility(R.id.date_secondary, if (second.isEmpty()) View.GONE else View.VISIBLE)
    }
}

class HudWidget : ChronoWidget() {
    override val layout = R.layout.widget_hud
    override fun bind(context: Context, views: RemoteViews) {
        val now = Calendar.getInstance()
        val arabic = WidgetPrefs.arabicDigits(context)
        views.chooseClock(context)
        val (big, year) = DateText.dayMonthShort(context, now)
        views.setTextViewText(R.id.date_big, big)
        views.setTextViewText(R.id.date_year, year)
        views.setTextViewText(R.id.week_label, if (arabic) "الأسبوع" else "WEEK OF THE YEAR")
        views.setTextViewText(R.id.week, DateText.weekOfYear(context, now))
        val names = if (arabic) DateText.arDaysShort else DateText.enDaysShort
        val today = now.get(Calendar.DAY_OF_WEEK) - 1
        val ids = intArrayOf(R.id.day0, R.id.day1, R.id.day2, R.id.day3, R.id.day4, R.id.day5, R.id.day6)
        for (i in 0 until 7) {
            views.setTextViewText(ids[i], names[i])
            views.setTextColor(ids[i], if (i == today) Color.parseColor("#E0262B") else Color.parseColor("#3A3A3A"))
        }
        views.setTextViewText(R.id.date_secondary, "${DateText.weekday(context, now)}  ·  ${DateText.secondary(context, now)}")
    }
}

class RedCardWidget : ChronoWidget() {
    override val layout = R.layout.widget_red
    override fun bind(context: Context, views: RemoteViews) {
        views.setTextViewText(R.id.weekday, DateText.weekday(context))
        views.setTextViewText(R.id.date_primary, DateText.primary(context))
        val second = DateText.secondary(context)
        views.setTextViewText(R.id.date_secondary, second)
        views.setViewVisibility(R.id.date_secondary, if (second.isEmpty()) View.GONE else View.VISIBLE)
    }
}

class PhotoWidget : ChronoWidget() {
    override val layout = R.layout.widget_photo
    override fun bind(context: Context, views: RemoteViews) {
        views.chooseClock(context)
        val photo = WidgetPrefs.loadPhoto(context)
        if (photo != null) {
            views.setImageViewBitmap(R.id.photo, photo)
            views.setViewVisibility(R.id.photo_hint, View.GONE)
        } else {
            views.setImageViewResource(R.id.photo, android.R.color.transparent)
            views.setViewVisibility(R.id.photo_hint, View.VISIBLE)
        }
        views.setTextViewText(R.id.date_primary, DateText.primary(context))
    }
}
