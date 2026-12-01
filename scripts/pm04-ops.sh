#!/usr/bin/env bash
# Rotinas de operação da aplicação, executadas na VM de aplicação
# (via Azure Run Command). Não imprime credenciais.
set -Eeuo pipefail

ACTION="${1:-health}"
cd /opt/todo-app

case "$ACTION" in
  health)
    echo "== Contêineres"
    docker compose -f docker-compose.azure.yaml ps
    echo "== API /health (interna)"
    docker exec todo-backend node -e "require('http').get('http://localhost:5000/health', r => { let d=''; r.on('data', c => d+=c); r.on('end', () => console.log(r.statusCode, d)); }).on('error', e => { console.error(e.message); process.exit(1); })"
    echo "PM04_OPS_HEALTH_OK"
    ;;
  restart)
    docker compose -f docker-compose.azure.yaml restart backend frontend
    echo "PM04_OPS_RESTART_OK"
    ;;
  logs)
    docker compose -f docker-compose.azure.yaml logs --tail 100 backend frontend caddy
    ;;
  *)
    echo "Ação inválida: $ACTION (use health, restart ou logs)"
    exit 2
    ;;
esac
