# New KiCad instance

Kicad plugin that launches a second KiCad process on macOS. `open -n` forces a new process;
`--args --new` stops it from restoring the project that the first process still
has locked. This lets you have multiple KiCad projects open at once!

## Install

```sh
./install.sh
```

The installer probes the installed KiCad's bundled Python for
`pcbnew.ActionPlugin` and picks one of two layouts:

| Legacy `pcbnew.ActionPlugin` | `plugins/` (IPC action) | `scripting/plugins/` (legacy action) |
| --- | --- | --- |
| found | scoped to schematic only | `NewKiCadInstance`, used by the PCB editor |
| not found | scoped to schematic and PCB | not installed (stale copy removed) |

KiCad loads `plugin.json` and builds its plugin UI before any plugin Python
runs, so this choice cannot be made at runtime. The installer makes it once per
install and rewrites the installed manifest accordingly. Re-run `install.sh`
after a KiCad major/minor upgrade, because plugin paths are versioned
(`~/Documents/KiCad/<major.minor>/`).

`--ipc-only` skips the legacy shim even when the API exists. Use it only on a
KiCad build with per-frame plugin bindings (master/11+); on 10.0.x it
reintroduces issue #23802, where the PCB button stops dispatching after the
schematic toolbar is rebuilt.

For a development checkout, symlinking this directory into
`~/Documents/KiCad/<version>/plugins` still works, but that layout is the
legacy-present variant only (the manifest is scoped to the schematic).

## Why two mechanisms

KiCad 10.0.x (and 9.x) `EDA_DRAW_FRAME::AddApiPluginTools()` clears one global
`API_PLUGIN_MANAGER::ButtonBindings()` map every time any editor rebuilds its
toolbar. Opening or rebuilding the schematic editor wipes the PCB editor's
IPC-plugin button bindings (and vice versa), so the button still looks enabled
but clicks are silently ignored (KiCad issue #23802). KiCad master keys the
bindings per frame; the legacy action path does not use that map.

`__init__.py` guards the legacy class behind an actual `pcbnew.ActionPlugin`
check, so a copy left in `scripting/plugins/` on a build without the legacy API
imports cleanly and registers nothing.

## License

Copyright (C) 2026 jkatz5671.

This project is licensed under the GNU General Public License, version 3
only (GPL-3.0-only). See [LICENSE](LICENSE).
