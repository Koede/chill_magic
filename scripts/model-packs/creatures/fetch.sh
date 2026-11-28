#!/usr/bin/env bash
# Fetches the realistic creature sources into CACHE_DIR. Downloads are untrusted data: read as glTF only, never executed.
#   bash scripts/model-packs/creatures/fetch.sh CACHE_DIR
# Licences were checked where a LICENSE file exists. Forest (personal project) allowed the Dragon and Duck, which are not
# CC; three.js models are included with licence unverified. Stylised and low-poly models are
# excluded by request (realistic PBR only). Khronos Fox was dropped: it is a low-poly model.
set -euo pipefail
CACHE="${1:?cache dir}"; mkdir -p "$CACHE/khronos"
R=https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models
curl -sSfL -o "$CACHE/khronos/BarramundiFish.glb" "$R/BarramundiFish/glTF-Binary/BarramundiFish.glb"
curl -sSfL -o "$CACHE/khronos/BarramundiFish.LICENSE.md" "$R/BarramundiFish/LICENSE.md"
curl -sSfL -o "$CACHE/khronos/DragonAttenuation.glb" "$R/DragonAttenuation/glTF-Binary/DragonAttenuation.glb"
curl -sSfL -o "$CACHE/khronos/DragonAttenuation.LICENSE.md" "$R/DragonAttenuation/LICENSE.md"
curl -sSfL -o "$CACHE/khronos/Duck.glb" "$R/Duck/glTF-Binary/Duck.glb"
curl -sSfL -o "$CACHE/khronos/Duck.LICENSE.md" "$R/Duck/LICENSE.md"
sha256sum "$CACHE"/khronos/*.glb
