#!/usr/bin/env bash

set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

cd "$SCRIPT_DIR"

mkdir -p data/ollama
mkdir -p data/opencode
mkdir -p workspace

MODEL="${OLLAMA_MODEL:-gpt-oss:20b}"
MAX_RETRIES=300

COMPOSE_FILES=(-f docker-compose.yml)

compose() {
    docker compose "${COMPOSE_FILES[@]}" "$@"
}

echo "==> Validando configuração Docker..."
compose config -q

echo "==> Iniciando Ollama..."
compose up -d ollama

echo "==> Aguardando Ollama inicializar..."

for ((i=1; i<=MAX_RETRIES; i++)); do
    if compose exec -T ollama ollama list >/dev/null 2>&1; then
        break
    fi

    if [[ "$i" -eq "$MAX_RETRIES" ]]; then
        echo "ERRO: Ollama não inicializou dentro do tempo esperado."
        exit 1
    fi

    sleep 2
done

echo "==> Baixando/verificando modelo: ${MODEL}"
compose exec ollama ollama pull "$MODEL"

echo "==> Iniciando OpenCode..."
exec docker compose "${COMPOSE_FILES[@]}" run --rm opencode
