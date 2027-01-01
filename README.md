# OpenClaw Local – Lokale KI-Assistenten-Umgebung (offline)

OpenClaw Local ist eine vollständig offline laufende KI-Assistenten-Umgebung auf Basis von [OpenClaw](https://openclaw.ai) und Ollama.
Keine Cloud-Dienste, keine externen Abhängigkeiten — alle Daten bleiben lokal auf dem Rechner.

Das Setup kombiniert einen lokalen LLM-Server (Ollama) mit dem OpenClaw Gateway, das ein Web-Dashboard und eine API bereitstellt.

Das Schwesterprojekt [hermes-local](https://github.com/wlanboy/hermes-local) baut dasselbe Setup mit dem Hermes-Agenten (`nousresearch/hermes-agent`) auf. Dort laufen Dashboard und OpenAI-kompatible API auf getrennten Ports. Hier stellt der OpenClaw Gateway beides auf Port `18789` bereit, und das interaktive CLI läuft in einem eigenen Container `openclaw-cli`.

## Überblick

| Komponente | Beschreibung | Port |
|---|---|---|
| **Ollama** | Lokaler LLM-Server | `11434` |
| **OpenClaw Gateway** | KI-Agent + Web-Dashboard + API | `18789` |

Das Standard-Modell ist `qwen3.5:2b`. Zum RAM-Bedarf siehe [Modellvergleich](#modellvergleich).

## Voraussetzungen

- [Docker](https://docs.docker.com/get-docker/) und [Docker Compose](https://docs.docker.com/compose/install/)
- mindestens 10 GB freier Speicherplatz (das OpenClaw-Image belegt ca. 2,7 GB, `qwen3.5:2b` ebenfalls ca. 2,7 GB, dazu das Ollama-Image)

## Schritt-für-Schritt

### 1. Repository klonen

```bash
git clone <repo-url> openclaw-local
cd openclaw-local
```

### 2. Umgebungsvariablen anlegen

```bash
cp .env.example .env
cp config/.env.example config/.env
```

Konfiguration ist auf zwei Dateien aufgeteilt:

| Datei | Zweck |
|---|---|
| `.env` | Docker-Level: Image-Tag, Ports und Gateway-Token |
| `config/.env` | OpenClaw-intern: API-Keys und Messenger-Secrets |

Die `.env` enthält folgende Variablen:

| Variable | Beschreibung | Standardwert |
|---|---|---|
| `OPENCLAW_IMAGE` | Docker-Image für OpenClaw | `ghcr.io/openclaw/openclaw:latest` |
| `OLLAMA_TAG` | Docker-Image-Tag für Ollama | `latest` |
| `OPENCLAW_GATEWAY_TOKEN` | Auth-Token für Dashboard und API | *(leer, in Schritt 3 erzeugen)* |
| `OPENCLAW_GATEWAY_PORT` | Port des Web-Dashboards | `18789` |
| `OPENCLAW_HOST_IP` | Host-Adresse für den Gateway-Port | `127.0.0.1` |
| `OLLAMA_HOST_IP` | Host-Adresse für den Ollama-Port | `127.0.0.1` |
| `OPENCLAW_TZ` | Zeitzone | `Europe/Berlin` |

Modell-Provider API-Keys (Anthropic, OpenAI etc.) in `config/.env` eintragen. Das ist nur nötig, wenn kein Ollama verwendet wird. Die Datei wird bei jedem `docker compose up` in den Container kopiert.

Die Ports sind nur auf dem eigenen Rechner erreichbar. Für den Zugriff aus dem Netzwerk die `*_HOST_IP`-Variable auf `0.0.0.0` setzen. Ollama hat keine Anmeldung. Das Dashboard akzeptiert ohne weitere Konfiguration nur `localhost` und `127.0.0.1`, von einem anderen Rechner aus ist ein SSH-Tunnel der einfachste Weg: `ssh -L 18789:127.0.0.1:18789 <host>`.

### 3. Container starten

Zuerst das Gateway-Token erzeugen:

```bash
echo "OPENCLAW_GATEWAY_TOKEN=$(openssl rand -hex 32)" >> .env
```

**Mit Ollama** (lokaler LLM-Server):

```bash
docker compose --profile ollama up -d
```

**Ohne Ollama** (z. B. LM Studio läuft bereits lokal, oder Cloud-Modell über API-Key):

```bash
docker compose up -d
```

Beim ersten Start wird das OpenClaw-Image gepullt. Ohne eigene `config/openclaw.json` gilt die Ollama-Konfiguration.

### 4. Modell herunterladen (nur mit Ollama-Profil)

```bash
docker exec ollama ollama pull qwen3.5:2b
```

Für ein anderes Modell dieses laden und in `config/openclaw.json` unter `agents.defaults.model.primary` eintragen (siehe [Provider wechseln](#provider-wechseln)).

Das Modell wird in `~/.ollama` gespeichert und steht nach einem Neustart sofort zur Verfügung.

### 5. Dashboard öffnen

Einen einmaligen Anmelde-Link erzeugen:

```bash
docker compose exec openclaw-gateway node dist/index.js dashboard --json --browser-only
```

Den Wert von `browserUrl` innerhalb von zehn Minuten im Browser auf dem Docker-Host öffnen. Er ist ein Zugangsschlüssel, also nicht weitergeben. Wurde `OPENCLAW_GATEWAY_PORT` geändert, im Link `18789` an beiden Stellen durch den eigenen Port ersetzen.

## Provider wechseln

Zwei fertige Konfigurationen liegen im `config/`-Verzeichnis:

| Datei | Provider | Start |
|---|---|---|
| [config/openclaw-ollama.json](config/openclaw-ollama.json) | Ollama (Docker) | `docker compose --profile ollama up -d` |
| [config/openclaw-lmstudio.json](config/openclaw-lmstudio.json) | LM Studio (Host, Port 1234) | `docker compose up -d` |

Gewünschte Datei aktivieren:

```bash
# Ollama
cp config/openclaw-ollama.json config/openclaw.json
docker compose --profile ollama up -d

# LM Studio
cp config/openclaw-lmstudio.json config/openclaw.json
docker compose up -d
```

Lief das Gateway schon, danach neu starten:

```bash
docker compose restart openclaw-gateway
```

[config/init.sh](config/init.sh) übernimmt `config/openclaw.json` nur, wenn sich die Datei seit dem letzten Start geändert hat. Änderungen aus dem Dashboard bleiben so erhalten, werden aber beim nächsten Wechsel überschrieben.

## Interaktives CLI

Für einen Chat direkt im Terminal:

```bash
docker compose run --rm openclaw-cli chat
```

## Nützliche Befehle

```bash
# Logs anzeigen
docker compose logs -f openclaw-gateway

# Container neu starten
docker compose restart openclaw-gateway

# Alle Container stoppen
docker compose --profile ollama down

# Volumes löschen (setzt Konfiguration zurück)
docker compose --profile ollama down -v

# Verfügbare Modelle in Ollama anzeigen
docker exec ollama ollama list

# Health-Check
curl -fsS http://localhost:18789/healthz
```

## Modellvergleich

Download-Größen laut Ollama-Registry (Stand Januar 2027):

| Modell | Download |
|---|---|
| `qwen3.5:2b` | 2,7 GB |
| `qwen3.5:4b` | 3,3 GB |
| `gemma4:e2b` | 4,6 GB |
| `qwen3.5:9b` | 6,6 GB |

Der RAM-Bedarf liegt darüber und wächst mit der Kontextlänge. Nach dem Laden zeigt `docker exec ollama ollama ps` den tatsächlichen Verbrauch.
