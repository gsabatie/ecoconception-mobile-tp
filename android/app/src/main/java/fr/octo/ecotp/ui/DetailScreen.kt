package fr.octo.ecotp.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import coil3.compose.AsyncImage
import fr.octo.ecotp.data.AppGraph
import fr.octo.ecotp.data.Task
import fr.octo.ecotp.data.statusLabel

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun DetailScreen(graph: AppGraph, taskId: Int, onBack: () -> Unit) {
    var task by remember { mutableStateOf<Task?>(null) }
    var error by remember { mutableStateOf<String?>(null) }

    LaunchedEffect(taskId) {
        graph.analytics.screenView("detail")
        try {
            task = graph.api.task(taskId)
        } catch (e: Exception) {
            error = e.message ?: e.toString()
        }
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text(task?.title ?: "Détail", maxLines = 1, overflow = TextOverflow.Ellipsis) },
                navigationIcon = {
                    TextButton(onClick = onBack, modifier = Modifier.testTag("back-button")) { Text("‹ Retour") }
                },
            )
        },
    ) { padding ->
        Column(Modifier.padding(padding).fillMaxSize()) {
            CounterBanner(graph.counter)
            val loaded = task
            when {
                error != null -> Text("Erreur : $error", Modifier.padding(16.dp))
                loaded != null -> Column(
                    Modifier.fillMaxSize().verticalScroll(rememberScrollState()).testTag("task-detail"),
                ) {
                    AsyncImage(
                        model = graph.api.imageUrl(loaded.imageId),
                        contentDescription = null,
                        contentScale = ContentScale.Crop,
                        modifier = Modifier.fillMaxWidth().aspectRatio(1.5f).background(Color.LightGray),
                    )
                    Column(Modifier.padding(16.dp)) {
                        Text(loaded.title, style = MaterialTheme.typography.titleLarge)
                        Text(statusLabel(loaded.status), style = MaterialTheme.typography.labelLarge)
                        Text(loaded.description, style = MaterialTheme.typography.bodyMedium, modifier = Modifier.padding(top = 12.dp))
                    }
                }
            }
        }
    }
}
