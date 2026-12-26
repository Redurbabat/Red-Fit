#!/bin/sh
# Rebuilds ios/App/App/muscle-figure/ from the original project plus our changes.
# Usage: ./build.sh <folder of an unpacked human-muscle-rig v1.1.1 source, with dist/ and dist-female/ from its release>
set -e
here=$(cd "$(dirname "$0")" && pwd); repo=$(cd "$1" && pwd)
cd "$repo"
patch -p1 -N < "$here/redfit.patch"
python3 -I "$here/moves.py" "$repo"
mkdir -p motion/redfit motion/female/redfit
cp "$here"/redfit/* motion/redfit/; cp "$here"/redfit-female/* motion/female/redfit/
(cd viewer && npm install --legacy-peer-deps --ignore-scripts)
node tools/viewer-assets.mjs --publish
(cd viewer && npx --no-install vite build)
rsync -a --delete --exclude social-preview.jpg viewer/dist/ "$here/../ios/App/App/muscle-figure/"
