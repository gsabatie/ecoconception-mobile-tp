Rejoue l'unité fonctionnelle (UF) suivante sur l'application `fr.octo.ecotp`, sur l'appareil `{{DEVICE}}` ({{PLATFORM}}).

UF : « Consulter la liste des tâches puis le détail de la troisième tâche ».
1. Efface les données de l'application (mcp__mobile_mcp_mobile_clear_app_data), puis lance-la (mcp__mobile_mcp_mobile_launch_app).
2. Attends que la liste des tâches soit affichée (élément `task-list`).
3. Fais défiler la liste vers le bas (mcp__mobile_mcp_mobile_swipe_on_screen) jusqu'à voir la tâche n° 10 (élément `task-cell-10`).
4. Remonte jusqu'à la tâche n° 3 (élément `task-cell-3`) et touche-la (mcp__mobile_mcp_mobile_click_on_screen_at_coordinates).
5. Vérifie que l'écran de détail est affiché (élément `task-detail`).
6. Reviens à la liste : {{BACK}}. Vérifie que la liste est de nouveau affichée.

Pour voir l'écran, utilise mcp__mobile_mcp_mobile_list_elements_on_screen : elle donne les éléments, leurs identifiants et leurs coordonnées. N'utilise une capture d'écran que si cette liste ne suffit pas.
Enchaîne les appels d'outils jusqu'à la fin de l'étape 6, sans écrire de texte entre deux étapes : ta seule réponse texte, à la toute fin, est `UF OK`, ou `UF ÉCHEC : <raison>` si tu n'y arrives pas.
