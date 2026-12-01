
#!/usr/bin/env bash
[ -n "${BASH_VERSION:-}" ] || exec /bin/bash "$0" "$@"

set -Eeuo pipefail

TARGET_SHA="${arg1:-${1:-}}"
SERVER_ROLE="${arg2:-${2:-}}"
APP_DOMAIN="${arg3:-${3:-}}"
DB_IP="${arg4:-${4:-}}"
MONGO_VARS_B64="${arg5:-${5:-}}"

[[ "$TARGET_SHA" =~ ^[0-9a-f]{40}$ ]] || exit 2
[[ "$SERVER_ROLE" == "app" || "$SERVER_ROLE" == "db" ]] || exit 2
[[ "$APP_DOMAIN" =~ ^[0-9-]+\.sslip\.io$ ]] || exit 2
[[ "$DB_IP" =~ ^[0-9.]+$ ]] || exit 2
[[ -n "$MONGO_VARS_B64" ]] || exit 2

export DEBIAN_FRONTEND=noninteractive

echo "Preparando servidor: $SERVER_ROLE"

if ! command -v ansible-playbook >/dev/null 2>&1 ||
   ! command -v git >/dev/null 2>&1; then
  apt-get update -qq
  apt-get install -y -qq ansible git
fi

umask 077
TMP="$(mktemp -d /tmp/pm04-provision.XXXXXXXX)"
trap 'rm -rf "$TMP"' EXIT

git clone -q --depth 1 --branch main \
  https://github.com/marcelonv011/todo-app.git "$TMP/repo"

CURRENT_SHA="$(git -C "$TMP/repo" rev-parse HEAD)"

if [[ "$CURRENT_SHA" != "$TARGET_SHA" ]]; then
  echo "ERROR: O commit remoto mudou"
  exit 3
fi

printf '%s' "$MONGO_VARS_B64" | base64 -d > "$TMP/mongo-vars.yml"

unset MONGO_VARS_B64 arg5

cd "$TMP/repo/ansible"

ansible-galaxy collection install -r requirements.yml --force

printf '[%s]\nlocalhost ansible_connection=local\n' \
  "$SERVER_ROLE" > "$TMP/inventory.ini"

ansible-playbook \
  -i "$TMP/inventory.ini" \
  provision.yml \
  -e "@$TMP/mongo-vars.yml" \
  -e "app_domain=$APP_DOMAIN" \
  -e "db_private_ip=$DB_IP"

echo "PM04_PROVISION_OK $SERVER_ROLE"
