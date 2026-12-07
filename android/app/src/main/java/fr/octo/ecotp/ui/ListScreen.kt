package fr.octo.ecotp.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.shape.RoundedCornerShape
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
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import coil3.compose.AsyncImage
import fr.octo.ecotp.data.AppGraph
import fr.octo.ecotp.data.TaskListItem
import fr.octo.ecotp.data.statusLabel

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ListScreen(graph: AppGraph, onTaskClick: (Int) -> Unit) {
    var tasks by remember { mutableStateOf<List<TaskListItem>?>(null) }
    var nextPage by remember { mutableStateOf<Int?>(null) }
    var error by remember { mutableStateOf<String?>(null) }

    // La liste est rechargée à chaque affichage de l'écran (revalidée par ETag depuis l'étape 4).
    // Étape 7 : seulement la première page.
    LaunchedEffect(Unit) {
        graph.analytics.screenView("list")
        try {
            val page = graph.api.taskList(page = 1)
            tasks = page.items
            nextPage = page.nextPage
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
                    itemsIndexed(loaded, key = { _, task -> task.id }) { index, task ->
                        TaskRow(graph, task, onClick = { onTaskClick(task.id) })
                        HorizontalDivider()
                        // Étape 7 : la page suivante n'est chargée que quand la dernière cellule est affichée.
                        val next = nextPage
                        if (index == loaded.lastIndex && next != null) {
                            LaunchedEffect(next) {
                                runCatching { graph.api.taskList(page = next) }.onSuccess { page ->
                                    tasks = (tasks ?: emptyList()) + page.items
                                    nextPage = page.nextPage
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun TaskRow(graph: AppGraph, task: TaskListItem, onClick: () -> Unit) {
    // Étape 5 : le nom de l'auteur arrive avec la liste, plus d'appel /users par cellule.
    Row(
        Modifier
            .fillMaxWidth()
            .testTag("task-cell-${task.id}")
            .clickable(onClick = onClick)
            .padding(horizontal = 16.dp, vertical = 8.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        AsyncImage(
            model = graph.api.thumbnailUrl(task.imageId),
            contentDescription = null,
            contentScale = ContentScale.Crop,
            modifier = Modifier.size(64.dp).clip(RoundedCornerShape(8.dp)).background(Color.LightGray),
        )
        Column(Modifier.weight(1f)) {
            Text(task.title, style = MaterialTheme.typography.titleMedium, maxLines = 2)
            Text(
                "${statusLabel(task.status)} · ${task.authorName}",
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
        }
    }
}
