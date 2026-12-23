package com.heruwngchn.addhmescrn

import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import org.json.JSONObject

/**
 * Daftar scrollable di dalam widget: search index nama murid A-Z
 * beserta skor (tap nama memilih murid), dan teks Review/Pola
 * baris demi baris yang bisa digeser sampai habis.
 */
class WidgetListService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory =
        Factory(applicationContext, intent)

    private class Factory(
        private val context: Context,
        private val intent: Intent
    ) : RemoteViewsFactory {
        private var baris: List<Pair<String, String>> = emptyList()
        private var ids: List<String> = emptyList()

        override fun onCreate() {}
        override fun onDestroy() {}

        override fun onDataSetChanged() {
            val jenis = intent.getStringExtra("jenis") ?: "index"
            val atletId = intent.getStringExtra("atletId") ?: ""
            val mode = intent.getStringExtra("mode") ?: "review"
            val data = context.getSharedPreferences(
                "HomeWidgetPreferences", Context.MODE_PRIVATE
            )
            val teks = data.getString("snapshot", null) ?: run {
                baris = emptyList(); ids = emptyList(); return
            }
            try {
                val daftar = JSONObject(teks).optJSONArray("atlet")
                if (daftar == null) {
                    baris = emptyList(); ids = emptyList(); return
                }
                if (jenis == "index") {
                    val murid = mutableListOf<Triple<String, String, String>>()
                    for (i in 0 until daftar.length()) {
                        val a = daftar.getJSONObject(i)
                        val skor = if (a.has("skor") && !a.isNull("skor"))
                            "${a.optInt("skor")}" else "—"
                        murid.add(
                            Triple(
                                a.optString("nama"),
                                skor,
                                a.optString("id")
                            )
                        )
                    }
                    murid.sortBy { it.first.lowercase() }
                    baris = murid.map { it.first to it.second }
                    ids = murid.map { it.third }
                } else {
                    var isi = ""
                    for (i in 0 until daftar.length()) {
                        val a = daftar.getJSONObject(i)
                        if (a.optString("id") == atletId) isi = a.optString(mode)
                    }
                    baris = isi.split("\n").map { it to "" }
                    ids = List(baris.size) { "" }
                }
            } catch (_: Exception) {
                baris = emptyList(); ids = emptyList()
            }
        }

        override fun getCount(): Int = baris.size

        override fun getViewAt(position: Int): RemoteViews {
            val jenis = intent.getStringExtra("jenis") ?: "index"
            return if (jenis == "index") {
                RemoteViews(context.packageName, R.layout.widget_row_murid).apply {
                    setTextViewText(R.id.row_nama, baris[position].first)
                    setTextViewText(R.id.row_skor, baris[position].second)
                    setOnClickFillInIntent(
                        R.id.row_nama,
                        Intent().putExtra("atletId", ids[position])
                    )
                    setOnClickFillInIntent(
                        R.id.row_skor,
                        Intent().putExtra("atletId", ids[position])
                    )
                }
            } else {
                RemoteViews(context.packageName, R.layout.widget_row_teks).apply {
                    setTextViewText(R.id.row_teks, baris[position].first)
                }
            }
        }

        override fun getLoadingView(): RemoteViews? = null
        override fun getViewTypeCount(): Int = 2
        override fun getItemId(position: Int): Long = position.toLong()
        override fun hasStableIds(): Boolean = false
    }
}
