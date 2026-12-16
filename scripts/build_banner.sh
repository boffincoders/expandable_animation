#!/usr/bin/env bash
# Renders website/assets/banner/banner.html to screenshots/banner.png (the
# image at the top of the README) and website/assets/social-preview.png (the
# link preview image of the website). Needs Google Chrome and a network
# connection for the fonts.
source "$(dirname "$0")/lib/common.sh"

CHROME="${CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"
[[ -x "$CHROME" ]] || fail "Google Chrome not found; set CHROME to its path"

profile="$(mktemp -d)"
trap 'rm -rf "$profile"' EXIT

# render <width,height> <scale> <query> <output>
render() {
  "$CHROME" --headless=new --user-data-dir="$profile" --hide-scrollbars \
    --default-background-color=00000000 --force-device-scale-factor="$2" \
    --window-size="$1" --virtual-time-budget=8000 \
    --screenshot="$REPO_ROOT/$4" \
    "file://$REPO_ROOT/website/assets/banner/banner.html$3" >/dev/null 2>&1
  ok "$4"
}

step "Rendering the README banner and the social preview"
render 1200,340 2 "" screenshots/banner.png
render 1200,630 1 "?social" website/assets/social-preview.png
