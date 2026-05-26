#!/usr/bin/env bash
set -euo pipefail

SSH_TARGET="${VGGT_REMOTE_SSH_TARGET:-vince@192.168.1.10}"
SSH_KEY="${VGGT_REMOTE_SSH_KEY:-$HOME/.ssh/id_ed25519_linux_server}"
REMOTE_DIR="${VGGT_REMOTE_DIR:-~/model-lab/vat-15-vggt-service}"
SERVICE_PORT="${VGGT_REMOTE_SERVICE_PORT:-8000}"
SERVICE_LOG="${VGGT_REMOTE_SERVICE_LOG:-service.log}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

ssh_cmd=(ssh -i "$SSH_KEY" "$SSH_TARGET")
rsync_ssh="ssh -i $SSH_KEY"

echo "[1/5] Verifying remote connectivity..."
"${ssh_cmd[@]}" "hostname; python3 --version"

echo "[2/5] Preparing remote directory at $REMOTE_DIR ..."
"${ssh_cmd[@]}" "mkdir -p $REMOTE_DIR/scripts"

echo "[3/5] Syncing minimal service files..."
rsync -av \
  --exclude .git \
  --exclude __pycache__ \
  --exclude '*.pyc' \
  -e "$rsync_ssh" \
  "$REPO_ROOT/requirements.txt" \
  "$REPO_ROOT/scripts/vggt_inference_service.py" \
  "$REPO_ROOT/vggt" \
  "$SSH_TARGET:$REMOTE_DIR/"

echo "[4/5] Installing dependencies on remote..."
"${ssh_cmd[@]}" "cd $REMOTE_DIR && \
  python3 -m venv .venv && \
  source .venv/bin/activate && \
  pip install --upgrade pip && \
  pip install -r requirements.txt fastapi uvicorn python-multipart"

echo "[5/5] Restarting VGGT service on port $SERVICE_PORT ..."
"${ssh_cmd[@]}" "cd $REMOTE_DIR && \
  if [ -f service.pid ]; then kill \$(cat service.pid) 2>/dev/null || true; fi && \
  source .venv/bin/activate && \
  nohup python scripts/vggt_inference_service.py --host 0.0.0.0 --port $SERVICE_PORT > $SERVICE_LOG 2>&1 & \
  echo \$! > service.pid && \
  sleep 5 && \
  curl -fsS http://127.0.0.1:$SERVICE_PORT/healthz"

echo "Remote VGGT service is running."
echo "SSH target: $SSH_TARGET"
echo "Port: $SERVICE_PORT"
echo "Log: $REMOTE_DIR/$SERVICE_LOG"
