#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# Verify the offline example in an empty directory and package only the book.
set -eu
version=$(cat VERSION)
dpkg --validate-version "$version"
doc=docs/SysV-R2.pdf
cmp "$doc" preview/Filesystem-SysV-R2.pdf
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT HUP INT TERM
pdfinfo "$doc" | grep -E '^Pages:[[:space:]]+52$'
pdftotext "$doc" "$work/manual.txt"
grep -Fq "Version $version" "$work/manual.txt"
grep -Fq "An independent formatter" "$work/manual.txt"
pdfdetach -save 1 -o "$work/workshop.zip" "$doc"
(
    cd "$work"
    echo "b307ca4019a4e46fcabaf32dc9c2566fb2c16afcd590f5627c7061b5c3e6a81a  workshop.zip" | sha256sum -c -
    mkdir study
    cd study
    unzip -q ../workshop.zip
    sh run.sh
    cmp fresh.img empty.img
    python3 construct.py example
    cmp example.img specimen.img
)
pkg=infiltrator-manual-sysv-r2
path=System/Resources/Documentation/Filesystem-SysV-R2.pdf
mkdir -p "$work/root/DEBIAN" dist
install -Dm644 "$doc" "$work/root/$path"
cat > "$work/root/DEBIAN/control" <<EOF
Package: $pkg
Version: $version
Architecture: all
Maintainer: Infiltrator Projects <noreply@infiltrator-projects.invalid>
Section: doc
Priority: optional
Description: System V Release 2 filesystem engineering handbook
 Offline format description, example volumes and implementation laboratory.
 Installs one PDF. No filesystem driver or runtime module is installed.
EOF
deb="dist/infiltrator-manual-sysv-r2_${version}_all.deb"
dpkg-deb --root-owner-group --build "$work/root" "$deb"
test "$(dpkg-deb -f "$deb" Package)" = "$pkg"
test "$(dpkg-deb -f "$deb" Version)" = "$version"
test "$(dpkg-deb -f "$deb" Architecture)" = all
test "$(dpkg-deb --fsys-tarfile "$deb" | tar -tf - | grep -v '/$')" = "./$path"
dpkg-deb -x "$deb" "$work/check"
cmp "$doc" "$work/check/$path"
