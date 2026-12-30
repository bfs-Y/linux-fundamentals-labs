#!/bin/bash
set -u

SCRATCH=/tmp/usr-lab
BASE=/tmp/usrbin.before

refuse() {
    echo "REFUSED: $1" >&2
    exit 1
}

[ ! -L "$SCRATCH" ] || refuse "$SCRATCH is a symlink"
[ ! -e "$SCRATCH" ] || {
    [ -f "$SCRATCH/.building" ] &&
        refuse "$SCRATCH has an incomplete build (.building)"
    refuse "$SCRATCH already exists"
}
[ -s "$BASE" ] || refuse "baseline missing or empty"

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

# Create and validate the scratch root.
mkdir "$SCRATCH" || refuse "scratch root creation failed"
[ "$(readlink -f "$SCRATCH")" = "$SCRATCH" ] || refuse "root resolves elsewhere"
[ -d "$SCRATCH" ] && [ ! -L "$SCRATCH" ] || refuse "root is not a real directory"

# Mark construction as incomplete.
: > "$SCRATCH/.building" || refuse "cannot create build marker"

# Create the directory layout.
DEST="$SCRATCH$LIBDIR"
mkdir -p \
    "$SCRATCH/usr/bin" \
    "$SCRATCH/usr/sbin" \
    "$SCRATCH/usr/lib" \
    "$DEST" || refuse "directory creation failed"

# Create four relative links.
ln -s usr/bin "$SCRATCH/bin" || refuse "bin link failed"
ln -s usr/sbin "$SCRATCH/sbin" || refuse "sbin link failed"
ln -s usr/lib "$SCRATCH/lib" || refuse "lib link failed"
ln -s "${LIBDIR#/}" "$SCRATCH/lib64" || refuse "lib64 link failed"

# Verify each link.
for p in bin:/usr/bin sbin:/usr/sbin lib:/usr/lib lib64:"$LIBDIR"; do
    link=${p%%:*}
    target=${p#*:}
    expected="$SCRATCH$target"

    [ -d "$SCRATCH/$link" ] ||
        refuse "$link target directory missing"

    [ "$(readlink -f "$SCRATCH/$link")" = "$expected" ] ||
        refuse "$link target resolves incorrectly"
done

# Copy ls.
cp -L /usr/bin/ls "$SCRATCH/usr/bin/ls" ||
    refuse "copy of ls failed"

# Copy shared libraries and the ELF loader.
for f in $(printf '%s\n' "$LDD_OUTPUT" | awk '/=>/ && $3 ~ /^\// {print $3}') "$LOADER_ELF"; do
    [ -f "$f" ] || refuse "dependency missing: $f"
    cp -L "$f" "$DEST/$(basename "$f")" ||
        refuse "copy failed: $f"
done

# Remove the incomplete-build marker only after successful copies.
rm -- "$SCRATCH/.building" ||
    refuse "cannot remove build marker"

echo "After: LIBDIR=$LIBDIR"
echo "After: copied files:"
find "$SCRATCH/usr" -type f -printf '%P\n' | LC_ALL=C sort

echo "After: run manually:"
echo "sudo chroot $SCRATCH /bin/ls /"
