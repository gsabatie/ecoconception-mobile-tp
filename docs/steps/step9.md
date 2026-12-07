# Étape 9 · Reporter les analytics

## Objectif

Ne plus réveiller la radio pour un événement d'analytics à chaque écran affiché.

## Levier

Les analytics ne sont pas demandés par l'utilisateur et ne sont pas urgents. L'app les stocke dans un fichier local et les envoie **en un seul lot**, plus tard, quand le téléphone est en Wi-Fi et en charge. On ne supprime pas l'information, on choisit le moment où la radio et la batterie la paient le moins cher.

## Consignes

| Où | Fichier | Changement |
|---|---|---|
| Backend | `backend/src/server.js` | `POST /analytics/batch` : tableau d'événements, `204` |
| Android | `data/Analytics.kt`, `data/AnalyticsWorker.kt`, `app/build.gradle.kts` | événements ajoutés à `analytics-events.json` ; `OneTimeWorkRequest` unique (`ExistingWorkPolicy.KEEP`) avec `NetworkType.UNMETERED`, `setRequiresCharging(true)` et 15 min de délai, qui envoie le lot puis le retire du fichier |
| iOS | `Network/Analytics.swift`, `EcoTPApp.swift`, `project.yml` | événements ajoutés à `analytics-events.json` (Application Support) ; `BGProcessingTaskRequest` (`requiresNetworkConnectivity`, `requiresExternalPower`, 15 min) soumise s'il n'y en a pas déjà une ; identifiant déclaré dans `BGTaskSchedulerPermittedIdentifiers`, mode d'arrière-plan `processing` |

## Mesurer

```bash
tools/measure.sh android   # ou ios : plus aucune ligne POST /analytics pendant l'UF
# Android : voir les événements en attente, puis forcer l'envoi du lot sans attendre 15 min
adb shell run-as fr.octo.ecotp cat files/analytics-events.json
adb shell cmd jobscheduler run -f -n androidx.work.systemjobscheduler fr.octo.ecotp 0
curl -s localhost:3000/stats    # une seule ligne POST /analytics/batch
```

Sur iOS, les événements en attente sont dans `Library/Application Support/analytics-events.json` du conteneur de l'app (`xcrun simctl get_app_container booted fr.octo.ecotp data`). Le simulateur ne lance pas les `BGProcessingTask` : l'envoi du lot se teste sur un iPhone, en pause dans le débogueur Xcode, avec `e -l objc -- (void)[[BGTaskScheduler sharedScheduler] _simulateLaunchForTaskWithIdentifier:@"fr.octo.ecotp.analytics"]`.

## Mesure attendue

| Plateforme | Requêtes | Ko envoyés | `POST /analytics` | Étape 8 |
|---|---:|---:|---:|---:|
| Android | 19 | 22,9 | 0 | 20 · 22,9 (2 `POST /analytics`) |
| iOS | 16 | 21,3 | 0 | 19 · 21,7 (3 `POST /analytics`) |

Plus aucun appel analytics pendant l'UF. Les 6 événements de deux passages sont partis en **une** requête `POST /analytics/batch` de 134 octets quand le job a été lancé (vérifié sur l'émulateur Android). Le gain en octets est faible ; le gain est en réveils de la radio, qui ne se mesurent pas en Ko mais en batterie (Power Profiler d'Android Studio, Power Profiler d'Instruments).
