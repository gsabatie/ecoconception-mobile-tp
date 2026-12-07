# Benchmark · 3 façons de rejouer une UF

UF « Consulter la liste des tâches puis le détail de la troisième tâche » sur `step0-depart`, émulateur Pixel 8 API 36 (Google APIs) et simulateur iPhone 17 iOS 27.0, Mac M4 24 Go, 7 décembre 2026. 5 exécutions par outil et par plateforme, `/stats` du backend remis à zéro avant chaque exécution. Durée = temps mur de la commande (lancement de l'app compris). Ko = octets envoyés par le serveur pendant l'exécution.

| Outil | Licence | Plateformes | Lignes de script | Temps d'installation | Succès /5 Android | Succès /5 iOS | Durée moyenne Android · iOS | Écart-type des Ko Android · iOS | Hors ligne | Verdict pour mesurer une UF |
|---|---|---|---:|---|---:|---:|---|---|---|---|
| Maestro 2.13.0 (`maestro/uf-liste-detail.yaml`) | Apache-2.0 | Android, iOS, même fichier | 41 | ~2 min (`curl … \| bash`, Java 17+ requis) | 5/5 | 5/5 | 26,0 s · 50,6 s | 0,4 Ko · 0,3 Ko (moyenne 33 704 Ko · 30 244 Ko) | oui | **Retenu** : reproductible à l'octet près, un seul script pour les deux plateformes |
| Tests natifs (`UfListeDetailTest.kt` Compose UI test, `UfListeDetailUITests.swift` XCUITest) | Apache-2.0 (AndroidX) · Xcode (Apple, gratuit) | une plateforme par script | 29 · 27 | aucun (SDK Android, Xcode) | 5/5 | 5/5 | 16,1 s · 28,1 s | 3 098 Ko · 632 Ko (moyenne 41 549 Ko · 34 169 Ko) | oui | **Pour la CI** : rapide, déjà dans le projet, mais le défilement programmatique varie (`performScrollToNode`, `swipeUp`) : à stabiliser avant de suivre des Ko |
| Agent IA + MCP, modèle local (`qwen3:8b` + `mobile-mcp`) | Apache-2.0 (mobile-mcp) · hôte : Goose Apache-2.0 ou OpenCode MIT | Android, iOS | 0 (consigne en langage naturel) | en attente : l'hôte MCP est installé par Guillaume (`brew install block-goose-cli` ou `brew install opencode`) | non mesuré | non mesuré | non mesuré | non mesuré | oui (modèle local) | Non mesuré à ce jour ; mcphost, prévu au départ, est archivé depuis avril 2026 (successeur : Kit) |

## Conclusion

1. Pour **mesurer** une UF, l'outil doit la rejouer à l'identique : Maestro donne le même nombre d'octets à 0,4 Ko près sur 33 Mo, sur les deux plateformes, avec un seul fichier YAML.
2. Les tests natifs sont deux fois plus rapides et ne demandent aucune installation, mais leurs gestes de défilement chargent un nombre variable de cellules (écart-type de 3 Mo sur Android) : bons pour vérifier une UF en CI, à stabiliser pour suivre un éco-budget.
3. Le défilement compte : avant d'ajouter `speed: 20` et `waitForAnimationToEnd` au flow Maestro, l'écart atteignait plusieurs vignettes (plusieurs Mo) d'une exécution à l'autre, et un tap pendant l'élan pouvait faire échouer l'UF.
4. Agent IA piloté par MCP : mesure en attente de l'installation de l'hôte MCP. Hypothèse à vérifier : sa trajectoire (nombre de défilements, attentes) changera d'une exécution à l'autre, ce qui en ferait un outil pour **écrire** un premier flow plutôt que pour mesurer.
5. Tous les outils testés tournent hors ligne ; seules les commandes IA de Maestro (`assertWithAI`, `extractTextWithAI`) passent par Maestro Cloud et ne sont pas utilisées ici.
