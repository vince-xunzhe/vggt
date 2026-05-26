# VAT-15 Impact Report

## Status
Implementation progressed, but final acceptance is blocked by remote host connectivity.

## Implemented in this workspace
- `scripts/vggt_inference_service.py`
  - FastAPI service for real VGGT inference.
  - Endpoints:
    - `GET /healthz`
    - `POST /infer` (multipart image upload)
  - Returns required inference metadata fields (image/depth/pose/intrinsic/extrinsic shapes and summary stats).

- `scripts/deploy_remote_vggt_service.sh`
  - Verifies SSH connectivity.
  - Syncs minimal files to remote (`vggt/`, `requirements.txt`, service script).
  - Installs dependencies in remote venv.
  - Restarts service and checks `/healthz`.

- `scripts/run_vggt_demo.sh`
  - Calls remote service with two real sample images.
  - Validates required fields and exits non-zero if output is invalid.

## Validation evidence
- Passed:
  - `bash -n scripts/deploy_remote_vggt_service.sh`
  - `bash -n scripts/run_vggt_demo.sh`
  - `python3 -m py_compile scripts/vggt_inference_service.py`
- Blocked live run:
  - `bash scripts/deploy_remote_vggt_service.sh`
  - failure: `ssh: connect to host 192.168.1.10 port 22: Network is unreachable`
- Blocked demo call:
  - `bash scripts/run_vggt_demo.sh`
  - failure: `curl: (7) Failed to connect to 192.168.1.10 port 8000`

## Outstanding blockers
- Remote GPU dev machine is not reachable from this environment at network level.
- Repo/workspace contract mismatch from issue metadata remains unresolved.
- Push to `origin` (`facebookresearch/vggt`) is permission denied for current account.

## Next step required
Restore SSH reachability to the GPU host (or provide reachable replacement host), then rerun:
1. `bash scripts/deploy_remote_vggt_service.sh`
2. `bash scripts/run_vggt_demo.sh`
