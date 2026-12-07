#!/usr/bin/env bash
# Démo IA locale : assemble le prompt n, l'envoie à un modèle Ollama local et enregistre
# la réponse et les statistiques (--verbose : eval count, eval rate, total duration).
#
# Usage : ai/run_demo.sh <1|2|3> <modèle Ollama>   ex. ai/run_demo.sh 1 qwen3:8b
# Sortie : ai/outputs/<n>-<modèle sans « : »>.txt
set -euo pipefail

N=${1:-}
MODEL=${2:-}
if [[ ! $N =~ ^[123]$ || -z $MODEL ]]; then
  echo "Usage : ai/run_demo.sh <1|2|3> <modèle Ollama>" >&2
  exit 2
fi

ROOT=$(cd "$(dirname "$0")/.." && pwd)
PROMPT_FILE=$(ls "$ROOT"/ai/prompts/"$N"-*.md)
OUT="$ROOT/ai/outputs/$N-${MODEL//:/}.txt"
mkdir -p "$ROOT/ai/outputs"

# Code de référence : toujours celui de l'étape 0 (point de départ du dojo).
code_of() {
  git -C "$ROOT" show "step0-depart:$1" 2>/dev/null || cat "$ROOT/$1"
}

prompt() {
  case $N in
    1) cat "$PROMPT_FILE" ;;
    2)
      local analyse
      analyse=$(python3 "$ROOT/tools/analyse_uf.py" "$ROOT/tools/fixtures/exemple.har")
      ANALYSE="$analyse" python3 -c 'import os, sys; print(sys.stdin.read().replace("{{ANALYSE}}", os.environ["ANALYSE"]))' <"$PROMPT_FILE"
      ;;
    3)
      local code=""
      for f in android/app/src/main/java/fr/octo/ecotp/data/AppGraph.kt \
               android/app/src/main/java/fr/octo/ecotp/ui/ListScreen.kt \
               ios/EcoTP/Network/APIClient.swift \
               ios/EcoTP/Views/TaskListView.swift; do
        code+=$'\n'"--- $f ---"$'\n'"$(code_of "$f")"$'\n'
      done
      CODE="$code" python3 -c 'import os, sys; print(sys.stdin.read().replace("{{CODE}}", os.environ["CODE"]))' <"$PROMPT_FILE"
      ;;
  esac
}

THINK=(--think=false)
if ! ollama run --help 2>&1 | grep -q -- '--think'; then
  THINK=()
fi

# Ollama affiche un spinner (séquences ANSI et caractères braille) sur stderr : on le retire de la sortie.
strip_spinner() {
  python3 -u -c '
import re, sys
ansi = re.compile(r"\x1b\[[0-9;?]*[A-Za-z]|[\u2800-\u28ff] ?")
for line in sys.stdin:
    print(ansi.sub("", line), end="", flush=True)
'
}

{
  echo "# Démo $N · modèle $MODEL · $(date '+%Y-%m-%d %H:%M')"
  echo
  if [[ ${#THINK[@]} -eq 0 ]]; then
    { echo "/no_think"; prompt; } | ollama run "$MODEL" --nowordwrap --verbose 2>&1
  else
    prompt | ollama run "$MODEL" "${THINK[@]}" --nowordwrap --verbose 2>&1
  fi
} | strip_spinner | tee "$OUT"

echo >&2
echo "Sortie enregistrée dans ${OUT#"$ROOT"/}" >&2
