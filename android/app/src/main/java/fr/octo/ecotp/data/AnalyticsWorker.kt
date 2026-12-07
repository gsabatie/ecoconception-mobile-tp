package fr.octo.ecotp.data

import android.content.Context
import androidx.work.Constraints
import androidx.work.CoroutineWorker
import androidx.work.ExistingWorkPolicy
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import fr.octo.ecotp.EcoTpApplication
import java.util.concurrent.TimeUnit

/** Étape 9 : envoie les événements en attente en un seul lot, quand le téléphone est en Wi-Fi et en charge. */
class AnalyticsWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {

    override suspend fun doWork(): Result {
        val graph = (applicationContext as EcoTpApplication).graph
        val events = graph.analytics.pending()
        if (events.isEmpty()) return Result.success()
        return try {
            graph.api.sendAnalyticsBatch(events)
            graph.analytics.acknowledge(events.size)
            Result.success()
        } catch (e: Exception) {
            Result.retry()
        }
    }

    companion object {
        private const val WORK_NAME = "analytics-batch"

        fun schedule(context: Context) {
            val request = OneTimeWorkRequestBuilder<AnalyticsWorker>()
                .setConstraints(
                    Constraints.Builder()
                        .setRequiredNetworkType(NetworkType.UNMETERED)
                        .setRequiresCharging(true)
                        .build(),
                )
                // Laisse les événements s'accumuler : un seul envoi pour toute la session.
                .setInitialDelay(15, TimeUnit.MINUTES)
                .build()
            // KEEP : si un envoi est déjà programmé, il emportera aussi ce nouvel événement.
            WorkManager.getInstance(context).enqueueUniqueWork(WORK_NAME, ExistingWorkPolicy.KEEP, request)
        }
    }
}
