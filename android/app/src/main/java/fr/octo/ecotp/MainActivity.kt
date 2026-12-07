package fr.octo.ecotp

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.layout.Box
import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.ExperimentalComposeUiApi
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.testTagsAsResourceId
import androidx.navigation.NavType
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.rememberNavController
import androidx.navigation.navArgument
import fr.octo.ecotp.data.AppGraph
import fr.octo.ecotp.ui.DetailScreen
import fr.octo.ecotp.ui.ListScreen

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        val graph = (application as EcoTpApplication).graph
        setContent {
            MaterialTheme { EcoTpNavHost(graph) }
        }
    }
}

@OptIn(ExperimentalComposeUiApi::class)
@Composable
fun EcoTpNavHost(graph: AppGraph) {
    val navController = rememberNavController()
    // testTagsAsResourceId : expose les testTag comme resource-id pour Maestro et UI Automator.
    Box(Modifier.semantics { testTagsAsResourceId = true }) {
        NavHost(navController, startDestination = "list") {
            composable("list") {
                ListScreen(graph, onTaskClick = { id -> navController.navigate("detail/$id") })
            }
            composable("detail/{id}", arguments = listOf(navArgument("id") { type = NavType.IntType })) { entry ->
                DetailScreen(graph, taskId = entry.arguments!!.getInt("id"), onBack = { navController.popBackStack() })
            }
        }
    }
}
