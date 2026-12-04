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

Results: example/build/benchmark/<scenario>.json, a printed summary with
average, p50, p95 and p99 build and raster times, and summary.json.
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

# Percentiles from the per-frame lists, with the same rule Flutter's
# FrameTimingSummarizer uses: the value at index round((n - 1) * p) of the
# sorted list.
def percentile(values, p):
    ordered = sorted(values)
    return ordered[round((len(ordered) - 1) * p)] / 1000 if ordered else None

def average(values):
    return sum(values) / len(values) / 1000 if values else None

rows = []
for path in sorted(pathlib.Path(sys.argv[1]).glob("*.json")):
    if path.name == "summary.json" or path.name.startswith("memory_"):
        continue
    d = json.loads(path.read_text())
    build = d.get("frame_build_times", [])
    raster = d.get("frame_rasterizer_times", [])
    rows.append({
        "scenario": path.stem,
        "frames": d.get("frame_count"),
        "build_avg": average(build),
        "build_p50": percentile(build, 0.5),
        "build_p95": percentile(build, 0.95),
        "build_p99": percentile(build, 0.99),
        "raster_avg": average(raster),
        "raster_p50": percentile(raster, 0.5),
        "raster_p95": percentile(raster, 0.95),
        "raster_p99": percentile(raster, 0.99),
        "missed_build": d.get("missed_frame_build_budget_count"),
        "missed_raster": d.get("missed_frame_rasterizer_budget_count"),
    })
if not rows:
    sys.exit("no results were written")

f = lambda v: f"{v:.2f}" if isinstance(v, (int, float)) else "-"
head = (f"    {'scenario':<26}{'frames':>7}"
        f"{'build avg':>10}{'p50':>7}{'p95':>7}{'p99':>7}"
        f"{'raster avg':>11}{'p50':>7}{'p95':>7}{'p99':>7}{'missed b/r':>12}")
print(head)
for r in rows:
    print(f"    {r['scenario']:<26}{r['frames']:>7}"
          f"{f(r['build_avg']):>10}{f(r['build_p50']):>7}{f(r['build_p95']):>7}"
          f"{f(r['build_p99']):>7}{f(r['raster_avg']):>11}{f(r['raster_p50']):>7}"
          f"{f(r['raster_p95']):>7}{f(r['raster_p99']):>7}"
          f"{str(r['missed_build']) + '/' + str(r['missed_raster']):>12}")
print("    (times in ms; 'missed' counts frames over the 16.7 ms budget)")
memory = {}
for path in sorted(pathlib.Path(sys.argv[1]).glob("memory_*.json")):
    memory[path.stem[len("memory_"):]] = json.loads(path.read_text())
if memory:
    print()
    print(f"    {'memory':<26}{'cycles':>7}{'heap after warm-up':>20}"
          f"{'heap after cycles':>19}{'growth':>9}")
    for name, m in memory.items():
        print(f"    {name:<26}{m['cycles']:>7}{m['heap_after_warm_up_mib']:>18.1f}MB"
              f"{m['heap_after_cycles_mib']:>17.1f}MB{m['growth_mib']:>7.1f}MB")
    print("    (Dart heap plus external memory after a forced GC; MB = MiB)")
(pathlib.Path(sys.argv[1]) / "summary.json").write_text(
    json.dumps({"frames": rows, "memory": memory}, indent=2))
print(f"    Summary written to {pathlib.Path(sys.argv[1]) / 'summary.json'}")
PY
ok "Benchmark complete"
