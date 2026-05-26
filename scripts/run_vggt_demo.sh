#!/usr/bin/env bash
set -euo pipefail

SERVICE_URL="${VGGT_SERVICE_URL:-http://192.168.1.10:8000}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

IMG1="${VGGT_DEMO_IMG1:-$REPO_ROOT/examples/room/images/no_overlap_1.png}"
IMG2="${VGGT_DEMO_IMG2:-$REPO_ROOT/examples/room/images/no_overlap_2.jpg}"

for image in "$IMG1" "$IMG2"; do
  if [ ! -f "$image" ]; then
    echo "Missing demo image: $image" >&2
    exit 1
  fi
done

echo "Checking service health: $SERVICE_URL/healthz"
curl -fsS "$SERVICE_URL/healthz" >/dev/null

response_file="$(mktemp)"
trap 'rm -f "$response_file"' EXIT

echo "Calling VGGT inference endpoint with 2 images..."
curl -fsS -X POST "$SERVICE_URL/infer" \
  -F "files=@$IMG1" \
  -F "files=@$IMG2" >"$response_file"

python3 - "$response_file" <<'PY'
import json
import sys

payload_path = sys.argv[1]
with open(payload_path, "r", encoding="utf-8") as f:
    payload = json.load(f)

required = [
    "num_input_images",
    "image_tensor_shape",
    "pose_enc_shape",
    "depth_shape",
    "world_points_shape",
    "extrinsic_shape",
    "intrinsic_shape",
    "depth_mean",
]
missing = [k for k in required if payload.get(k) is None]
if missing:
    raise SystemExit(f"Missing required inference fields: {missing}")

if int(payload["num_input_images"]) < 1:
    raise SystemExit("Invalid num_input_images in response.")

print("VGGT inference succeeded with valid fields:")
for key in required:
    print(f"{key}: {payload[key]}")
PY
