#!/usr/bin/env python3
"""VGGT remote inference service for VAT-15."""

from __future__ import annotations

import argparse
import tempfile
from pathlib import Path

import torch
import uvicorn
from fastapi import FastAPI, File, HTTPException, UploadFile

from vggt.models.vggt import VGGT
from vggt.utils.load_fn import load_and_preprocess_images
from vggt.utils.pose_enc import pose_encoding_to_extri_intri

app = FastAPI(title="VGGT Inference Service", version="0.1.0")

_MODEL: VGGT | None = None
_DEVICE = "cuda"
_DTYPE = torch.float16


def _select_dtype() -> torch.dtype:
    capability = torch.cuda.get_device_capability()[0]
    return torch.bfloat16 if capability >= 8 else torch.float16


def _load_model() -> VGGT:
    model = VGGT()
    weights_url = "https://huggingface.co/facebook/VGGT-1B/resolve/main/model.pt"
    model.load_state_dict(torch.hub.load_state_dict_from_url(weights_url, map_location="cpu"))
    model = model.to(_DEVICE)
    model.eval()
    return model


@app.on_event("startup")
def startup_event() -> None:
    global _MODEL, _DTYPE
    if not torch.cuda.is_available():
        raise RuntimeError("CUDA is required for VGGT service startup.")
    _DTYPE = _select_dtype()
    _MODEL = _load_model()


@app.get("/healthz")
def healthz() -> dict:
    return {
        "ok": _MODEL is not None,
        "cuda_available": torch.cuda.is_available(),
        "device": _DEVICE,
        "dtype": str(_DTYPE),
    }


@app.post("/infer")
async def infer(files: list[UploadFile] = File(...), mode: str = "crop") -> dict:
    if _MODEL is None:
        raise HTTPException(status_code=503, detail="Model not loaded yet.")
    if not files:
        raise HTTPException(status_code=400, detail="At least one image is required.")
    if mode not in {"crop", "pad"}:
        raise HTTPException(status_code=400, detail="mode must be 'crop' or 'pad'.")

    with tempfile.TemporaryDirectory(prefix="vggt_infer_") as tmp_dir:
        image_paths: list[str] = []
        for index, upload in enumerate(files):
            suffix = Path(upload.filename or "").suffix or ".png"
            output_path = Path(tmp_dir) / f"{index:04d}{suffix}"
            output_path.write_bytes(await upload.read())
            image_paths.append(str(output_path))

        images = load_and_preprocess_images(image_paths, mode=mode).to(_DEVICE)

    with torch.no_grad():
        with torch.cuda.amp.autocast(dtype=_DTYPE):
            predictions = _MODEL(images)
    extrinsic, intrinsic = pose_encoding_to_extri_intri(predictions["pose_enc"], images.shape[-2:])

    depth = predictions["depth"]
    world_points = predictions["world_points"]
    pose_enc = predictions["pose_enc"]

    return {
        "num_input_images": int(images.shape[0]),
        "image_tensor_shape": list(images.shape),
        "pose_enc_shape": list(pose_enc.shape),
        "depth_shape": list(depth.shape),
        "world_points_shape": list(world_points.shape),
        "extrinsic_shape": list(extrinsic.shape),
        "intrinsic_shape": list(intrinsic.shape),
        "depth_mean": float(depth.float().mean().item()),
        "depth_conf_mean": float(predictions["depth_conf"].float().mean().item()),
        "world_points_conf_mean": float(predictions["world_points_conf"].float().mean().item()),
    }


def main() -> None:
    parser = argparse.ArgumentParser(description="Run VGGT remote inference service.")
    parser.add_argument("--host", default="0.0.0.0", help="Bind host")
    parser.add_argument("--port", type=int, default=8000, help="Bind port")
    args = parser.parse_args()
    uvicorn.run(app, host=args.host, port=args.port)


if __name__ == "__main__":
    main()
