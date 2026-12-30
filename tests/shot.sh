#!/bin/bash
# tests/shot.sh plaza,street [extra args]   Renders views with the software Vulkan driver.
cd "$(dirname "$0")/.."
s=$1; shift
export VK_ICD_FILENAMES=${VK_ICD_FILENAMES:-/usr/share/vulkan/icd.d/lvp_icd.json}
timeout 170 xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --resolution ${RES:-960x540} --audio-driver Dummy -- --shot=$s "$@" 2>&1 | grep -vE '^(Godot|Vulkan|$)|leaked|still in use|at: (cleanup|clear)|ObjectDB' | head -40
