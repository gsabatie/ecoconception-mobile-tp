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

Médianes de `docs/mesures.md` (émulateur Pixel 8 API 36, simulateur iPhone 17 iOS 27.0, 7 décembre 2026).

| Plateforme | Requêtes | Ko envoyés | Étape précédente | App relancée (Ko) | Relancée, étape précédente |
|---|---:|---:|---:|---:|---:|
| Android | 20 | 23,4 | 23 · 23,8 | 0,4 | 0,8 |
| iOS | 16 | 21,3 | 19 · 21,7 | 0,4 | 0,8 |

Plus aucun `POST /analytics` pendant l'UF (3 à l'étape 8). Les 6 événements de deux passages partent en **une** requête `POST /analytics/batch` de 134 octets quand le job est lancé (vérifié sur l'émulateur Android). Le gain en octets est faible ; il est en réveils de la radio, qui se mesurent en batterie (Power Profiler d'Android Studio, Power Profiler d'Instruments), pas en Ko.
