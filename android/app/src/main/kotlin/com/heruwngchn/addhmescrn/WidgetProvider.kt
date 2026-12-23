package com.heruwngchn.addhmescrn

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONObject
import java.io.File
import android.os.Bundle
import android.util.TypedValue
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sqrt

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
            ACTION_SKOR -> prefs.edit()
                .putBoolean("indexOpen", !prefs.getBoolean("indexOpen", false)).apply()
            ACTION_PILIH -> {
                val id = intent.getStringExtra("atletId") ?: return
                prefs.edit().putString("pilihId", id).putInt("geser", 0)
                    .putBoolean("indexOpen", false).apply()
            }
            else -> return
        }
        val manager = AppWidgetManager.getInstance(context)
        val ids = manager.getAppWidgetIds(ComponentName(context, WidgetProvider::class.java))
        // home_widget menyimpan data di SharedPreferences "HomeWidgetPreferences".
        val data = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
        onUpdate(context, manager, ids, data)
    }

    // Border widget ditarik/diubah ukurannya: gambar ulang skala
    // maksimal seketika mengikuti ukuran baru, tanpa membuka aplikasi.
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        val data = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
        onUpdate(context, appWidgetManager, intArrayOf(appWidgetId), data)
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val state = context.getSharedPreferences("zona_widget_state", Context.MODE_PRIVATE)
        val mode = state.getString("mode", "box") ?: "box"
        val indexOpen = state.getBoolean("indexOpen", false)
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
                    val terpilih = state.getString("pilihId", null)
                        ?: snap.optString("terpilihId", "")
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
                val namaTampil = atlet.optString("nama")
                views.setTextViewText(R.id.widget_nama, namaTampil)
                // Nama sebaris auto-mengecil: dihitung dari panjang nama
                // + lebar widget (minSdk 21, autoSize XML butuh API 26),
                // tanpa ellipsis.
                views.setTextViewTextSize(
                    R.id.widget_nama, TypedValue.COMPLEX_UNIT_SP,
                    ukuranNama(appWidgetManager, widgetId, namaTampil)
                )
                views.setTextViewText(R.id.widget_detail, "Nama Murid:")
                // Skor biometrik + peringkat; data belum cukup tanpa angka.
                if (atlet.has("skor") && !atlet.isNull("skor")) {
                    views.setTextViewText(R.id.widget_skor, "${atlet.optInt("skor")}")
                    views.setTextViewText(
                        R.id.widget_peringkat,
                        "Peringkat ${atlet.optInt("peringkat")}/${atlet.optInt("totalMurid")}"
                    )
                } else {
                    views.setTextViewText(R.id.widget_skor, "—")
                    views.setTextViewText(R.id.widget_peringkat, "Data Belum Cukup")
                }
                views.setTextViewText(R.id.widget_info, atlet.optString("info"))
                when {
                    indexOpen -> {
                        pasangList(context, views, widgetId, "index",
                            atlet.optString("id"), mode)
                        views.setViewVisibility(R.id.widget_list, View.VISIBLE)
                        views.setViewVisibility(R.id.widget_image, View.GONE)
                        views.setViewVisibility(R.id.widget_placeholder, View.GONE)
                    }
                    mode == "review" || mode == "pola" -> {
                        pasangList(context, views, widgetId, "teks",
                            atlet.optString("id"), mode)
                        views.setViewVisibility(R.id.widget_list, View.VISIBLE)
                        views.setViewVisibility(R.id.widget_image, View.GONE)
                        views.setViewVisibility(R.id.widget_placeholder, View.GONE)
                    }
                    else -> {
                        views.setViewVisibility(R.id.widget_list, View.GONE)
                        val imgPath = atlet.optString(
                            if (mode == "radar") "radarImg" else "boxImg"
                        )
                        val bmp = if (imgPath.isNotEmpty()) {
                            muatBitmapScaleUpMax(context, appWidgetManager, widgetId, imgPath)
                        } else null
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
                views.setTextViewText(R.id.widget_detail, "Nama Murid:")
                views.setTextViewText(R.id.widget_skor, "—")
                views.setTextViewText(R.id.widget_peringkat, "")
                views.setTextViewText(R.id.widget_info, "")
                views.setViewVisibility(R.id.widget_image, View.GONE)
                views.setViewVisibility(R.id.widget_list, View.GONE)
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
                views.setInt(id, "setBackgroundColor", if (aktif) 0xFF5D3718.toInt() else 0xFFFFF3D6.toInt())
                views.setTextColor(id, if (aktif) 0xFFFFF3D6.toInt() else 0xFF5D3718.toInt())
            }
            views.setTextViewText(R.id.widget_update, if (update.isEmpty()) "" else "update $update")

            views.setOnClickPendingIntent(
                R.id.widget_logo,
                bukaApp(context, "dashboard", atlet?.optString("id"), 6)
            )
            // Tap skor: search index nama murid scrollable di dalam
            // widget (tanpa membuka halaman aplikasi); tap lagi menutup.
            views.setOnClickPendingIntent(
                R.id.widget_skor_box,
                broadcast(context, ACTION_SKOR, 10)
            )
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

    /** Ukuran huruf nama agar sebaris utuh di lebar widget aktual. */
    private fun ukuranNama(
        manager: AppWidgetManager, widgetId: Int, nama: String
    ): Float {
        val options = manager.getAppWidgetOptions(widgetId)
        val minW = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 320)
        val maxW = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, 320)
        val lebarDp = max(minW, 1).coerceAtMost(max(maxW, minW))
        // Ruang nama = lebar widget - logo, prev/next, kotak skor, padding.
        val ruang = max(60f, lebarDp - 226f)
        val perHuruf = max(1, nama.length) * 0.60f
        return (ruang / perHuruf).coerceIn(9f, 17f)
    }

    /**
     * SCALE_UP_MAX: skala bitmap memenuhi area grafik widget aktual
     * sebesar mungkin tanpa gepeng (aspek dijaga, fitCenter). Ukuran
     * widget dibaca dari AppWidgetManager options; cap piksel mengikuti
     * luas area dan batas RemoteViews 1,5x layar, bukan cap kecil lama.
     */
    private fun muatBitmapScaleUpMax(
        context: Context,
        manager: AppWidgetManager,
        widgetId: Int,
        path: String
    ): Bitmap? {
        val file = File(path)
        if (!file.exists() || file.length() == 0L) return null
        val batas = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, batas)
        if (batas.outWidth <= 0 || batas.outHeight <= 0) return null

        val metrics = context.resources.displayMetrics
        val density = metrics.density
        val options = manager.getAppWidgetOptions(widgetId)
        val minW = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
        val maxW = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, 0)
        val minH = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0)
        val maxH = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)
        val landscape =
            context.resources.configuration.orientation == Configuration.ORIENTATION_LANDSCAPE
        // Portrait: lebar = minWidth, tinggi = maxHeight. Landscape kebalikannya.
        val widgetWDp = if (landscape) max(maxW, minW) else minW
        val widgetHDp = if (landscape) minH else max(maxH, minH)
        // Area grafik = widget dikurangi padding dan baris header/mode/info/footer.
        val areaW = max(1, ((widgetWDp - 76) * density).roundToInt())
        val areaH = max(1, ((widgetHDp - 262) * density).roundToInt())

        // Fit aspek sumber ke area: satu sisi penuh maksimal.
        val skalaFit = min(areaW.toFloat() / batas.outWidth, areaH.toFloat() / batas.outHeight)
        var targetW = max(1, (batas.outWidth * skalaFit).roundToInt())
        var targetH = max(1, (batas.outHeight * skalaFit).roundToInt())
        // Cap aman RemoteViews: maks 1,2x piksel layar (batas sistem 1,5x).
        val capPiksel = min(
            1_600_000L,
            (metrics.widthPixels.toLong() * metrics.heightPixels * 6 / 5)
        )
        if (targetW.toLong() * targetH > capPiksel) {
            val s = sqrt(capPiksel.toDouble() / (targetW.toLong() * targetH))
            targetW = max(1, (targetW * s).roundToInt())
            targetH = max(1, (targetH * s).roundToInt())
        }

        // Decode dengan sampling secukupnya, jangan di bawah target.
        var sampel = 1
        while (batas.outWidth / (sampel * 2) >= targetW &&
            batas.outHeight / (sampel * 2) >= targetH
        ) {
            sampel *= 2
        }
        val opsi = BitmapFactory.Options().apply { inSampleSize = sampel }
        val bmp = BitmapFactory.decodeFile(path, opsi) ?: return null
        if (bmp.width == targetW && bmp.height == targetH) return bmp
        val skala = Bitmap.createScaledBitmap(bmp, targetW, targetH, true)
        if (skala !== bmp) bmp.recycle()
        return skala
    }

    private fun pasangList(
        context: Context, views: RemoteViews, widgetId: Int,
        jenis: String, atletId: String, mode: String
    ) {
        val intent = Intent(context, WidgetListService::class.java).apply {
            putExtra("jenis", jenis)
            putExtra("atletId", atletId)
            putExtra("mode", mode)
            data = android.net.Uri.parse("zona://list/$jenis/$atletId/$mode")
        }
        views.setRemoteAdapter(R.id.widget_list, intent)
        val template = Intent(context, WidgetProvider::class.java).apply {
            action = ACTION_PILIH
        }
        views.setPendingIntentTemplate(
            R.id.widget_list,
            PendingIntent.getBroadcast(
                context, 11, template,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE
            )
        )
        AppWidgetManager.getInstance(context)
            .notifyAppWidgetViewDataChanged(widgetId, R.id.widget_list)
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
        const val ACTION_SKOR = "com.heruwngchn.addhmescrn.WIDGET_SKOR"
        const val ACTION_PILIH = "com.heruwngchn.addhmescrn.WIDGET_PILIH"
    }
}
