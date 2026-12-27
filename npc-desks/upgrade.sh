#!/bin/bash
# ./upgrade.sh <desk> [blood]: makes a desk again on today's image, with its files and its conversations. Without "blood", its server runs on Node.
set -euo pipefail
cd "$(dirname "$0")"; [[ ${1:-} =~ ^[1-9]$ ]] || { sed -n 2p "$0"; exit 1; }
D=npc$1; K=backups/$D-$(date +%s); mkdir -p "$K"
# What the desk was started with stays, unless you say otherwise.
export NPC_LANGUAGE="${NPC_LANGUAGE:-$(docker inspect -f '{{range .Config.Env}}{{println .}}{{end}}' "$D" | sed -n 's/^NPC_LANGUAGE=//p' | tail -1)}"
export NPC_PROJECT="${NPC_PROJECT:-$(docker inspect -f '{{index .Config.Labels "npc-desk.project"}}' "$D")}"
[[ -d $NPC_PROJECT ]] || NPC_PROJECT=
docker stop -t 5 "$D" >/dev/null
docker cp -q "$D:/desk" "$K/"; docker cp -q "$D:/home/npc/.local/share/opencode" "$K/"
rm -f "$K/desk/.sanguine/server.json"; test -d "$K/desk/.sanguine"
./desk.sh stop "$1"
if [[ ${2:-} == blood ]]; then ./desk.sh blood "$1" >/dev/null; else ./desk.sh one "$1" >/dev/null; fi
docker exec "$D" opencode service stop >/dev/null 2>&1 || true
tar -C "$K/desk" -cf - . | docker exec -i "$D" tar -C /desk --no-same-owner --no-overwrite-dir -xf -
docker exec "$D" mkdir -p /home/npc/.local/share/opencode
tar -C "$K/opencode" -cf - . | docker exec -i "$D" tar -C /home/npc/.local/share/opencode --no-same-owner --no-overwrite-dir -xf -
docker restart -t 3 "$D" >/dev/null; sleep 3
# Old conversations move to the desk's model too.
docker exec "$D" sh -c 'for id in $(opencode api GET /api/session | jq -r ".data[].id"); do opencode api POST "/api/session/$id/model" -d "$(jq -n --arg m "$NPC_MODEL" "{model:{providerID:(\$m|split(\"/\")[0]),id:(\$m|split(\"/\")[1:]|join(\"/\"))}}")" >/dev/null; echo "$id"; done'
echo "$D done, copy kept in $K"
