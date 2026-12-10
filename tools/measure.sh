#!/usr/bin/env bash
# Mesure de l'UF « Consulter une tâche » côté serveur.
# Remet à zéro /stats, joue le flow Maestro sur la plateforme choisie, lit /stats et affiche
# une ligne Markdown : | branche | plateforme | requêtes | Ko envoyés |
# Le détail par route est écrit sur stderr.
#
# Usage : [FLOW=maestro/uf-relance.yaml] tools/measure.sh <android|ios>
# Variables : API (défaut http://localhost:3000), APP_ID (défaut fr.octo.ecotp),
#             DEVICE (défaut : premier émulateur adb ou premier simulateur iPhone démarré),
#             FLOW (défaut maestro/uf-consulter-une-tache.yaml ; maestro/uf-relance.yaml garde les données de l'app)
set -euo pipefail

PLATFORM=${1:-}
if [[ $PLATFORM != android && $PLATFORM != ios ]]; then
  echo "Usage : tools/measure.sh <android|ios>" >&2
  exit 2
fi

API=${API:-http://localhost:3000}
APP_ID=${APP_ID:-fr.octo.ecotp}
ROOT=$(cd "$(dirname "$0")/.." && pwd)
FLOW=${FLOW:-maestro/uf-consulter-une-tache.yaml}
if [[ ! -f $ROOT/$FLOW ]]; then
  echo "Erreur : flow Maestro introuvable : $FLOW" >&2
  exit 2
fi
MAESTRO=$(command -v maestro || echo "$HOME/.maestro/bin/maestro")
if [[ -z ${DEVICE:-} ]]; then
  if [[ $PLATFORM == android ]]; then
    DEVICE=$(adb devices | awk 'NR > 1 && $2 == "device" { print $1; exit }')
  else
    DEVICE=$(xcrun simctl list devices booted | grep -m1 'iPhone' | grep -oE '[0-9A-F-]{36}' || true)
  fi
fi
if [[ -z $DEVICE ]]; then
  echo "Erreur : aucun appareil $PLATFORM démarré" >&2
  exit 1
fi

if ! curl -sf -X POST "$API/stats/reset" >/dev/null; then
  echo "Erreur : backend injoignable sur :3000" >&2
  exit 1
fi

"$MAESTRO" --device "$DEVICE" test -e APP_ID="$APP_ID" "$ROOT/$FLOW" >&2
# Laisse se terminer les requêtes encore en vol.
sleep 3

STATS=$(curl -sf "$API/stats")
BRANCH=$(git -C "$ROOT" rev-parse --abbrev-ref HEAD)

python3 - "$BRANCH" "$PLATFORM" "$STATS" <<'PY'
import json, sys

branch, platform, raw = sys.argv[1:4]
stats = json.loads(raw)
for route, entry in sorted(stats["byRoute"].items(), key=lambda kv: -kv[1]["bytesSent"]):
    print(f"  {route:<24} {entry['requests']:>4} req. {entry['bytesSent'] / 1024:>10.1f} Ko"
          f"  ({entry.get('notModified', 0)} × 304)", file=sys.stderr)
ko = f"{stats['bytesSent'] / 1024:.1f}".replace(".", ",")
print(f"| {branch} | {platform} | {stats['requests']} | {ko} |")
PY
