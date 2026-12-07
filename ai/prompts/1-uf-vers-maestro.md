Tu es un ingénieur QA mobile. Écris un flow Maestro (YAML) qui rejoue l'unité fonctionnelle (UF) suivante sur l'application `fr.octo.ecotp`, identique sur Android et iOS.

UF : « Consulter la liste des tâches puis le détail de la troisième tâche ».
1. Lancer l'application avec un état vierge.
2. Attendre que la liste des tâches soit affichée.
3. Faire défiler la liste jusqu'à la 10e tâche.
4. Remonter jusqu'à la 3e tâche et l'ouvrir.
5. Attendre l'écran de détail.
6. Revenir à la liste (touche retour sur Android, bouton « Tâches » de la barre de navigation sur iOS) et attendre la liste.

Identifiants d'accessibilité disponibles (attribut `id` de Maestro) :
- `task-list` : la liste des tâches
- `task-cell-<n>` : la cellule de la tâche n (ex. `task-cell-3`)
- `task-detail` : le contenu de l'écran de détail
- `counter-bytes` : le bandeau du compteur réseau

Contraintes : l'identifiant d'application est passé par la variable `${APP_ID}` ; utilise `launchApp` avec `clearState: true`, `extendedWaitUntil`, `scrollUntilVisible`, `tapOn` et `runFlow` avec `when: platform:` pour le retour.

Écris uniquement le flow Maestro YAML, sans explication.
