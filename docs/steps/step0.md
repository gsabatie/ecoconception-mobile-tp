# Étape 0 · Le projet de départ

## Objectif

Mesurer l'UF « Consulter une tâche » sur l'app de départ, avant toute optimisation. Cette mesure sert de référence aux trois étapes suivantes.

## Ce que fait l'app

Un projet mobile avec un appel API simple :

- l'écran **Liste** appelle `GET /tasks`, qui renvoie les 120 tâches avec leur description complète (environ 500 Ko de JSON) ;
- l'écran **Détail** appelle `GET /tasks/:id` ;
- la liste est rechargée à chaque affichage, donc aussi au retour du détail.

| Où | Ce qui manque |
|---|---|
| Backend (`backend/src/server.js`) | Aucun en-tête `Cache-Control`, aucun ETag, aucune compression |
| Android (`data/AppGraph.kt`) | Ktor sans `HttpCache` : rien n'est gardé côté client |
| iOS (`Network/APIClient.swift`) | `urlCache = nil` et `.reloadIgnoringLocalCacheData` |

## Consignes

1. Démarrer le backend : `cd backend && npm install && npm start`.
2. Lancer l'app sur sa plateforme, jouer l'UF à la main et observer le bandeau vert (requêtes, Ko reçus, réponses servies par le cache).
3. Jouer l'UF avec Maestro : `tools/measure.sh android` ou `tools/measure.sh ios`.
4. Noter le nombre de requêtes et les Ko : c'est votre référence.

## Mesure attendue

| Plateforme | Requêtes | Ko envoyés par le serveur |
|---|---:|---:|
| Android | 3 | 1 001,3 |
| iOS | 3 | 1 001,3 |

Les deux `GET /tasks` font 997 Ko : la liste de 500 Ko est retéléchargée au retour du détail. Mesures du 9 décembre 2026 (émulateur Pixel 8 API 36, simulateur iPhone 17 iOS 27.0), identiques d'une exécution à l'autre.
