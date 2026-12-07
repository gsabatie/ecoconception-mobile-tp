# Mesures de référence

UF « liste puis détail » (`maestro/uf-liste-detail.yaml`), mesurée côté serveur par `tools/measure.sh` (`GET /stats` : en-têtes + corps réellement envoyés, après compression). Mesures du 7 décembre 2026 : émulateur Pixel 8 API 36 (Google APIs), simulateur iPhone 17 iOS 27.0, backend local, Mac M4 24 Go. Android : médiane de 3 exécutions (le nombre de vignettes chargées pendant le défilement varie de quelques unités) ; iOS : médiane de 2 exécutions. « Relancée » = `FLOW=maestro/uf-relance.yaml`, app relancée sans effacer ses données, juste après une première UF.

| Étape | Levier | Android req. | Android Ko | iOS req. | iOS Ko | Relancée Android Ko | Relancée iOS Ko | 304 (Android) | `POST /analytics` (Android) | APK release Ko | .app release Ko |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `step0-depart` | App naïve (référence) | 64 | 34 485,5 | 57 | 31 025,8 | — | — | 0 | 3 | 1929 | 696 |
| `step1-cache-http` | Cache HTTP (max-age) + cache mémoire | 38 | 24 750,3 | 29 | 14 359,0 | — | — | 0 | 3 | 1945 | 696 |
| `step2-compression` | Compression gzip/Brotli | 38 | 24 356,4 | 29 | 13 964,9 | — | — | 0 | 3 | 1945 | 696 |
| `step3-cache-disque` | Cache disque | 32 | 17 424,2 | 29 | 13 964,9 | 1 266,5 | 109,9 | 0 | 3 | 1961 | 712 |
| `step4-revalidation-304` | ETag et revalidation 304 | 35 | 18 580,8 | 30 | 13 966,2 | 0,8 | 3,4 | 1 | 3 | 1961 | 712 |
| `step5-bff-agregation` | BFF : fin du N+1 | 21 | 17 423,4 | 18 | 13 964,0 | 0,8 | 1,0 | 1 | 3 | 1961 | 692 |
| `step6-payload-utile` | Payload réduit aux champs affichés | 22 | 18 471,8 | 18 | 13 857,0 | 0,8 | 0,8 | 1 | 3 | 1961 | 692 |
| `step7-pagination` | Pagination | 21 | 17 315,3 | 18 | 13 856,0 | 1 156,2 | 0,8 | 1 | 3 | 1961 | 760 |
| `step8-images` | Images redimensionnées en WebP | 23 | 23,8 | 19 | 21,7 | 0,8 | 0,8 | 1 | 3 | 1961 | 760 |
| `step9-report-analytics` | Analytics groupés (Wi-Fi + charge) | 20 | 23,4 | 16 | 21,3 | 0,4 | 0,4 | 1 | 0 | 2063 | 792 |

## Lecture

- De l'étape 0 à l'étape 8, l'UF passe de 34 485 Ko à 23,8 Ko sur Android et de 31 026 Ko à 21,7 Ko sur iOS (− 99,93 % et − 99,93 %).
- Les images pleine taille font plus de 95 % des octets jusqu'à l'étape 7 : tant que l'étape 8 n'est pas faite, les autres leviers se voient surtout en nombre de requêtes et dans le détail par route (`tools/measure.sh` l'écrit sur stderr).
- Étape 3 : rien ne change au premier passage ; le gain se voit app relancée (colonnes « Relancée »).
- Étape 4 : le retour sur la liste coûte une `304` au lieu d'un rechargement complet.
- Étape 9 : plus aucun `POST /analytics` pendant l'UF ; les événements partent plus tard en un `POST /analytics/batch`.

## Sorties brutes

| Branche | Plateforme | Flow | Requêtes | Ko envoyés |
|---|---|---|---:|---:|
| step0-depart | android | uf-liste-detail #1 | 62 | 34 485,0 |
| step0-depart | android | uf-liste-detail #2 | 64 | 34 485,5 |
| step0-depart | android | uf-liste-detail #3 | 67 | 36 795,8 |
| step0-depart | ios | uf-liste-detail #1 | 57 | 31 025,8 |
| step0-depart | ios | uf-liste-detail #2 | 57 | 31 025,8 |
| step1-cache-http | android | uf-liste-detail #1 | 38 | 24 750,3 |
| step1-cache-http | android | uf-liste-detail #2 | 38 | 25 905,1 | échec Maestro |
| step1-cache-http | android | uf-liste-detail #3 | 40 | 25 905,5 |
| step1-cache-http | ios | uf-liste-detail #1 | 29 | 14 359,0 |
| step1-cache-http | ios | uf-liste-detail #2 | 29 | 14 359,0 |
| step2-compression | android | uf-liste-detail #1 | 36 | 23 200,9 | échec Maestro |
| step2-compression | android | uf-liste-detail #2 | 38 | 24 356,4 |
| step2-compression | android | uf-liste-detail #3 | 38 | 25 511,0 | échec Maestro |
| step2-compression | ios | uf-liste-detail #1 | 29 | 13 964,9 |
| step2-compression | ios | uf-liste-detail #2 | 29 | 13 964,9 |
| step3-cache-disque | android | uf-liste-detail #1 | 32 | 17 424,2 |
| step3-cache-disque | android | uf-liste-detail #2 | 31 | 17 424,1 | échec Maestro |
| step3-cache-disque | android | uf-liste-detail #3 | 33 | 18 579,6 |
| step3-cache-disque | ios | uf-liste-detail #1 | 29 | 13 964,9 |
| step3-cache-disque | ios | uf-liste-detail #2 | 29 | 13 964,9 |
| step3-cache-disque | ios | uf-relance #1 | 12 | 109,9 |
| step3-cache-disque | android | uf-liste-detail #4 | 32 | 18 584,0 | échec Maestro |
| step3-cache-disque | android | uf-relance #1 | 17 | 1 266,5 |
| step4-revalidation-304 | android | uf-liste-detail #1 | 31 | 17 425,2 | échec Maestro |
| step4-revalidation-304 | android | uf-liste-detail #2 | 33 | 17 425,6 |
| step4-revalidation-304 | android | uf-liste-detail #3 | 35 | 18 580,8 |
| step4-revalidation-304 | ios | uf-liste-detail #1 | 30 | 13 966,2 |
| step4-revalidation-304 | ios | uf-liste-detail #2 | 30 | 13 966,2 |
| step4-revalidation-304 | ios | uf-relance #1 | 18 | 3,4 |
| step4-revalidation-304 | android | uf-liste-detail #4 | 34 | 18 581,0 |
| step4-revalidation-304 | android | uf-relance #1 | 5 | 0,8 |
| step5-bff-agregation | android | uf-liste-detail #1 | 21 | 17 423,4 |
| step5-bff-agregation | android | uf-liste-detail #2 | 21 | 17 423,4 |
| step5-bff-agregation | android | uf-liste-detail #3 | 21 | 17 423,4 |
| step5-bff-agregation | ios | uf-liste-detail #1 | 18 | 13 964,0 |
| step5-bff-agregation | ios | uf-liste-detail #2 | 18 | 13 964,0 |
| step5-bff-agregation | ios | uf-relance #1 | 6 | 1,0 |
| step5-bff-agregation | android | uf-liste-detail #4 | 22 | 18 578,2 |
| step5-bff-agregation | android | uf-relance #1 | 5 | 0,8 |
| step6-payload-utile | android | uf-liste-detail #1 | 21 | 17 316,4 |
| step6-payload-utile | android | uf-liste-detail #2 | 22 | 18 471,8 |
| step6-payload-utile | android | uf-liste-detail #3 | 22 | 20 781,2 | échec Maestro |
| step6-payload-utile | ios | uf-liste-detail #1 | 18 | 13 857,0 |
| step6-payload-utile | ios | uf-liste-detail #2 | 18 | 13 857,0 |
| step6-payload-utile | ios | uf-relance #1 | 5 | 0,8 |
| step6-payload-utile | android | uf-liste-detail #4 | 23 | 19 626,6 |
| step6-payload-utile | android | uf-relance #1 | 5 | 0,8 |
| step7-pagination | android | uf-liste-detail #1 | 21 | 17 315,3 |
| step7-pagination | android | uf-liste-detail #2 | 19 | 17 315,0 | échec Maestro |
| step7-pagination | android | uf-liste-detail #3 | 21 | 17 315,3 |
| step7-pagination | ios | uf-liste-detail #1 | 18 | 13 856,0 |
| step7-pagination | ios | uf-liste-detail #2 | 18 | 13 856,0 |
| step7-pagination | ios | uf-relance #1 | 5 | 0,8 |
| step7-pagination | android | uf-liste-detail #4 | 20 | 18 469,8 | échec Maestro |
| step7-pagination | android | uf-relance #1 | 6 | 1 156,2 |
| step8-images | android | uf-liste-detail #1 | 23 | 23,8 |
| step8-images | android | uf-liste-detail #2 | 23 | 23,8 |
| step8-images | android | uf-liste-detail #3 | 17 | 8,8 | échec Maestro |
| step8-images | ios | uf-liste-detail #1 | 19 | 21,7 |
| step8-images | ios | uf-liste-detail #2 | 19 | 21,7 |
| step8-images | ios | uf-relance #1 | 5 | 0,8 |
| step8-images | android | uf-liste-detail #4 | 23 | 23,8 |
| step8-images | android | uf-relance #1 | 5 | 0,8 |
| step9-report-analytics | android | uf-liste-detail #1 | 18 | 22,7 | échec Maestro |
| step9-report-analytics | android | uf-liste-detail #2 | 20 | 23,4 |
| step9-report-analytics | android | uf-liste-detail #3 | 18 | 22,7 | échec Maestro |
| step9-report-analytics | ios | uf-liste-detail #1 | 16 | 21,3 |
| step9-report-analytics | ios | uf-liste-detail #2 | 16 | 21,3 |
| step9-report-analytics | ios | uf-relance #1 | 2 | 0,4 |
| step9-report-analytics | android | uf-liste-detail #4 | 20 | 23,4 |
| step9-report-analytics | android | uf-relance #1 | 2 | 0,4 |
