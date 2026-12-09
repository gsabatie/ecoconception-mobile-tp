package fr.octo.ecotp

import android.app.Application
import fr.octo.ecotp.data.AppGraph

class EcoTpApplication : Application() {
    lateinit var graph: AppGraph
        private set

    override fun onCreate() {
        super.onCreate()
        graph = AppGraph(this)
    }
}
