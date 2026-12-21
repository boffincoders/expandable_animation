#!/usr/bin/env bash
# Runs the example's integration tests in headless Chrome, one file at a time.
# Web targets need flutter drive and a running chromedriver whose version
# matches Chrome. Set CHROMEDRIVER to its path, or put it on PATH (GitHub's
# Ubuntu runners provide it in $CHROMEWEBDRIVER).
source "$(dirname "$0")/lib/common.sh"

PORT="${CHROMEDRIVER_PORT:-4444}"
driver="${CHROMEDRIVER:-}"
if [[ -z "$driver" && -n "${CHROMEWEBDRIVER:-}" ]]; then
  driver="$CHROMEWEBDRIVER/chromedriver"
fi
driver="${driver:-$(command -v chromedriver || true)}"
[[ -x "$driver" ]] || fail "chromedriver not found; set CHROMEDRIVER to its path"
require flutter

step "Starting chromedriver on port $PORT"
"$driver" --port="$PORT" >/dev/null 2>&1 &
driver_pid=$!
trap 'kill "$driver_pid" 2>/dev/null || true' EXIT
sleep 2

failed=()
cd "$EXAMPLE_DIR"
for test in integration_test/*_test.dart; do
  step "Web: $test"
  if ! run flutter drive --driver=test_driver/integration_test.dart \
      --target="$test" -d web-server --browser-name=chrome \
      --web-browser-flag=--headless=new --web-browser-flag=--window-size=1280,900 \
      --driver-port="$PORT"; then
    failed+=("$test")
  fi
done
[[ ${#failed[@]} -eq 0 ]] || fail "Failed in Chrome: ${failed[*]}"
ok "Integration tests passed in Chrome"
