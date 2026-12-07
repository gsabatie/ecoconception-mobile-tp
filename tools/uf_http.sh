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

image_of() { echo $(( ($1 - 1) % 30 + 1 )); }

get() { curl "${CURL_OPTS[@]}" "$API$1"; }
event() { curl "${CURL_OPTS[@]}" -X POST -H 'Content-Type: application/json' -d "{\"event\":\"screen_view\",\"screen\":\"$1\"}" "$API/analytics"; }

# Étape 4 : la liste est revalidée avec son ETag (If-None-Match), comme le font les caches HTTP des apps.
# Étape 5 : la liste vient du BFF, nom de l'auteur inclus (plus d'appel /users).
# Étape 7 : seulement la première page.
LIST_PATH='/bff/task-list?page=1&size=20'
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
    get "/images/$(image_of "$id")?w=160&format=webp"   # étape 8 : vignette
  done
}

show_detail() {
  event detail
  get "/tasks/$1"
  get "/images/$(image_of "$1")?w=1080&format=webp"     # étape 8 : image du détail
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
