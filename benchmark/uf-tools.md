# Benchmark · 3 façons de rejouer une UF

UF « Consulter une tâche » (défiler la liste jusqu'à la 10e tâche, ouvrir la 3e, revenir à la liste), apps **et** backend de `bonus/step0-depart` (version de l'app avec images, auteurs et analytics, avant que le dojo soit ramené aux trois étapes du support), émulateur Pixel 8 API 36 (Google APIs), simulateur iPhone 17 iOS 27.0, Mac M4 24 Go, 8 décembre 2026. 5 exécutions par outil et par plateforme, `/stats` du backend remis à zéro avant chaque exécution. Durée = temps mur de la commande (lancement de l'app compris). Ko = octets envoyés par le serveur pendant l'exécution. Une exécution compte comme réussie si l'outil termine sans erreur **et** si le backend a bien servi le détail d'une tâche puis rechargé la liste.

| Outil | Licence | Plateformes | Lignes de script | Temps d'installation | Succès /5 Android | Succès /5 iOS | Durée moyenne Android · iOS | Écart-type des Ko Android · iOS | Hors ligne | Verdict pour mesurer une UF |
|---|---|---|---:|---|---:|---:|---|---|---|---|
| Maestro 2.13.0 (`maestro/uf-consulter-une-tache.yaml`) | Apache-2.0 | Android, iOS, même fichier | 41 | ~2 min (`curl … \| bash`, Java 17+ requis) | 5/5 | 5/5 | 22 s · 48 s | 1 265 Ko · 0 Ko (moyenne 35 871 · 31 026 Ko) | oui | **Retenu** : un seul script pour les deux plateformes, rejeu identique sur iOS, à 2 vignettes près sur Android |
| Tests natifs (`UfConsulterUneTacheTest.kt` Compose UI test, `UfConsulterUneTacheUITests.swift` XCUITest) | Apache-2.0 (AndroidX) · Xcode (Apple, gratuit) | une plateforme par script | 29 · 27 | aucun (SDK Android, Xcode) | 5/5 | 5/5 | 4 s · 25 s | 2 219 Ko · 0 Ko (moyenne 41 638 · 34 489 Ko) | oui | **Pour la CI** : le plus rapide, déjà dans le projet ; sur Android, le défilement programmatique (`performScrollToNode`) charge un nombre variable de vignettes |
| Agent IA + MCP : omp 18.12 + mobile-mcp + `qwen3:8b` (Ollama, contexte 32k) | MIT (omp) · Apache-2.0 (mobile-mcp, Qwen3-8B) | Android, iOS, même consigne | 10 (consigne en français, `ai/prompts/4-agent-uf.md`) | quelques minutes : variante de modèle Ollama, profil omp, `npx` de mobile-mcp (omp déjà installé) | 2/5 | 2/5 | 160 s · 288 s (réussites) | 2 Ko · 7 337 Ko sur les réussites ; 7 986 · 11 169 Ko sur les 5 exécutions (9,7 à 35,6 Mo) | oui (modèle local ; `npx` télécharge mobile-mcp au premier lancement) | **Non fiable pour mesurer** : 4 réussites sur 10, et 3 « UF OK » annoncés alors que le détail n'a jamais été ouvert |

## Conclusion

1. Pour **mesurer** une UF, l'outil doit la rejouer à l'identique : Maestro le fait avec un seul fichier YAML pour Android et iOS ; sur iOS, les 5 exécutions donnent exactement le même nombre d'octets.
2. Les tests natifs sont les plus rapides et ne demandent aucune installation, mais leur défilement varie sur Android (écart-type de 2,2 Mo) : bons pour vérifier une UF en CI, à stabiliser avant de suivre un éco-budget.
3. L'agent IA local rejoue l'UF une fois sur deux à peine. Il prend 2,5 à 6 minutes, génère 500 à 1 000 tokens et appelle 10 à 13 outils par exécution, et sa trajectoire change à chaque fois (défilements, cellules ouvertes), donc les Ko mesurés aussi. Plus grave : il annonce « UF OK » même quand il a échoué. Il sert à **explorer** une app ou à écrire un premier flow, pas à mesurer.
4. Les outils se gênent : le serveur de mobile-mcp (`com.mobilenext.mobilecli.DeviceServer`) garde la main sur l'automatisation de l'émulateur pendant 30 min et empêche le pilote Android de Maestro de démarrer. Avant de relancer Maestro : `adb shell pkill -f com.mobilenext.mobilecli.DeviceServer`.
5. Tous les outils testés tournent hors ligne ; seules les commandes IA de Maestro (`assertWithAI`, `extractTextWithAI`) passent par Maestro Cloud et ne sont pas utilisées ici.

## Rejouer l'agent

```bash
# Une fois : qwen3:8b avec 32k de contexte (la liste des outils MCP fait ~7 500 tokens) et un profil omp isolé
printf 'FROM qwen3:8b\nPARAMETER num_ctx 32768\n' > Modelfile && ollama create qwen3-8b-32k -f Modelfile
mkdir -p ~/.omp/profiles/ecotp-agent/agent && cp ai/agent/models.yml ~/.omp/profiles/ecotp-agent/agent/
# Puis, backend de step0 démarré :
ai/run_agent_uf.sh android   # ou ios
```

Les traces complètes des 10 exécutions (événements JSON d'omp) sont dans `ai/outputs/agent/`. Deux réglages ont été nécessaires pour que le modèle appelle les outils : nommer les outils avec leur préfixe omp (`mcp__mobile_mcp_mobile_…`), et lui demander d'enchaîner les appels sans texte intermédiaire (sinon il s'arrête après la première vérification).
