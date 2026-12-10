#!/usr/bin/env bash
# Rejoue en curl les appels HTTP de l'UF « Consulter une tâche » de la branche courante,
# sans appareil ni cache client (utilisé par la CI). Affiche le nombre d'appels et les octets
# envoyés par le serveur (lus dans /stats).
#
# Usage : tools/uf_http.sh   (backend démarré sur API, défaut http://localhost:3000)
set -euo pipefail

API=${API:-http://localhost:3000}
# Étape 2 : le client annonce gzip/br, comme OkHttp et URLSession.
CURL_OPTS=(-s -o /dev/null --compressed)

get() { curl "${CURL_OPTS[@]}" "$API$1"; }

if ! curl -sf -X POST "$API/stats/reset" >/dev/null; then
  echo "Erreur : backend injoignable sur $API" >&2
  exit 1
fi

get /tasks      # liste
get /tasks/3    # détail de la 3e tâche
# Étape 3 : sans cache client, on simule une copie expirée : le retour revalide la liste avec son ETag.
ETAG=$(curl -s --compressed -o /dev/null -D - "$API/tasks" | awk -F': ' 'tolower($1) == "etag" { print $2 }' | tr -d '\r')
curl -sf -X POST "$API/stats/reset" >/dev/null
get /tasks
get /tasks/3
curl "${CURL_OPTS[@]}" -H "If-None-Match: $ETAG" "$API/tasks"   # retour à la liste : 304

STATS=$(curl -sf "$API/stats")
python3 - "$STATS" <<'PY'
import json, sys

stats = json.loads(sys.argv[1])
print(f"UF rejouée en HTTP : {stats['requests']} appels, {stats['bytesSent'] / 1024:.1f} Ko envoyés par le serveur")
for route, e in sorted(stats["byRoute"].items(), key=lambda kv: -kv[1]["bytesSent"]):
    print(f"  {route:<24} {e['requests']:>4} req. {e['bytesSent'] / 1024:>10.1f} Ko  ({e.get('notModified', 0)} × 304)")
PY
