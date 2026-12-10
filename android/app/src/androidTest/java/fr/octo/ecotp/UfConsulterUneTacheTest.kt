package fr.octo.ecotp

import androidx.compose.ui.test.ExperimentalTestApi
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollToNode
import androidx.test.espresso.Espresso
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

/** UF « Consulter une tâche » (défiler jusqu'à la 10e tâche, ouvrir la 3e, revenir à la liste), en test Compose natif. */
@OptIn(ExperimentalTestApi::class)
@RunWith(AndroidJUnit4::class)
class UfConsulterUneTacheTest {

    @get:Rule
    val rule = createAndroidComposeRule<MainActivity>()

    @Test
    fun consulterUneTache() {
        rule.waitUntilAtLeastOneExists(hasTestTag("task-list"), timeoutMillis = 30_000)
        rule.onNodeWithTag("task-list").performScrollToNode(hasTestTag("task-cell-10"))
        rule.onNodeWithTag("task-list").performScrollToNode(hasTestTag("task-cell-3"))
        rule.onNodeWithTag("task-cell-3").performClick()
        rule.waitUntilAtLeastOneExists(hasTestTag("task-detail"), timeoutMillis = 30_000)
        Espresso.pressBack()
        rule.waitUntilAtLeastOneExists(hasTestTag("task-list"), timeoutMillis = 30_000)
    }
}
