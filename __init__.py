# Copyright (C) 2026 jkatz5671
# SPDX-License-Identifier: GPL-3.0-only

import os
import subprocess

try:
    import pcbnew
except ImportError:
    pcbnew = None


# A leftover copy in scripting/plugins/ must import cleanly on a KiCad that has
# removed the legacy plugin API: register nothing instead of raising.
LegacyActionPlugin = getattr(pcbnew, "ActionPlugin", None)


def launch_new_instance():
    app = os.environ.get("KICAD_APP", "/Applications/KiCad/KiCad.app")
    # --new skips restoring the last project, which is already locked by this
    # instance. Match launch.sh so both entry points behave the same way.
    subprocess.Popen(["open", "-n", app, "--args", "--new"],
                     start_new_session=True)


if LegacyActionPlugin is not None:

    class NewKiCadInstance(LegacyActionPlugin):
        def defaults(self):
            plugin_dir = os.path.dirname(__file__)
            self.name = "New KiCad instance"
            self.category = "Tools"
            self.description = (
                "Start another KiCad process so a second project can be open"
            )
            self.show_toolbar_button = True
            self.icon_file_name = os.path.join(plugin_dir, "icon.png")
            self.dark_icon_file_name = self.icon_file_name

        def Run(self):
            launch_new_instance()

    NewKiCadInstance().register()
