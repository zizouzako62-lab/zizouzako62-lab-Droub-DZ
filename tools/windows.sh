#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
version=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
name="Droub-DZ-$version.exe"
target="${1:-$PWD/build/$name}"
mkdir -p build
godot --headless --import
if [[ -n "${RCEDIT:-}" ]]; then
    template="$XDG_DATA_HOME/godot/export_templates/4.7.2.stable/windows_release_x86_64.exe"
    cp "$template" build/template.exe
    wine64 "$RCEDIT" "Z:$PWD/build/template.exe" --set-icon "Z:$PWD/art/droub.ico" \
        --set-file-version "$version.0" --set-product-version "$version.0" \
        --set-version-string FileDescription "Droub DZ $version" --set-version-string ProductName "Droub DZ" \
        --set-version-string CompanyName "Droub DZ" --set-version-string OriginalFilename "$name" \
        --set-version-string InternalName "Droub DZ" --set-version-string LegalCopyright "Droub DZ | Powered by Godot Engine"
else
    cp "$XDG_DATA_HOME/godot/export_templates/4.7.2.stable/windows_release_x86_64.exe" build/template.exe
fi
godot --headless --export-release Windows "$target"
file "$target"
test "$(stat -c %s "$target")" -gt 100000000
