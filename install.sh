#!/usr/bin/env bash
# Copyright (C) 2026 jkatz5671
# SPDX-License-Identifier: GPL-3.0-only
# Install the New KiCad instance plugin for the local KiCad version.
#
# KiCad reads plugin.json and builds its plugin UI before any plugin code runs,
# so the action's editor scopes cannot be decided at runtime.  This script
# probes the installed KiCad for the legacy pcbnew.ActionPlugin API and
# installs the matching layout:
#
#   legacy present -> IPC action scoped to schematic + legacy action for PCB
#   legacy absent  -> IPC action scoped to schematic and PCB, no legacy shim
set -euo pipefail

usage() {
  echo "usage: $0 [--ipc-only]" >&2
  echo "  --ipc-only  skip the legacy shim even if pcbnew.ActionPlugin exists" >&2
  echo "              (only safe on builds with per-frame plugin bindings, 11+)" >&2
}

ipc_only=0
case "${1:-}" in
  "") ;;
  --ipc-only) ipc_only=1 ;;
  *) usage; exit 2 ;;
esac

src_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
kicad_app="${KICAD_APP:-/Applications/KiCad/KiCad.app}"

if [[ ! -d "$kicad_app" ]]; then
  echo "KiCad.app not found at $kicad_app (set KICAD_APP to override)" >&2
  exit 1
fi

for file in __init__.py icon.png launch.sh plugin.json README.md LICENSE; do
  if [[ ! -f "$src_dir/$file" ]]; then
    echo "missing $file in $src_dir" >&2
    exit 1
  fi
done

version="$(plutil -extract CFBundleShortVersionString raw -o - \
  "$kicad_app/Contents/Info.plist" 2>/dev/null || true)"
if [[ -z "$version" ]]; then
  echo "could not read the KiCad version from $kicad_app" >&2
  exit 1
fi

version_dir="$(printf '%s\n' "$version" | cut -d. -f1-2)"
documents_base="${KICAD_DOCUMENTS_HOME:-$HOME/Documents}"
config_dir="$documents_base/KiCad/$version_dir"
api_dest="$config_dir/plugins/io.github.jkatz5671.kicad-new-instance"
legacy_dest="$config_dir/scripting/plugins/kicad-new-instance"

# The bundled interpreter is the only one that can import the KiCad Python
# modules.  If it or ActionPlugin is missing, legacy plugins are unavailable.
legacy_api=0
legacy_python=""
if (( ! ipc_only )); then
  for candidate in \
    "$kicad_app"/Contents/Frameworks/Python.framework/Versions/*/bin/python3 \
    "$kicad_app"/Contents/Frameworks/Python.framework/Versions/*/bin/python3.*
  do
    [[ -x "$candidate" && "$candidate" != *-config ]] || continue

    if "$candidate" -c 'import pcbnew; assert hasattr(pcbnew, "ActionPlugin")' >/dev/null 2>&1; then
      legacy_api=1
      legacy_python="$candidate"
      break
    fi
  done
fi

# Replace a development symlink with a managed copy.
if [[ -L "$api_dest" ]]; then
  rm -f "$api_dest"
fi
install -d "$api_dest"

for file in __init__.py icon.png README.md LICENSE; do
  install -m 644 "$src_dir/$file" "$api_dest/$file"
done
install -m 755 "$src_dir/launch.sh" "$api_dest/launch.sh"

if (( legacy_api )); then
  install -m 644 "$src_dir/plugin.json" "$api_dest/plugin.json"
else
  # Keep a single source manifest: expand the scope only for IPC-only installs.
  sed 's/"scopes": \["schematic"\]/"scopes": ["schematic", "pcb"]/' \
    "$src_dir/plugin.json" > "$api_dest/plugin.json"

  if ! grep -qF '"scopes": ["schematic", "pcb"]' "$api_dest/plugin.json"; then
    echo "could not expand scopes in plugin.json (expected \"scopes\": [\"schematic\"])" >&2
    exit 1
  fi
fi

rm -rf "$legacy_dest"

if (( legacy_api )); then
  install -d "$legacy_dest"
  install -m 644 "$src_dir/__init__.py" "$legacy_dest/__init__.py"
  install -m 644 "$src_dir/icon.png" "$legacy_dest/icon.png"
  install -m 644 "$src_dir/LICENSE" "$legacy_dest/LICENSE"
fi

echo "KiCad $version -> $config_dir"
if (( legacy_api )); then
  echo "legacy pcbnew API: found ($legacy_python)"
  echo "installed IPC action (schematic) + legacy action (PCB)"
else
  if (( ipc_only )); then
    echo "legacy pcbnew API: skipped (--ipc-only)"
  else
    echo "legacy pcbnew API: not found"
  fi
  echo "installed IPC action (schematic + PCB), legacy shim removed"
fi

echo "restart KiCad to load the installed plugin"
