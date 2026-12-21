#!/usr/bin/env bash
# Checks that the public API matches the committed snapshot,
# tool/api_surface/expandable_animation.api. A difference fails the check, so
# every API change is deliberate: review it, then run with --update and commit
# the new snapshot together with the change.
source "$(dirname "$0")/lib/common.sh"

SNAPSHOT="$REPO_ROOT/tool/api_surface/expandable_animation.api"
update=false
case "${1:-}" in
  --update) update=true ;;
  -h|--help)
    echo "Usage: ./scripts/api_surface.sh [--update]"
    echo "Compares the public API with $SNAPSHOT; --update rewrites the snapshot."
    exit 0 ;;
  "") ;;
  *) fail "Unknown option: $1" ;;
esac
require dart

step "Checking the public API against the snapshot"
current="$(mktemp)"
trap 'rm -f "$current"' EXIT
(cd "$REPO_ROOT/tool/api_surface" && dart pub get >/dev/null \
  && dart run bin/api_surface.dart "$REPO_ROOT") > "$current"
if $update; then
  cp "$current" "$SNAPSHOT"
  ok "Snapshot updated: $(wc -l < "$SNAPSHOT" | tr -d ' ') declarations"
elif diff -u "$SNAPSHOT" "$current"; then
  ok "Public API unchanged ($(wc -l < "$SNAPSHOT" | tr -d ' ') declarations)"
else
  fail "The public API changed (diff above). If intended, run ./scripts/api_surface.sh --update"
fi
