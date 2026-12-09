#!/bin/bash
# Builds both release artefacts into bin/:
#   Hairline.prg  sideload build for the fenix 8 Solar 47mm
#   Hairline.iq   Connect IQ Store package for every device in manifest.xml
# -O 1 because the default optimiser crashes the compiler on this project.
set -euo pipefail
cd "$(dirname "$0")/.."

SDK="$(cat "$HOME/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg")"
export PATH="$SDK/bin:$PATH"
KEY="${KEY:-developer_key.der}"

monkeyc -d fenix8solar47mm -r -O 1 -f monkey.jungle -o bin/Hairline.prg -y "$KEY"
monkeyc -e -r -O 1 -f monkey.jungle -o bin/Hairline.iq -y "$KEY"

ls -l bin/Hairline.prg bin/Hairline.iq
