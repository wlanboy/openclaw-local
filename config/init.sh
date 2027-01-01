#!/bin/sh
# Läuft im Container openclaw-config-init bei jedem `docker compose up`.
set -eu

src=/config-source
dst=/home/node/.openclaw

# config/openclaw.json hat Vorrang, sonst gilt die Ollama-Vorlage.
config="$src/openclaw.json"
[ -f "$config" ] || config="$src/openclaw-ollama.json"

# Nur übernehmen, wenn sich die Quelle geändert hat. So bleiben Änderungen,
# die OpenClaw selbst an openclaw.json vornimmt, über Neustarts erhalten.
sum=$(sha256sum "$config" | cut -d' ' -f1)
if [ ! -f "$dst/openclaw.json" ] || [ "$sum" != "$(cat "$dst/.config-source.sha256" 2>/dev/null)" ]; then
    cp "$config" "$dst/openclaw.json"
    echo "$sum" > "$dst/.config-source.sha256"
fi

if [ -f "$src/.env" ]; then
    cp "$src/.env" "$dst/.env"
    chmod 600 "$dst/.env"
fi

# OpenClaw läuft als node (uid 1000).
chown -R 1000:1000 "$dst"
