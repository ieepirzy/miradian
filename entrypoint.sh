#!/bin/sh
set -e

VAULT="${VAULT_PATH:-/vault}"

if [ ! -d "$VAULT" ]; then
  echo "FATAL: vault not mounted at $VAULT" >&2
  exit 1
fi

# The image runs as a fixed non-root uid (build args APP_UID/APP_GID; compose.yml
# sets them to the vault's owner). Say so plainly if that does not match the vault,
# rather than failing later on the first write.
if [ "$(stat -c %u "$VAULT")" != "$(id -u)" ] && [ ! -w "$VAULT" ]; then
  echo "WARNING: vault $VAULT is owned by uid $(stat -c %u "$VAULT") and not writable by uid $(id -u);" \
       "rebuild with VAULT_UID/VAULT_GID set to the vault owner (see compose.yml)" >&2
fi

exec python /app/server.py
