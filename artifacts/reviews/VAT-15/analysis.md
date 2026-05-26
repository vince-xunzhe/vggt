# VAT-15 Analysis

## Changed files
- `scripts/vggt_inference_service.py`
- `scripts/deploy_remote_vggt_service.sh`
- `scripts/run_vggt_demo.sh`
- `artifacts/reviews/VAT-15/impact_report.json`
- `artifacts/reviews/VAT-15/impact_report.md`
- `artifacts/reviews/VAT-15/analysis.md`

## Commands run
- `bash -n scripts/deploy_remote_vggt_service.sh`
- `bash -n scripts/run_vggt_demo.sh`
- `python3 -m py_compile scripts/vggt_inference_service.py`
- `bash scripts/deploy_remote_vggt_service.sh`
- `bash scripts/run_vggt_demo.sh`

## Test / eval result
- Static validation: passed.
- Real deployment/inference: blocked by environment networking.
  - Deploy failure:
    - command: `bash scripts/deploy_remote_vggt_service.sh`
    - summary: `ssh: connect to host 192.168.1.10 port 22: Network is unreachable`
  - Demo failure:
    - command: `bash scripts/run_vggt_demo.sh`
    - summary: `curl: (7) Failed to connect to 192.168.1.10 port 8000`

## Metric delta
- Primary metric (local demo script successfully calls remote GPU service and prints valid inference fields):
  - Baseline: unknown
  - Current: not reached (blocked by remote host reachability)
  - Delta: codepath and validation tooling implemented; runtime metric unchanged

## Risks
- Remote host connectivity is a hard external dependency for acceptance.
- Current workspace repository does not match issue metadata repository.
- Current `origin` push rights are unavailable for the account used in this environment.

## Follow-up ideas
1. Restore network path to `192.168.1.10` (or provide reachable equivalent host) and rerun deploy/demo scripts.
2. Align issue repo metadata and workspace binding to avoid onboarding-contract conflicts.
3. Provide writable Git remote/fork mapping so commit+PR can be completed in the intended project repo.
