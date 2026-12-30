#!/bin/bash
set -u

SCRATCH=/tmp/usr-lab
refuse() { echo "REFUSED: $1" >&2; exit 1; }

[ ! -L "$SCRATCH" ] || refuse "$SCRATCH is a symlink"
[ -d "$SCRATCH" ] || refuse "$SCRATCH missing: build it first"
[ "$(readlink -f "$SCRATCH")" = /tmp/usr-lab ] || refuse "root resolves elsewhere"
[ ! -e "$SCRATCH/.building" ] && [ ! -L "$SCRATCH/.building" ] || refuse "build incomplete (.building)"
[ ! -e "$SCRATCH/.breaking" ] && [ ! -L "$SCRATCH/.breaking" ] || refuse "last break died halfway (.breaking)"
[ ! -e "$SCRATCH/.broken" ] && [ ! -L "$SCRATCH/.broken" ] || refuse "already broken (.broken)"

LDD_OUTPUT=$(ldd /usr/bin/ls 2>&1) ||
    refuse "ldd failed: $LDD_OUTPUT"

printf '%s\n' "$LDD_OUTPUT" | grep -q 'not found' &&
    refuse "ldd reports a missing dependency"

LOADER_LINES=$(printf '%s\n' "$LDD_OUTPUT" | awk '$1 ~ /^\// {print $1}')
[ "$(printf '%s\n' "$LOADER_LINES" | awk 'NF {n++} END {print n+0}')" -eq 1 ] ||
    refuse "expected exactly one loader path"
LOADER_ELF=$LOADER_LINES
LOADER_REAL=$(readlink -f "$LOADER_ELF")
[ -f "$LOADER_REAL" ] || refuse "loader does not resolve to a file"
LIBDIR=$(dirname "$LOADER_REAL")
DEST="$SCRATCH$LIBDIR"
[ -d "$DEST" ] || refuse "libdir missing"
[ "$(readlink -f "$DEST")" = "$DEST" ] || refuse "libdir escapes"

EXPECTED=$(printf '%s\n' "$LDD_OUTPUT" |
    awk '/=>/ && $3 ~ /^\// {n++} END {print n+0}')
[ "$EXPECTED" -gt 0 ] || refuse "no shared libraries found"

[ -f "$SCRATCH/usr/bin/ls" ] || refuse "ls missing from tree"
[ -f "$DEST/$(basename "$LOADER_ELF")" ] || refuse "loader missing"

set -- "$DEST"/lib*
[ -e "$1" ] || refuse "glob matched nothing"
[ "$#" -eq "$EXPECTED" ] || refuse "found $# files, expected $EXPECTED"
FILES=( "$@" )

for file in "${FILES[@]}"; do
    [ -f "$file" ] && [ ! -L "$file" ] || refuse "unexpected candidate: $file"
done

echo "Before: $EXPECTED libraries selected for removal"
printf '  %s\n' "${FILES[@]}"

: > "$SCRATCH/.breaking" || refuse "cannot create marker"

rm -- "${FILES[@]}" || refuse "rm failed (.breaking left in place)"

[ -f "$DEST/$(basename "$LOADER_ELF")" ] || refuse "loader gone"
set -- "$DEST"/lib*
[ ! -e "$1" ] && [ ! -L "$1" ] || refuse "libraries still present"

mv -- "$SCRATCH/.breaking" "$SCRATCH/.broken" || refuse "marker rename failed"

echo "After: loader present, $EXPECTED libraries removed"
echo "RESULT: BROKEN. Recover with the Module 08 fix script; test with:"
echo "  sudo chroot $SCRATCH /bin/ls /"
