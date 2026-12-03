#!/usr/bin/env bash
set -euo pipefail
source_commit=29fd0b9e953db0bf1ec4a52e46f53f8b6f1da7f5
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
git init -q "$tmp/source"
git -C "$tmp/source" fetch --quiet --depth 1 https://github.com/killjoy00/EZTrivia.git "$source_commit"
git -C "$tmp/source" checkout --quiet --detach FETCH_HEAD
if python3 -c 'import PIL' >/dev/null 2>&1; then
  python=python3
else
  python3 -m venv "$tmp/venv"
  "$tmp/venv/bin/pip" --disable-pip-version-check install 'Pillow==11.3.0'
  python="$tmp/venv/bin/python"
fi
"$python" games/ez-trivia/tools/generate_flags.py "$tmp/source"
