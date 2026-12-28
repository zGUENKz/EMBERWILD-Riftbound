#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPOSITORY="https://github.com/RickyYCheng/Edgar.Godot.git"
PINNED_COMMIT="beb000a71a36d2503ad9f950b445c03e97e7c073"
PLUGIN_RELATIVE_PATH="addons/edgar.godot"
DESTINATION="$PROJECT_ROOT/$PLUGIN_RELATIVE_PATH"
TEMP_ROOT="$(mktemp -d)"
trap 'rm -rf "$TEMP_ROOT"' EXIT

if [[ -e "$DESTINATION" ]]; then
    echo "Destination $PLUGIN_RELATIVE_PATH already exists; refusing to overwrite it." >&2
    exit 1
fi

git clone --filter=blob:none --no-checkout "$REPOSITORY" "$TEMP_ROOT/source"
git -C "$TEMP_ROOT/source" fetch --depth 1 origin "$PINNED_COMMIT"
git -C "$TEMP_ROOT/source" sparse-checkout init --cone
git -C "$TEMP_ROOT/source" sparse-checkout set addons/edgar.godot
git -C "$TEMP_ROOT/source" checkout --detach "$PINNED_COMMIT"

ACTUAL_COMMIT="$(git -C "$TEMP_ROOT/source" rev-parse HEAD)"
if [[ "$ACTUAL_COMMIT" != "$PINNED_COMMIT" ]]; then
    echo "Edgar.Godot pin verification failed: $ACTUAL_COMMIT" >&2
    exit 1
fi

if [[ ! -f "$TEMP_ROOT/source/$PLUGIN_RELATIVE_PATH/plugin.cfg" ]]; then
    echo "Pinned Edgar.Godot source does not contain plugin.cfg." >&2
    exit 1
fi

mkdir -p "$PROJECT_ROOT/addons"
cp -a "$TEMP_ROOT/source/$PLUGIN_RELATIVE_PATH" "$DESTINATION"
echo "Installed Edgar.Godot 0.7.0 ($PINNED_COMMIT)."
