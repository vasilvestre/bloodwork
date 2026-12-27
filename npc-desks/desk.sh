#!/bin/bash
# ./desk.sh start [how many, 1-9] | one <desk> | blood <desk> | list | mission <desk> <file> [folder] | rerun <desk> <folder> | link <desk> | reports <desk> <mission> | events [desk] | news | log <desk> | stop <desk>
set -euo pipefail
# The project the desk works for, only for Work OS to know where to seat it. The desk cannot see the folder.
PROJECT=
if [[ -n ${NPC_PROJECT:-} ]]; then [[ -d $NPC_PROJECT ]] || { echo "NPC_PROJECT: no folder $NPC_PROJECT" >&2; exit 1; }; PROJECT=$(realpath -s "$NPC_PROJECT"); export NPC_PROJECT=$PROJECT; fi
cd "$(dirname "$0")"
ALLOW="opencode.ai models.dev github.com api.github.com raw.githubusercontent.com codeload.github.com github.githubassets.com avatars.githubusercontent.com registry.npmjs.org cache.nixos.org"
# NPC_ONLY_MODEL=1 makes a desk that reaches the model and nothing else: no page, no package.
[[ -z ${NPC_ONLY_MODEL:-} ]] || ALLOW="opencode.ai models.dev"
WALLS=(--cap-drop ALL --security-opt no-new-privileges --pids-limit 1024)
# An opencode Go key, one line, readable by you only. Without it the desks use the free models, which have a small quota.
KEY=${NPC_KEY_FILE:-$HOME/.config/npc-desks/go.key}
GATE_KEY=()
if [[ -s $KEY ]]; then GATE_KEY=(--user "$(id -u)" -v "$(realpath "$KEY"):/run/go.key:ro" -e KEY_FILE=/run/go.key); NPC_MODEL=${NPC_MODEL:-counter/iceman-contributor-free}; fi
desk() { [[ ${1:-} =~ ^[1-9]$ ]] || { echo "Which desk? 1 to 9" >&2; exit 1; }; N=$1 D=npc$1 PORT=$((7400 + $1)) NET=172.30.$((90 + $1)); HOST=npc$1.${DESK_DOMAIN:-localhost}:$PORT; }
# A mission is named after its file: fix-login.md is "fix-login", here, on the desk and in reports/.
named() { M=$(basename "${1:-}" .md); [[ $M =~ ^[A-Za-z0-9][A-Za-z0-9._-]{0,60}$ ]] || { echo "Which mission? Letters, digits, dot, dash" >&2; exit 1; }; }
# The language the employees use with you. It goes into a sed command on the desk, hence the check.
[[ ${NPC_LANGUAGE:=English} =~ ^[A-Za-z\ -]+$ ]] || { echo "NPC_LANGUAGE: letters only, such as French" >&2; exit 1; }
# Lines from a desk are data from a stranger: only those that fit the format pass, with the name of the desk added here.
check_events() { LC_ALL=C.UTF-8 grep -aE '^\{"v":1,"time":"[0-9TZ:.-]{24}","mission":"[A-Za-z0-9][A-Za-z0-9._-]*","event":"(received|started|needs_you|report_ready|failed)","note":"[^"\\[:cntrl:]]*"\}$' | sed "s/^{\"v\":1,/&\"desk\":\"$1\",/" || true; }
events() { docker exec "$1" tail -c 1000000 /desk/.events.jsonl 2>/dev/null </dev/null | check_events "$1" || true; }
# The files at the top of a folder here, copied to a folder on the desk.
put() { docker exec "$D" mkdir -p "$2"; local f; for f in "$1"/*; do [[ -f $f && $(basename "$f") =~ ^[A-Za-z0-9_][A-Za-z0-9._-]*$ ]] || continue; docker exec -i "$D" sh -c 'cat > "$1"' sh "$2/$(basename "$f")" < "$f"; done; }
up() {
  desk "$1"
  if docker container inspect "$D" >/dev/null 2>&1; then docker start "$D-gate" "$D" >/dev/null; "$0" link "$N"; return; fi
  # One network per desk, so desks cannot reach each other.
  # Internal: no route out. Isolated: the host has no address on this network, so its services are out of reach too.
  docker network inspect "$D" >/dev/null 2>&1 || docker network create --internal --subnet $NET.0/24 -o com.docker.network.bridge.gateway_mode_ipv4=isolated "$D" >/dev/null
  docker create --name "$D-gate" "${WALLS[@]}" --memory 256m -p 127.0.0.1:$PORT:$PORT -e PORT=$PORT "${GATE_KEY[@]}" -e DESK=$NET.3 -e ALLOW="$ALLOW" npc-desk node /opt/npc/gate.mjs gate >/dev/null
  docker network connect --ip $NET.2 "$D" "$D-gate"
  docker start "$D-gate" >/dev/null
  # Every allowed name points to the gate; any other name does not resolve.
  local hosts=(--add-host "counter:$NET.2") h; for h in $ALLOW; do hosts+=(--add-host "$h:$NET.2"); done
  # Work OS finds the desks by this label, whose value is the address your browser opens.
  docker run -d --init --name "$D" --label "npc-desk.url=http://$HOST" --label "npc-desk.project=$PROJECT" "${WALLS[@]}" --memory 3g --cpus 4 --network "$D" --ip $NET.3 "${hosts[@]}" -e PORT=$PORT -e DESK_HOST="$HOST" ${NPC_MODEL:+-e NPC_MODEL="$NPC_MODEL"} ${NPC_TUI:+-e NPC_TUI="$NPC_TUI"} -e NPC_LANGUAGE="$NPC_LANGUAGE" "${IMAGE:-npc-desk}" >/dev/null
  for _ in $(seq 50); do [[ -n $("$0" link "$N") ]] && break; sleep .2; done
  "$0" link "$N"
}
case "${1:-}" in
start) n=${2:-1}; desk "$n"; docker build -q -t npc-desk . >/dev/null; for i in $(seq "$n"); do up "$i"; done ;;
one) desk "${2:-}"; [[ -n ${IMAGE:-} ]] || docker build -q -t npc-desk . >/dev/null; up "$N" ;;
# A new desk whose server and tools are in Blood. An existing desk keeps what it has: stop it first, which erases it.
blood) desk "${2:-}"; [[ -x blood/bin/npc-helper ]] || blood/build.sh; docker build -q -t npc-desk . >/dev/null; docker build -q -t npc-desk-blood -f blood/Dockerfile . >/dev/null; IMAGE=npc-desk-blood up "$N" ;;
list) docker ps --filter label=npc-desk.url --format '{{.Names}}	{{.Status}}' | sort ;;
# Its own host name, so its cookie never meets the one of another desk.
link) desk "${2:-}"; t=$(docker logs "$D" 2>&1 | grep -o '?token=[A-Za-z0-9_-]*' | tail -1) || true; [[ -z $t ]] || echo "http://$HOST/$t" ;;
mission) desk "${2:-}"; named "${3:-}"; [[ -f $3 && -s $3 && $(stat -c %s "$3") -le 100000 ]] || { echo "No mission in $3 (a text file, 100 kB at most)" >&2; exit 1; }
  [[ -z ${4:-} || -d $4 ]] || { echo "No folder $4" >&2; exit 1; }
  docker exec "$D" sh -c "command -v npc-helper" >/dev/null || { echo "$D has an older image: ./upgrade.sh $N" >&2; exit 1; }
  docker exec "$D" test ! -e "/desk/$M" || { echo "$D already has a mission named $M: rename the file" >&2; exit 1; }
  docker exec -i "$D" sh -c 'mkdir "/desk/$1" && cat > "/desk/$1/mission.md"' sh "$M" < "$3"; [[ -z ${4:-} ]] || put "$4" "/desk/$M/attached"; docker exec "$D" npc-helper received "$M"; docker exec "$D" mission "$M" ;;
# Runs the check.sh of a folder on a desk, without its employee. The last line says how it ended.
rerun) desk "${2:-}"; [[ -f ${3:-}/check.sh ]] || { echo "No check.sh in ${3:-}" >&2; exit 1; }; put "$3" /desk/rerun
  docker exec "$D" sh -c 'cd /desk/rerun && timeout -k 5 600 bash check.sh >/tmp/rerun.out 2>&1 </dev/null; code=$?; head -c 100000 /tmp/rerun.out; printf "\nexit %s\n" "$code"' ;;
# Read through the container: a planted symlink then resolves inside it, never on this machine.
reports) desk "${2:-}"; named "${3:-}"; mkdir -p "reports/$M"
  docker exec "$D" find "/desk/$M" -maxdepth 1 -type f -printf '%f\n' | grep -E '^[A-Za-z0-9_][A-Za-z0-9._-]*$' | head -n 100 | while read -r f; do docker exec "$D" head -c 20000000 "/desk/$M/$f" </dev/null > "reports/$M/$f"; echo "reports/$M/$f"; done ;;
events) if [[ -n ${2:-} ]]; then desk "$2"; events "$D"; else "$0" list | cut -f1 | while read -r d; do events "$d"; done; fi ;;
# The last event of each mission, when it is one for you. One "- " line each, which the messenger of Work OS reads as it is.
news) "$0" events | sed -E 's/^\{"v":1,"desk":"([^"]*)","time":"[^"]*","mission":"([^"]*)","event":"([^"]*)","note":"([^"]*)"\}$/\1\t\2\t\3\t\4/' | awk -F'\t' '{ k = $1 FS $2; if (!(k in e)) o[++n] = k; e[k] = $3; t[k] = $4 }
  END { say["report_ready"] = "report ready"; say["needs_you"] = "needs you"; say["failed"] = "failed"; for (i = 1; i <= n; i++) { k = o[i]; split(k, p, FS); if (e[k] in say) print "- " p[1] ", " p[2] ": " say[e[k]] (e[k] == "failed" ? ", " t[k] : "") } }' ;;
check-events) check_events "$2" ;;
log) desk "${2:-}"; docker logs "$D-gate" ;;
stop) desk "${2:-}"; docker rm -f "$D" "$D-gate" >/dev/null; docker network rm "$D" >/dev/null ;;
*) sed -n 2p "$0"; exit 1 ;;
esac
