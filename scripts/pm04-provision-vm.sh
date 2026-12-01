#!/usr/bin/env bash
# Configura uma VM do ToDo App a partir do código versionado.
# Executado via Azure Run Command, em cada VM (app ou db).
# Parâmetros: $1 = papel (app|db), $2 = SHA do commit, $3 = senha do Ansible Vault,
#             $4 = conteúdo CIFRADO de group_vars/db/vault.yml em base64
set -Eeuo pipefail

ROLE="$1"
TARGET_SHA="$2"
VAULT_PASS="$3"
VAULT_B64="$4"

[[ "$ROLE" == "app" || "$ROLE" == "db" ]] || { echo "Papel invalido"; exit 2; }
[[ "$TARGET_SHA" =~ ^[0-9a-f]{40}$ ]] || { echo "SHA invalido"; exit 2; }

export DEBIAN_FRONTEND=noninteractive
if ! command -v ansible-playbook >/dev/null 2>&1; then
  apt-get update -qq
  apt-get install -y -qq ansible git
fi

TMP="$(mktemp -d /tmp/pm04-provision.XXXXXXXX)"
trap 'rm -rf "$TMP"' EXIT
git clone -q https://github.com/marcelonv011/todo-app.git "$TMP/repo"
git -C "$TMP/repo" checkout -q "$TARGET_SHA"

cd "$TMP/repo/ansible"
ansible-galaxy collection install -r requirements.yml -q

# Vault e inventário local (cada VM aplica somente o próprio papel)
umask 077
printf '%s' "$VAULT_PASS" > "$TMP/vault-pass"
export ANSIBLE_VAULT_PASSWORD_FILE="$TMP/vault-pass"
printf '[%s]\nlocalhost ansible_connection=local\n' "$ROLE" > "$TMP/inventory.ini"
mkdir -p group_vars/db
printf '%s' "$VAULT_B64" | base64 -d > group_vars/db/vault.yml

if [[ "$ROLE" == "db" ]]; then
  ansible-playbook -i "$TMP/inventory.ini" playbook.yml -l db
  ansible-playbook -i "$TMP/inventory.ini" storage.yml
  ansible-playbook -i "$TMP/inventory.ini" mongo.yml
  ansible-playbook -i "$TMP/inventory.ini" backup.yml
else
  ansible-playbook -i "$TMP/inventory.ini" playbook.yml -l app
  ansible-playbook -i "$TMP/inventory.ini" app.yml
fi

echo "PM04_PROVISION_OK $ROLE $TARGET_SHA"
