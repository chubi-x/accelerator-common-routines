#!/bin/bash
set -e

# Launch code-server
echo ">>> Ensuring project directory permissions..."
sudo chown coder:coder /home/coder/project || true

# Folder to open in code-server; override with WORKSPACE_DIR (e.g. /mnt/wdrv)
WORKSPACE_DIR="${WORKSPACE_DIR:-/mnt/wdrv}"

# Keep Claude OAuth credentials (.credentials.json) container-local so logins are not
# persisted to the shared project folder.
export CLAUDE_SECURESTORAGE_CONFIG_DIR="${CLAUDE_SECURESTORAGE_CONFIG_DIR:-/home/coder/.claude}"
mkdir -p "$CLAUDE_SECURESTORAGE_CONFIG_DIR"

# Persist Claude sessions/config in the selected wdrv folder when mounted read-write.
if [ -n "${WDRV_FOLDER:-}" ] && [ -z "${CLAUDE_CONFIG_DIR:-}" ]; then
  case "$WDRV_FOLDER" in
    /*) wdrv_dir="$WDRV_FOLDER" ;;
    *)  wdrv_dir="/mnt/wdrv/$WDRV_FOLDER" ;;
  esac
  while [[ "$wdrv_dir" == */ ]]; do
    wdrv_dir="${wdrv_dir%/}"
  done

  if [ -n "$wdrv_dir" ] && [[ "/$wdrv_dir/" != *"/../"* ]] \
    && [ -d "$wdrv_dir" ] && [ -w "$wdrv_dir" ] \
    && mkdir -p "$wdrv_dir/.claude" && [ -w "$wdrv_dir/.claude" ]; then
    export CLAUDE_CONFIG_DIR="$wdrv_dir/.claude"
    echo ">>> Persisting Claude Code state in $CLAUDE_CONFIG_DIR (credentials stay in $CLAUDE_SECURESTORAGE_CONFIG_DIR)"
  else
    echo ">>> WDRV_FOLDER ($WDRV_FOLDER) is not writable; using container-local Claude Code state"
  fi
fi

echo ">>> Starting code-server (auth disabled) in $WORKSPACE_DIR..."
exec code-server --auth none --bind-addr 0.0.0.0:8080 "$WORKSPACE_DIR"
