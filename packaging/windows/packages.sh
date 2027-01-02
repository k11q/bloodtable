#!/bin/bash
# Makes build/bloodtable-windows-x86_64.zip and -setup.exe of a program that is built already, in Git Bash: packaging/windows/packages.sh PROGRAM LIBRARY,
# which is vcruntime140.dll. Needs Inno Setup 6.
set -euo pipefail
program=$(realpath "$1"); library=$(realpath "$2")
cd "$(dirname "$0")/../.."
version=$(sed -n 's/^pub const VERSION: str = "\(.*\)"$/\1/p' app/shell/update.blood); [ -n "$version" ]
file=$PWD/build/bloodtable-windows-x86_64; mkdir -p build
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT

# By LICENSES.txt, the program knows that it is from a release: see `LICENSES` in app/shell/update.blood.
folder=$work/bloodtable; mkdir "$folder"
cp "$program" "$folder/bloodtable.exe"
cp "$library" "$folder/vcruntime140.dll"
cat LICENSE THANKS.md > "$folder/LICENSES.txt"
rm -f "$file.zip"
/c/Windows/System32/tar.exe -a -cf "$(cygpath -w "$file.zip")" -C "$(cygpath -w "$work")" bloodtable
"/c/Program Files (x86)/Inno Setup 6/ISCC.exe" //Qp //DVersion="$version" //DFolder="$(cygpath -w "$folder")" //O"$(cygpath -w "$PWD/build")" \
    "$(cygpath -w packaging/windows/bloodtable.iss)"
