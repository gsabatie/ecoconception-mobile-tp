package fr.octo.ecotp.ui

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import fr.octo.ecotp.data.AppGraph
import fr.octo.ecotp.data.Task
import fr.octo.ecotp.data.statusLabel

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ListScreen(graph: AppGraph, onTaskClick: (Int) -> Unit) {
    var tasks by remember { mutableStateOf<List<Task>?>(null) }
    var error by remember { mutableStateOf<String?>(null) }

    // La liste est rechargée à chaque affichage de l'écran, y compris au retour du détail.
    LaunchedEffect(Unit) {
        try {
            tasks = graph.api.tasks()
        } catch (e: Exception) {
            error = e.message ?: e.toString()
        }
    }

    Scaffold(topBar = { TopAppBar(title = { Text("Tâches") }) }) { padding ->
        Column(Modifier.padding(padding).fillMaxSize()) {
            CounterBanner(graph.counter)
            val loaded = tasks
            when {
                error != null -> Text("Erreur : $error", Modifier.padding(16.dp))
                loaded == null -> Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                    CircularProgressIndicator()
                }
                else -> LazyColumn(Modifier.fillMaxSize().testTag("task-list")) {
                    items(loaded, key = { it.id }) { task ->
                        TaskRow(task, onClick = { onTaskClick(task.id) })
                        HorizontalDivider()
                    }
                }
            }
        }
    }
}

@Composable
private fun TaskRow(task: Task, onClick: () -> Unit) {
    Column(
        Modifier
            .fillMaxWidth()
            .testTag("task-cell-${task.id}")
            .clickable(onClick = onClick)
            .padding(horizontal = 16.dp, vertical = 12.dp),
    ) {
        Text(task.title, style = MaterialTheme.typography.titleMedium, maxLines = 2)
        Text(
            "${statusLabel(task.status)} · ${task.author}",
            style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
        )
    }
}
