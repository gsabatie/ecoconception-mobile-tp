package fr.octo.ecotp.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import fr.octo.ecotp.data.NetworkCounter

@Composable
fun CounterBanner(counter: NetworkCounter) {
    val counts by counter.counts.collectAsStateWithLifecycle()
    Row(
        Modifier
            .fillMaxWidth()
            .background(Color(0xFFE8F5E9))
            .padding(start = 12.dp, end = 4.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Text(
            "Requêtes app : ${counts.appRequests} · Réseau : ${counts.networkRequests} · " +
                "Reçu : ${counts.bytesReceived / 1024} Ko · Cache : ${counts.fromCache}",
            modifier = Modifier.weight(1f).testTag("counter-bytes"),
            style = MaterialTheme.typography.labelMedium,
        )
        TextButton(onClick = counter::reset) { Text("Remettre à zéro") }
    }
}
