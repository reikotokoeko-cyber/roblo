#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p generated build
read -r digest filename < SHA256SUMS
test "$filename" = "Geroi_Winter.rbxlx"
{
    lune run tools/world
    rojo build default.project.json -o Geroi_Winter.rbxlx
    python3 -B tools/verify.py --full --sha256 "$digest"
} 2>&1 | tee build/verify.log
