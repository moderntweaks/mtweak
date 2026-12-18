#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Writes tweaks/Tumble/Preferences.plist: Tumble's page in Settings, in PreferenceLoader's
plain form (a list of cells, no code). Run after changing the settings; the file is kept."""
import pathlib
import plistlib

DOMAIN = "dev.mtweak.tumble"


def cell(kind, **more):
    return {"cell": kind, "defaults": DOMAIN, "PostNotification": DOMAIN + "/changed", **more}


items = [
    {"cell": "PSGroupCell", "footerText": "Tilt the device to the left or the right, or part close an iPhone Duo. The same settings open with three taps on the Home Screen."},
    cell("PSSwitchCell", key="enabled", label="Tumble", default=True),
    {"cell": "PSGroupCell", "label": "Effect"},
    cell("PSLinkListCell", key="effect", label="Effect", detail="PSListItemsController", default=0,
         validValues=[0, 1, 2, 3, 4], validTitles=["Pour", "Lean", "Scatter", "Wave", "Spin"]),
    {"cell": "PSGroupCell", "label": "Strength"},
    cell("PSSliderCell", key="strength", default=1.0, min=0.2, max=1.5, showValue=True),
    {"cell": "PSGroupCell", "footerText": "On an iPhone Duo's inner screen the hinge leads while it is part closed."},
    cell("PSSwitchCell", key="dock", label="Move the Dock's Apps", default=True),
    cell("PSSwitchCell", key="hinge", label="Follow the Hinge", default=True),
]
page = {"title": "Tumble", "entry": {"cell": "PSLinkCell", "label": "Tumble"}, "items": items}
out = pathlib.Path(__file__).resolve().parent.parent / "tweaks/Tumble/Preferences.plist"
out.write_bytes(plistlib.dumps(page, sort_keys=False))
print(out)
