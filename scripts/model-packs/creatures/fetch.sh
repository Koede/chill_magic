#!/usr/bin/env bash
# Fetches the realistic creature sources into CACHE_DIR. Downloads are untrusted data: read as glTF only, never executed.
#   bash scripts/model-packs/creatures/fetch.sh CACHE_DIR
# Only sources whose licence was verified from the model's own LICENSE file are listed. Stylised and low-poly models are
# excluded by request (realistic PBR only). Khronos Fox was dropped: it is a low-poly model.
set -euo pipefail
CACHE="${1:?cache dir}"; mkdir -p "$CACHE/khronos"
R=https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models
curl -sSfL -o "$CACHE/khronos/BarramundiFish.glb" "$R/BarramundiFish/glTF-Binary/BarramundiFish.glb"
curl -sSfL -o "$CACHE/khronos/BarramundiFish.LICENSE.md" "$R/BarramundiFish/LICENSE.md"
sha256sum "$CACHE"/khronos/*.glb
