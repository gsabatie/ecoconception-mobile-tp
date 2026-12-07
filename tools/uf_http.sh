#!/usr/bin/env bash
# Rejoue en curl les appels HTTP de l'UF « liste puis détail » de la branche courante,
# sans appareil ni cache client (utilisé par la CI). Affiche le nombre d'appels et les octets
# envoyés par le serveur (lus dans /stats).
#
# Usage : tools/uf_http.sh   (backend démarré sur API, défaut http://localhost:3000)
set -euo pipefail

API=${API:-http://localhost:3000}
# Cellules affichées pendant l'UF (défilement jusqu'à la 10e tâche).
VISIBLE=10
# Étape 2 : le client annonce gzip/br comme le font OkHttp et URLSession.
CURL_OPTS=(-s -o /dev/null --compressed)

author_of() { echo $(( ($1 * 5) % 12 + 1 )); }
image_of() { echo $(( ($1 - 1) % 30 + 1 )); }

get() { curl "${CURL_OPTS[@]}" "$API$1"; }
event() { curl "${CURL_OPTS[@]}" -X POST -H 'Content-Type: application/json' -d "{\"event\":\"screen_view\",\"screen\":\"$1\"}" "$API/analytics"; }

# Étape 4 : la liste est revalidée avec son ETag (If-None-Match), comme le font les caches HTTP des apps.
LIST_PATH=/tasks
LIST_ETAG=""
get_list() {
  if [[ -z $LIST_ETAG ]]; then
    LIST_ETAG=$(curl -s --compressed -o /dev/null -D - "$API$LIST_PATH" | awk -F': ' 'tolower($1) == "etag" { print $2 }' | tr -d '\r')
  else
    curl "${CURL_OPTS[@]}" -H "If-None-Match: $LIST_ETAG" "$API$LIST_PATH"
  fi
}

show_list() {
  event list
  get_list
  for id in $(seq 1 "$VISIBLE"); do
    get "/users/$(author_of "$id")"
    get "/images/$(image_of "$id")"
  done
}

show_detail() {
  event detail
  get "/tasks/$1"
  get "/images/$(image_of "$1")"
}

if ! curl -sf -X POST "$API/stats/reset" >/dev/null; then
  echo "Erreur : backend injoignable sur $API" >&2
  exit 1
fi

show_list
show_detail 3
show_list

STATS=$(curl -sf "$API/stats")
python3 - "$STATS" <<'PY'
import json, sys

stats = json.loads(sys.argv[1])
print(f"UF rejouée en HTTP : {stats['requests']} appels, {stats['bytesSent'] / 1024:.1f} Ko envoyés par le serveur")
for route, e in sorted(stats["byRoute"].items(), key=lambda kv: -kv[1]["bytesSent"]):
    print(f"  {route:<24} {e['requests']:>4} req. {e['bytesSent'] / 1024:>10.1f} Ko")
PY
