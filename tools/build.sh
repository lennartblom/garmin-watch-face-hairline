#!/bin/bash
# Builds both apps into bin/, each as
#   .prg  sideload build for the fenix 8 Solar 47mm
#   .iq   Connect IQ Store package for every device in manifest.xml
# Hairline (black) goes to bin/, Hairline White to bin/white/.
# -O 1 because the default optimiser crashes the compiler on this project.
set -euo pipefail
cd "$(dirname "$0")/.."

SDK="$(cat "$HOME/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg")"
export PATH="$SDK/bin:$PATH"
KEY="${KEY:-developer_key.der}"

# Hairline White: the same manifest with its own app id, the same jungle with
# themes/white. Both copies are generated here, edit only the originals. Never
# change the ids: the store and the watches recognise the apps by them.
BLACK_ID=2de02fc61eb540379e1674e3b11c3b4d
WHITE_ID=3d613b15ab1a47e382328b8b942ad727
grep -q "$BLACK_ID" manifest.xml
sed "s/$BLACK_ID/$WHITE_ID/" manifest.xml > manifest-white.xml
grep -q themes/black monkey.jungle
sed "s/manifest\.xml/manifest-white.xml/; s,themes/black,themes/white,g" monkey.jungle > white.jungle
# "tools/build.sh prepare" stops here, for builds by hand with white.jungle.
if [ "${1:-}" = prepare ]; then exit; fi

build() { # jungles, output without extension
    mkdir -p "$(dirname "$2")"
    monkeyc -d fenix8solar47mm -r -O 1 -f "$1" -o "$2.prg" -y "$KEY"
    monkeyc -e -r -O 1 -f "$1" -o "$2.iq" -y "$KEY"
    ls -l "$2.prg" "$2.iq"
}
build monkey.jungle bin/Hairline
build white.jungle bin/white/Hairline-White
