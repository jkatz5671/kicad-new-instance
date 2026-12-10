#!/usr/bin/env bash
# Copyright (C) 2026 jkatz5671
# SPDX-License-Identifier: GPL-3.0-only
# Launch an additional KiCad process on macOS (Dock/Finder reuse the first instance).
set -euo pipefail

KICAD_APP="${KICAD_APP:-/Applications/KiCad/KiCad.app}"

if [[ ! -d "$KICAD_APP" ]]; then
  echo "KiCad.app not found at $KICAD_APP" >&2
  exit 1
fi

# --new skips restoring the last project, which is already locked by this instance.
if [[ $# -eq 0 ]]; then
  open -n "$KICAD_APP" --args --new
else
  open -n "$KICAD_APP" --args --new "$@"
fi
