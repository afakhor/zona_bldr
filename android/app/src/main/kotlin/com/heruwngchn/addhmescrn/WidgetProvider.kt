package com.heruwngchn.addhmescrn

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONObject
import java.io.File

/**
 * Widget homescreen dinamis: isi sama persis dashboard/PDF. Empat mode
 * Boxplot|Radar|Review|Pola bergantian menampilkan isi yang sama;
 * grafik digambar langsung di Flutter, teks dari sumber yang sama.
 */
class WidgetProvider : HomeWidgetProvider() {

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        val prefs = context.getSharedPreferences("zona_widget_state", Context.MODE_PRIVATE)
        when (intent.action) {
            ACTION_PREV -> prefs.edit().putInt("geser", prefs.getInt("geser", 0) - 1).apply()
            ACTION_NEXT -> prefs.edit().putInt("geser", prefs.getInt("geser", 0) + 1).apply()
            ACTION_MODE_BOX -> prefs.edit().putString("mode", "box").apply()
            ACTION_MODE_RADAR -> prefs.edit().putString("mode", "radar").apply()
            ACTION_MODE_REVIEW -> prefs.edit().putString("mode", "review").apply()
            ACTION_MODE_POLA -> prefs.edit().putString("mode", "pola").apply()
            else -> return
        }
        val manager = AppWidgetManager.getInstance(context)
        val ids = manager.getAppWidgetIds(ComponentName(context, WidgetProvider::class.java))
        // home_widget menyimpan data di SharedPreferences "HomeWidgetPreferences".
        val data = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
        onUpdate(context, manager, ids, data)
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val state = context.getSharedPreferences("zona_widget_state", Context.MODE_PRIVATE)
        val mode = state.getString("mode", "box") ?: "box"
        val geser = state.getInt("geser", 0)
        val snapshotText = widgetData.getString("snapshot", null)

        var atlet: JSONObject? = null
        var update = ""
        var galat = ""
        if (snapshotText != null) {
            try {
                val snap = JSONObject(snapshotText)
                update = snap.optString("update", "")
                galat = snap.optString("galat", "")
                val daftar = snap.optJSONArray("atlet")
                if (daftar != null && daftar.length() > 0) {
                    var idx = 0
                    val terpilih = snap.optString("terpilihId", "")
                    for (i in 0 until daftar.length()) {
                        if (daftar.getJSONObject(i).optString("id") == terpilih) idx = i
                    }
                    idx = ((idx + geser) % daftar.length() + daftar.length()) % daftar.length()
                    atlet = daftar.getJSONObject(idx)
                }
            } catch (_: Exception) {
            }
        }

        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.widget_layout)
            if (atlet != null) {
                views.setTextViewText(
                    R.id.widget_nama,
                    "${atlet.optString("nama")} · ${atlet.optString("level")}"
                )
                views.setTextViewText(R.id.widget_detail, atlet.optString("detail"))
                views.setTextViewText(R.id.widget_info, atlet.optString("info"))
                when (mode) {
                    "review", "pola" -> {
                        val teks = atlet.optString(mode)
                        views.setTextViewText(R.id.widget_teks, teks)
                        views.setViewVisibility(R.id.widget_teks, View.VISIBLE)
                        views.setViewVisibility(R.id.widget_image, View.GONE)
                        views.setViewVisibility(R.id.widget_placeholder, View.GONE)
                    }
                    else -> {
                        views.setViewVisibility(R.id.widget_teks, View.GONE)
                        val imgPath = atlet.optString(
                            if (mode == "radar") "radarImg" else "boxImg"
                        )
                        val bmp = if (imgPath.isNotEmpty()) muatBitmapKecil(imgPath) else null
                        if (bmp != null) {
                            views.setImageViewBitmap(R.id.widget_image, bmp)
                            views.setViewVisibility(R.id.widget_image, View.VISIBLE)
                            views.setViewVisibility(R.id.widget_placeholder, View.GONE)
                        } else {
                            views.setViewVisibility(R.id.widget_image, View.GONE)
                            views.setTextViewText(
                                R.id.widget_placeholder,
                                if (galat.isNotEmpty()) galat
                                else "Grafik belum tergambar — buka aplikasi sekali"
                            )
                            views.setViewVisibility(R.id.widget_placeholder, View.VISIBLE)
                        }
                    }
                }
            } else {
                views.setTextViewText(R.id.widget_nama, "Zona Beladiri")
                views.setTextViewText(R.id.widget_detail, "Buka aplikasi untuk mulai")
                views.setTextViewText(R.id.widget_info, "")
                views.setViewVisibility(R.id.widget_image, View.GONE)
                views.setViewVisibility(R.id.widget_teks, View.GONE)
                views.setTextViewText(
                    R.id.widget_placeholder,
                    if (galat.isNotEmpty()) galat else "Belum ada data — tap + untuk input sesi"
                )
                views.setViewVisibility(R.id.widget_placeholder, View.VISIBLE)
            }
            // Sorot tombol mode yang sedang tampil.
            val modeIds = mapOf(
                "box" to R.id.widget_mode_box,
                "radar" to R.id.widget_mode_radar,
                "review" to R.id.widget_mode_review,
                "pola" to R.id.widget_mode_pola
            )
            for ((m, id) in modeIds) {
                val aktif = m == mode || (mode !in modeIds && m == "box")
                views.setInt(id, "setBackgroundColor", if (aktif) 0xFF0F766E.toInt() else 0x00000000)
                views.setTextColor(id, if (aktif) 0xFFFFFFFF.toInt() else 0xFF0F766E.toInt())
            }
            views.setTextViewText(R.id.widget_update, if (update.isEmpty()) "" else "update $update")

            views.setOnClickPendingIntent(
                R.id.widget_logo,
                bukaApp(context, "dashboard", atlet?.optString("id"), 6)
            )
            views.setOnClickPendingIntent(R.id.widget_prev, broadcast(context, ACTION_PREV, 1))
            views.setOnClickPendingIntent(R.id.widget_next, broadcast(context, ACTION_NEXT, 2))
            views.setOnClickPendingIntent(R.id.widget_mode_box, broadcast(context, ACTION_MODE_BOX, 3))
            views.setOnClickPendingIntent(R.id.widget_mode_radar, broadcast(context, ACTION_MODE_RADAR, 7))
            views.setOnClickPendingIntent(R.id.widget_mode_review, broadcast(context, ACTION_MODE_REVIEW, 8))
            views.setOnClickPendingIntent(R.id.widget_mode_pola, broadcast(context, ACTION_MODE_POLA, 9))
            views.setOnClickPendingIntent(
                R.id.widget_chart_area,
                bukaApp(context, "dashboard", atlet?.optString("id"), 4)
            )
            views.setOnClickPendingIntent(
                R.id.widget_add,
                bukaApp(context, "input", atlet?.optString("id"), 5)
            )
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }

    /**
     * Muat gambar grafik dengan batas ukuran aman RemoteViews.
     * Bitmap terlalu besar dibuang sistem launcher (kotak abu kosong),
     * jadi kecilkan dulu: lebar maks 720px dan total maks ~260 ribu piksel.
     */
    private fun muatBitmapKecil(path: String): Bitmap? {
        val file = File(path)
        if (!file.exists() || file.length() == 0L) return null
        val batas = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, batas)
        if (batas.outWidth <= 0 || batas.outHeight <= 0) return null
        var sampel = 1
        while (batas.outWidth / (sampel * 2) >= 360 &&
            (batas.outWidth / (sampel * 2)).toLong() *
            (batas.outHeight / (sampel * 2)) > 260_000L
        ) {
            sampel *= 2
        }
        val opsi = BitmapFactory.Options().apply { inSampleSize = sampel }
        val bmp = BitmapFactory.decodeFile(path, opsi) ?: return null
        if (bmp.width <= 720 && bmp.width.toLong() * bmp.height <= 280_000L) return bmp
        val skala = minOf(720f / bmp.width, kotlin.math.sqrt(280_000f / (bmp.width * bmp.height)))
        val lebarBaru = maxOf(1, (bmp.width * skala).toInt())
        val tinggiBaru = maxOf(1, (bmp.height * skala).toInt())
        val kecil = Bitmap.createScaledBitmap(bmp, lebarBaru, tinggiBaru, true)
        if (kecil !== bmp) bmp.recycle()
        return kecil
    }

    private fun broadcast(context: Context, action: String, code: Int): PendingIntent {
        val intent = Intent(context, WidgetProvider::class.java).apply { this.action = action }
        return PendingIntent.getBroadcast(
            context, code, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun bukaApp(context: Context, rute: String, atletId: String?, code: Int): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            putExtra("rute", rute)
            if (!atletId.isNullOrEmpty()) putExtra("atletId", atletId)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        return PendingIntent.getActivity(
            context, code, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    companion object {
        const val ACTION_PREV = "com.heruwngchn.addhmescrn.WIDGET_PREV"
        const val ACTION_NEXT = "com.heruwngchn.addhmescrn.WIDGET_NEXT"
        const val ACTION_MODE_BOX = "com.heruwngchn.addhmescrn.WIDGET_MODE_BOX"
        const val ACTION_MODE_RADAR = "com.heruwngchn.addhmescrn.WIDGET_MODE_RADAR"
        const val ACTION_MODE_REVIEW = "com.heruwngchn.addhmescrn.WIDGET_MODE_REVIEW"
        const val ACTION_MODE_POLA = "com.heruwngchn.addhmescrn.WIDGET_MODE_POLA"
    }
}
