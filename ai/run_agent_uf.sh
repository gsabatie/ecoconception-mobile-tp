#!/usr/bin/env bash
# Démo 4 / benchmark : un agent IA local rejoue l'UF « Consulter une tâche » via MCP.
# Hôte MCP : omp (https://github.com/can1357/oh-my-pi), serveur MCP : mobile-mcp (ai/agent/.omp/mcp.json),
# modèle : Ollama local. Affiche | plateforme | modèle | n° | succès | durée | appels d'outils | tokens | requêtes | Ko envoyés |.
#
# Usage : ai/run_agent_uf.sh <android|ios> [modèle omp, défaut ollama-local/qwen3-8b-32k] [n° d'exécution, défaut 1]
# Préparation (une fois) :
#   1. qwen3:8b avec un contexte de 32 768 tokens (la liste des outils MCP fait ~7 500 tokens) :
#      printf 'FROM qwen3:8b\nPARAMETER num_ctx 32768\n' > Modelfile && ollama create qwen3-8b-32k -f Modelfile
#   2. Profil omp isolé « ecotp-agent » : copier ai/agent/models.yml dans ~/.omp/profiles/ecotp-agent/agent/
set -euo pipefail

PLATFORM=${1:-}
MODEL=${2:-ollama-local/qwen3-8b-32k}
RUN=${3:-1}
if [[ $PLATFORM != android && $PLATFORM != ios ]]; then
  echo "Usage : ai/run_agent_uf.sh <android|ios> [modèle Ollama] [n°]" >&2
  exit 2
fi

ROOT=$(cd "$(dirname "$0")/.." && pwd)
API=${API:-http://localhost:3000}
if [[ -z ${DEVICE:-} ]]; then
  if [[ $PLATFORM == android ]]; then
    # mobile-mcp identifie un émulateur par le nom de son AVD (ecotp-api36), pas par son numéro adb.
    SERIAL=$(adb devices | awk 'NR > 1 && $2 == "device" { print $1; exit }')
    DEVICE=$(adb -s "$SERIAL" emu avd name 2>/dev/null | head -1 | tr -d '\r')
  else
    DEVICE=$(xcrun simctl list devices booted | grep -m1 'iPhone' | grep -oE '[0-9A-F-]{36}' || true)
  fi
fi
[[ -n $DEVICE ]] || { echo "Erreur : aucun appareil $PLATFORM démarré" >&2; exit 1; }

if [[ $PLATFORM == android ]]; then
  BACK="appuie sur le bouton BACK de l'appareil (mcp__mobile_mcp_mobile_press_button)"
else
  BACK="touche le bouton « Tâches » en haut à gauche de la barre de navigation"
fi
PROMPT=$(sed -e "s/{{DEVICE}}/$DEVICE/" -e "s/{{PLATFORM}}/$PLATFORM/" -e "s/{{BACK}}/$BACK/" "$ROOT/ai/prompts/4-agent-uf.md")
SYSTEM="Tu es un agent de test mobile. Tu pilotes un appareil uniquement avec les outils mcp__mobile_mcp_* du serveur MCP mobile-mcp. Agis pas à pas, vérifie l'écran après chaque action, réponds en français."

OUT="$ROOT/ai/outputs/agent/4-$(basename "$MODEL")-$PLATFORM-$RUN.jsonl"
mkdir -p "$(dirname "$OUT")"

curl -sf -X POST "$API/stats/reset" >/dev/null || { echo "Erreur : backend injoignable sur :3000" >&2; exit 1; }
START=$(date +%s)
set +e
omp --profile ecotp-agent -p --mode json --cwd "$ROOT/ai/agent" --model "$MODEL" \
  --no-tools --no-skills --no-rules --no-extensions --no-lsp --no-session --no-title \
  --approval-mode yolo --max-time 20m --system-prompt "$SYSTEM" "$PROMPT" > "$OUT" 2>&1
STATUS=$?
set -e
END=$(date +%s)
sleep 3
STATS=$(curl -sf "$API/stats")

python3 - "$PLATFORM" "$MODEL" "$RUN" "$STATUS" "$((END - START))" "$STATS" "$OUT" <<'PY'
import json, sys
platform, model, run, status, seconds, raw, out = sys.argv[1:8]
s = json.loads(raw)
answer, calls, tokens = "", 0, 0
for line in open(out, encoding="utf-8", errors="replace"):
    try:
        event = json.loads(line)
    except json.JSONDecodeError:
        continue
    if event.get("type") == "message_end" and event["message"].get("role") == "assistant":
        message = event["message"]
        tokens += message.get("usage", {}).get("output", 0)
        calls += sum(1 for c in message.get("content", []) if c.get("type") == "toolCall")
        text = "".join(c.get("text", "") for c in message.get("content", []) if c.get("type") == "text")
        if text.strip():
            answer = text.strip()
routes = s["byRoute"]
# L'UF est faite si le détail a été chargé et la liste rechargée au retour.
done = routes.get("GET /tasks/:id", {}).get("requests", 0) >= 1 and routes.get("GET /tasks", {}).get("requests", 0) >= 2
ok = status == "0" and "UF OK" in answer and done
ko = f"{s['bytesSent'] / 1024:.1f}".replace(".", ",")
print(f"| {platform} | {model} | #{run} | {'succès' if ok else 'échec'} | {seconds} s | {calls} appels d'outils | {tokens} tokens générés | {s['requests']} | {ko} |")
print(f"Réponse de l'agent : {answer[:300]}", file=sys.stderr)
PY
