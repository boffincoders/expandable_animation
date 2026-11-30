#!/usr/bin/env bash
# Measures frame timings of the example's transitions in profile mode.
#
# Runs example/benchmark/perf_test.dart with flutter drive --profile on the
# given device and prints the frame build and raster times per scenario.
# Profile mode is required for meaningful numbers; the iOS Simulator does not
# support it, so use an Android emulator or device, a physical iPhone, or a
# desktop target (macos, windows, linux).
source "$(dirname "$0")/lib/common.sh"

usage() {
  cat <<USAGE
Usage: ./scripts/benchmark.sh -d <device-id>

  -d, --device   Device to run on, for example macos or emulator-5554.
  -h, --help     Show this help.

Results: example/build/benchmark/<scenario>.json plus a printed summary.
USAGE
}

device=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    -d|--device) device="${2:?--device needs a value}"; shift ;;
    -h|--help) usage; exit 0 ;;
    *) usage; fail "Unknown option: $1" ;;
  esac
  shift
done
[[ -n "$device" ]] || { usage; fail "Pass a device with -d"; }
require flutter python3

out="$EXAMPLE_DIR/build/benchmark"
rm -rf "$out"

step "Running the benchmark in profile mode on $device"
(cd "$EXAMPLE_DIR" && run flutter drive --profile \
  --driver=test_driver/perf_driver.dart \
  --target=benchmark/perf_test.dart \
  --no-dds \
  -d "$device")

step "Results"
flutter --version 2>/dev/null | head -n1 | sed 's/^/    /'
python3 - "$out" <<'PY'
import json, pathlib, sys
rows = []
for path in sorted(pathlib.Path(sys.argv[1]).glob("*.json")):
    d = json.loads(path.read_text())
    rows.append((
        path.stem,
        d.get("frame_count"),
        d.get("average_frame_build_time_millis"),
        d.get("90th_percentile_frame_build_time_millis"),
        d.get("99th_percentile_frame_build_time_millis"),
        d.get("average_frame_rasterizer_time_millis"),
        d.get("90th_percentile_frame_rasterizer_time_millis"),
        d.get("missed_frame_build_budget_count"),
        d.get("missed_frame_rasterizer_budget_count"),
    ))
if not rows:
    sys.exit("no results were written")
print(f"    {'scenario':<24}{'frames':>7}{'build avg':>11}{'build p90':>11}"
      f"{'build p99':>11}{'raster avg':>12}{'raster p90':>12}{'missed b/r':>12}")
for r in rows:
    f = lambda v: f"{v:.2f}" if isinstance(v, (int, float)) else "-"
    print(f"    {r[0]:<24}{r[1]:>7}{f(r[2]):>11}{f(r[3]):>11}{f(r[4]):>11}"
          f"{f(r[5]):>12}{f(r[6]):>12}{str(r[7]) + '/' + str(r[8]):>12}")
print("    (times in ms; 'missed' counts frames over the 16.7 ms budget)")
PY
ok "Benchmark complete"
