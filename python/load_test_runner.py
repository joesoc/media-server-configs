"""
load_test_runner.py

Runs the V3 OCR test suite with MAX_WORKERS swept from 1 to 10.

Each iteration:
  1. Deletes the reports/ folder
  2. Clears the MediaServer output directory
  3. Patches MAX_WORKERS on the imported V3 module
  4. Runs the full test suite (submit → poll → compare → report)
  5. Copies the generated reports to load_test_results/workers_N/

A summary table is printed at the end showing batch wall-clock time,
average server queue time, and pass counts for every worker count.
"""

import os
import sys
import shutil
import subprocess
import time
from datetime import datetime

# ── Import V3 as a module ───────────────────────────────────────────────────
CODE_DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, CODE_DIR)

import unittestforOCRProdV3 as v3

# ====================== RUNNER SETTINGS ======================
WORKER_RANGE   = range(1, 30)   # 1 to 10 inclusive
RESULTS_BASE   = os.path.join(CODE_DIR, 'load_test_results')


# ====================== HELPERS ======================

def _clear_ms_output():
    """Clear MediaServer output dir; fall back to sudo if root-owned."""
    if os.path.exists(v3.MS_OUTPUT_DIR):
        try:
            shutil.rmtree(v3.MS_OUTPUT_DIR)
        except PermissionError:
            subprocess.run(['sudo', 'rm', '-rf', v3.MS_OUTPUT_DIR], check=True)
        print(f"  Cleared MS output: {v3.MS_OUTPUT_DIR}")
    os.makedirs(v3.MS_OUTPUT_DIR, exist_ok=True)


def _get_files():
    """Return the sorted list of test images (respects SINGLE_FILE setting)."""
    if v3.SINGLE_FILE:
        return [os.path.basename(v3.SINGLE_FILE)]
    return sorted([
        f for f in os.listdir(v3.HOST_IMAGE_DIR)
        if os.path.isfile(os.path.join(v3.HOST_IMAGE_DIR, f))
        and f.lower().endswith(('.png', '.jpg', '.jpeg', '.tiff'))
    ])


# ====================== ITERATION ======================

def run_iteration(max_workers, truth, files, run_dir):
    """
    Run one full test iteration with the given worker count.

    Patches v3.MAX_WORKERS, runs the API + XML comparison passes,
    generates both HTML reports, copies them to run_dir/workers_N/,
    and returns a summary dict.
    """
    # 1. Delete and recreate the reports folder
    if os.path.exists(v3.output_dir):
        shutil.rmtree(v3.output_dir)
    os.makedirs(v3.output_dir, exist_ok=True)
    print(f"  Cleared reports folder: {v3.output_dir}")

    # 2. Clear MediaServer output directory
    _clear_ms_output()

    # 3. Patch MAX_WORKERS on the module so all functions pick it up
    v3.MAX_WORKERS = max_workers

    run_timestamp = datetime.now().strftime('%Y-%m-%d %H:%M:%S')

    # 4. Start telemetry
    telemetry = v3.TelemetryCollector()
    telemetry.start()

    t_batch_start = time.perf_counter()

    # 5. Run API submission pass (parallel with patched MAX_WORKERS)
    config_name = v3.CONFIGS[0]
    api_results = v3.run_config(config_name, files)

    # 6. XML output comparison pass
    xml_results = v3.read_xml_output_results(
        v3.MS_OUTPUT_DIR, truth, files, api_timing=api_results
    )

    batch_elapsed = time.perf_counter() - t_batch_start

    # 7. Stop telemetry
    telemetry.stop()
    tele_stats = telemetry.get_stats()
    v3.print_telemetry_summary(tele_stats)

    # 8. Generate XML output report only (API timing report not needed here)
    server_cfg = v3.read_config_thread_counts(v3.CONFIG_PATH)
    main_cfg   = v3.read_server_thread_settings(v3.MAIN_CONFIG_PATH)
    xml_report = os.path.join(v3.output_dir, v3.XML_REPORT_HTML)
    v3.generate_xml_output_report(xml_results, xml_report, run_timestamp, telemetry=tele_stats, server_config=server_cfg, main_config=main_cfg)

    # 9. Copy the XML report into the shared run folder with worker count in the filename
    dest = os.path.join(run_dir, f'report_xml_output_workers_{max_workers:02d}.html')
    shutil.copy2(xml_report, dest)
    print(f"  Report saved → {dest}")

    # 10. Build summary stats
    ok_count      = sum(1 for r in api_results if r['status'] == 'OK')
    pass_count    = sum(1 for r in xml_results if r['status'] == 'PASS')
    total         = len(api_results)
    avg_queue     = sum(r['time'] for r in api_results) / total if total else 0

    return {
        'workers':       max_workers,
        'batch_time':    batch_elapsed,
        'avg_queue':     avg_queue,
        'ok':            ok_count,
        'pass':          pass_count,
        'total':         total,
    }


# ====================== MAIN ======================

if __name__ == '__main__':
    # Each invocation of the runner gets its own timestamped directory so
    # previous runs are never overwritten.
    RUN_TIMESTAMP = datetime.now().strftime('%Y-%m-%d_%H-%M-%S')
    RUN_DIR = os.path.join(RESULTS_BASE, f'run_{RUN_TIMESTAMP}')
    os.makedirs(RUN_DIR, exist_ok=True)

    print(f"\n{'#'*85}")
    print(f"  LOAD TEST RUNNER  —  MAX_WORKERS 1 → {max(WORKER_RANGE)}")
    print(f"  Run directory: {RUN_DIR}")
    print(f"{'#'*85}")

    # Load truth and file list once — they don't change between iterations
    truth = v3.load_truth(v3.truth_xml_path)
    files = _get_files()
    print(f"  Test images: {len(files)} file(s) in {v3.HOST_IMAGE_DIR}\n")

    summary = []
    for w in WORKER_RANGE:
        print(f"\n{'='*85}")
        print(f"  ITERATION  MAX_WORKERS = {w}  ({w}/{max(WORKER_RANGE)})")
        print(f"{'='*85}")
        result = run_iteration(w, truth, files, RUN_DIR)
        summary.append(result)
        print(f"  ✅ Done  batch={result['batch_time']:.2f}s  "
              f"avg_queue={result['avg_queue']:.3f}s  "
              f"OK={result['ok']}/{result['total']}  "
              f"PASS={result['pass']}/{result['total']}")

    # ── Final summary table ─────────────────────────────────────────────────
    print(f"\n\n{'='*85}")
    print(f"  LOAD TEST SUMMARY")
    print(f"{'='*85}")
    print(f"  {'Workers':>8}  {'Batch Time':>12}  {'Avg Queue':>12}  {'API OK':>8}  {'XML PASS':>9}")
    print(f"  {'-'*8}  {'-'*12}  {'-'*12}  {'-'*8}  {'-'*9}")
    for r in summary:
        print(
            f"  {r['workers']:>8}  "
            f"{r['batch_time']:>11.3f}s  "
            f"{r['avg_queue']:>11.3f}s  "
            f"{r['ok']:>4}/{r['total']:<3}  "
            f"{r['pass']:>4}/{r['total']:<4}"
        )
    print(f"{'='*85}")
    print(f"\nAll reports saved under: {RUN_DIR}")
