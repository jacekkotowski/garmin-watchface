#!/bin/bash
# Builds every download in dist/ for the fenix 7, so that the links always give the newest files.
#   SDK=/path/to/connectiq-sdk KEY=/path/to/developer_key.der ./build.sh
#   ./build.sh check      says whether dist/ belongs to the code as it is now
# DEVHOME: the home folder that holds .Garmin/ConnectIQ/Devices, if it is not yours.
set -u
cd "$(dirname "$0")" || exit 1
mark() { find face app run strength shared sport link -type f | LC_ALL=C sort | xargs sha256sum | sha256sum | cut -c1-16; }
if [ "${1:-}" = check ]; then
  [ "$(mark)" = "$(cat dist/SOURCE 2>/dev/null)" ] && { echo "dist is up to date"; exit 0; }
  echo "dist is OLD: run ./build.sh"; exit 1
fi
: "${SDK:?path of the Connect IQ SDK}" "${KEY:?path of developer_key.der}"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
one() { # project name: own copy and own temp folder, or the compilers disturb each other
  w=$T/$1; mkdir -p "$w/tmp" "$w/home" "$w/out/beta" "$w/out/store"
  ln -s "${DEVHOME:-$HOME}/.Garmin" "$w/home/.Garmin"
  cp -r "$1" shared sport link "$w/"; cd "$w/$1" || return 1
  mc() { java -Xmx1g -Duser.home="$w/home" -Djava.io.tmpdir="$w/tmp" -jar "$SDK/bin/monkeybrains.jar" \
      -y "$KEY" -l 3 -r -w "$@" > "$w/log" 2>&1; grep -q "BUILD SUCCESSFUL" "$w/log" || { echo "FAILED $*"; grep ERROR "$w/log"; return 1; }; }
  mc -f monkey.jungle -d fenix7 -o "$w/out/$2.prg" &&
  mc -e -f beta.jungle -o "$w/out/beta/$2.iq" &&
  mc -e -f store.jungle -o "$w/out/store/$2.iq" && echo "ok $2"
}
p=()
for a in "face CalmDial" "app CalmTools" "run CalmRun" "strength CalmStrength"; do ( one $a ) & p+=($!); done
bad=0; for i in "${p[@]}"; do wait "$i" || bad=1; done
[ $bad = 0 ] || { echo "dist is unchanged"; exit 1; }
mkdir -p dist/beta dist/store
for d in face app run strength; do
  cp "$T/$d"/out/*.prg dist/; cp "$T/$d"/out/beta/*.iq dist/beta/; cp "$T/$d"/out/store/*.iq dist/store/
done
mark > dist/SOURCE; echo "dist is new"
