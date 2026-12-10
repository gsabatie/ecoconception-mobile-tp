# Mesures de référence

UF « Consulter une tâche » (`maestro/uf-consulter-une-tache.yaml`), mesurée côté serveur par `tools/measure.sh` (`GET /stats` : en-têtes + corps réellement envoyés, après compression). Mesures du 9 décembre 2026 : émulateur Pixel 8 API 36 (Google APIs), simulateur iPhone 17 iOS 27.0, backend local, Mac M4 24 Go. 3 exécutions sur Android et 2 sur iOS par étape : elles donnent toutes exactement les mêmes valeurs.

« App relancée » = `FLOW=maestro/uf-relance.yaml tools/measure.sh …` : l'app est tuée puis relancée sans effacer ses données, juste après une première UF.

| Étape | Levier | Android : requêtes · Ko | iOS : requêtes · Ko | App relancée, Android · iOS | APK release | `.app` release |
|---|---|---:|---:|---|---:|---:|
| `step0-depart` | Projet de départ | 3 · 1 001,3 | 3 · 1 001,3 | — | 1 831 Ko | 544 Ko |
| `step1-cache-http` | `max-age` 20 min, cache mémoire | 2 · 502,9 | 2 · 502,9 | — | 1 847 Ko | 544 Ko |
| `step2-compression` | Compression gzip/Brotli | 2 · 109,7 | 2 · 109,7 | 2 · 109,7 Ko · 2 · 109,7 Ko | 1 847 Ko | 544 Ko |
| `step3-setup-client` | ETag, 304, cache disque | 2 · 109,7 | 2 · 109,7 | **0 · 0 Ko** · **0 · 0 Ko** | 1 847 Ko | 544 Ko |

Étape 3 avec `MAX_AGE=10 npm start` (réponses périmées après 10 s), app relancée 15 s après la première UF : Android 2 requêtes, toutes en `304`, 0,4 Ko ; iOS 3 requêtes, toutes en `304`, 0,6 Ko.

## Lecture

- Étape 1 : la liste n'est plus retéléchargée au retour du détail, − 50 %.
- Étape 2 : `GET /tasks` passe de 499 Ko à 108 Ko et `GET /tasks/:id` de 4,4 Ko à 1,6 Ko. L'UF passe à 110 Ko, − 89 % depuis l'étape 0.
- Étape 3 : rien ne change au premier passage. Le gain est au redémarrage : sans cache disque (étape 2), la liste repart du réseau ; avec, l'app relancée dans les 20 minutes n'appelle plus le serveur. Une fois les réponses périmées, le client revalide avec l'ETag et le serveur répond `304`, sans corps.
- À l'étape 2, l'app relancée recharge la liste et le détail sur les deux plateformes : 2 requêtes, 109,7 Ko (mesuré 7 fois sur Android le 10 décembre 2026, code apprenant et solution).

## Version bonus

Les mesures des branches `bonus/*` (app avec images, 10 étapes) sont dans `docs/mesures.md` de la branche `bonus/step9-report-analytics`.
