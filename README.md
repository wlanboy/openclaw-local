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

Das Standard-Modell ist `qwen3.5:4b` — CPU-tauglich und benötigt ca. 3 GB RAM.

## Voraussetzungen

- [Docker](https://docs.docker.com/get-docker/) und [Docker Compose](https://docs.docker.com/compose/install/)
- ca. 5 GB freier Speicherplatz (Modell + Images)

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
| `.env` | Docker-Level — Image-Tag, Port und Gateway-Token |
| `config/.env` | OpenClaw-intern — API-Keys und Messenger-Secrets |

Die `.env` enthält folgende Variablen:

| Variable | Beschreibung | Standardwert |
|---|---|---|
| `OPENCLAW_IMAGE` | Docker-Image für OpenClaw | `ghcr.io/openclaw/openclaw:latest` |
| `OLLAMA_TAG` | Docker-Image-Tag für Ollama | `latest` |
| `OPENCLAW_GATEWAY_TOKEN` | Auth-Token (leer = auto-generiert) | *(leer)* |
| `OPENCLAW_GATEWAY_PORT` | Port des Web-Dashboards | `18789` |
| `OPENCLAW_TZ` | Zeitzone | `Europe/Berlin` |

Modell-Provider API-Keys (Anthropic, OpenAI etc.) in `config/.env` eintragen — nur notwendig, wenn kein Ollama verwendet wird.

### 3. Container starten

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

Beim ersten Start wird das OpenClaw-Image gepullt (~500 MB).

### 4. Modell herunterladen (nur mit Ollama-Profil)

```bash
docker exec ollama ollama pull qwen3.5:2b
docker exec ollama ollama pull qwen3.5:4b
docker exec ollama ollama pull qwen3.5:9b
docker exec ollama ollama pull google/gemma-4-e2b
```

Das Modell wird in `~/.ollama` gespeichert und steht nach einem Neustart sofort zur Verfügung.

### 5. Dashboard öffnen

```
http://localhost:18789
```

Beim ersten Start führt OpenClaw durch ein kurzes Onboarding zur Konfiguration des Modell-Providers.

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

Nach dem Kopieren den Container neu starten, falls er bereits läuft:

```bash
docker compose restart openclaw-gateway
```

## Interaktives CLI

Für einen Chat direkt im Terminal:

```bash
docker exec -it openclaw-cli node dist/index.js chat
```

## Nützliche Befehle

```bash
# Logs anzeigen
docker compose logs -f openclaw-gateway

# Container neu starten
docker compose restart openclaw-gateway

# Alle Container stoppen
docker compose down

# Volumes löschen (setzt Konfiguration zurück)
docker compose down -v

# Verfügbare Modelle in Ollama anzeigen
docker exec ollama ollama list

# Health-Check
curl -fsS http://localhost:18789/healthz
```

## Modellvergleich

Alle Werte für Q4_K_M-Quantisierung bei vollem 128K Kontext. RAM-Werte schließen Modellgewichte, KV-Cache und Ollama-Overhead ein.

| Modell | Parameter | Gewichte | KV-Cache (128K) | RAM gesamt | CPU-tauglich |
|---|---|---|---|---|---|
| `google/gemma-4-e2b` | 2B | ~1,3 GB | ~4 GB | ~6 GB | langsam |
| `qwen3.5:2b` | 2B | ~1,4 GB | ~6 GB | ~8 GB | langsam |
| `qwen3.5:4b` | 4B | ~2,5 GB | ~10 GB | ~13 GB | ✗ |
| `qwen3.5:9b` | 9B | ~5,5 GB | ~18 GB | ~24 GB | ✗ |
