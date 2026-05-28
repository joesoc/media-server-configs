"""
telemetry.py — System resource telemetry for MediaServer test runs.

Provides a background-sampled collector for CPU, memory, and disk I/O,
plus helpers that render the aggregated stats both to the terminal and
into self-contained HTML fragments suitable for embedding in report pages.

Public API
----------
TelemetryCollector          Background-thread sampler.  Call start() before
                            work begins and stop() when done; call get_stats()
                            to retrieve the aggregated dict.
print_telemetry_summary()   Pretty-prints a stats dict to stdout.
telemetry_html_section()    Returns an HTML <section> string for embedding
                            in report pages.
TELEMETRY_CSS               CSS rules required by telemetry_html_section();
                            inject once into a <style> block.

Typical usage
-------------
    from telemetry import (
        TelemetryCollector, print_telemetry_summary,
        telemetry_html_section, TELEMETRY_CSS,
    )

    collector = TelemetryCollector()
    collector.start()
    # ... do work ...
    collector.stop()

    stats = collector.get_stats()
    print_telemetry_summary(stats)          # terminal output
    html  = telemetry_html_section(stats)   # embed in report HTML
"""

import threading
import time

import psutil


# ---------------------------------------------------------------------------
# Collector
# ---------------------------------------------------------------------------

class TelemetryCollector:
    """
    Samples system-wide CPU%, RAM usage, and disk I/O in a daemon thread.

    The collector snaps a disk I/O baseline on start() and a final reading
    on stop(), so the reported delta covers exactly the test run duration.
    CPU and memory are sampled once per INTERVAL seconds throughout the run
    and aggregated into min/avg/max statistics via get_stats().

    Thread safety
    -------------
    start() and stop() must be called from the same thread.  get_stats()
    must be called after stop() returns.

    Example
    -------
        c = TelemetryCollector()
        c.start()
        run_tests()
        c.stop()
        stats = c.get_stats()
    """

    #: Seconds between successive CPU + memory samples.
    INTERVAL: float = 1.0

    def __init__(self) -> None:
        # List of per-sample dicts appended by the background thread.
        self._samples: list[dict] = []

        # Threading primitives.
        self._stop_event: threading.Event = threading.Event()
        self._thread: threading.Thread | None = None

        # Disk I/O snapshots taken at start and stop.
        self._disk_start = None
        self._disk_end   = None

        # Wall-clock timestamps (perf_counter) for total duration.
        self._start_time: float | None = None
        self._end_time:   float | None = None

        # ------------------------------------------------------------------
        # Static system baseline — captured once so they can be included in
        # get_stats() as reference figures alongside the dynamic measurements.
        # ------------------------------------------------------------------

        # Logical CPU count (hyperthreads).  Falls back to 1 if unavailable.
        self._sys_cpu_count: int = psutil.cpu_count(logical=True) or 1

        # Total installed RAM in MiB.
        self._sys_mem_total_mb: float = psutil.virtual_memory().total / 1024 / 1024

        # Total capacity of the root filesystem in GiB.  May be unavailable
        # on some container environments; silently defaults to 0.
        try:
            self._sys_disk_total_gb: float = psutil.disk_usage('/').total / 1024 / 1024 / 1024
        except Exception:
            self._sys_disk_total_gb = 0.0

    # ------------------------------------------------------------------
    # Public interface
    # ------------------------------------------------------------------

    def start(self) -> None:
        """
        Begin telemetry collection.

        Records a wall-clock start time, snapshots the current disk I/O
        counters (best-effort; silently skipped if the OS doesn't support
        them), primes the psutil CPU counter so the first real sample is
        accurate, then spawns the background sampling thread.
        """
        self._start_time = time.perf_counter()

        # Snapshot disk counters — may be unavailable on some systems/VMs.
        try:
            self._disk_start = psutil.disk_io_counters()
        except Exception:
            self._disk_start = None

        # psutil.cpu_percent() returns 0.0 on its very first call because it
        # has no previous interval to compare against.  Calling it here with
        # interval=None arms the internal baseline without blocking.
        psutil.cpu_percent(interval=None)

        self._thread = threading.Thread(target=self._collect, daemon=True)
        self._thread.start()

    def stop(self) -> None:
        """
        Stop telemetry collection and wait for the background thread to exit.

        Records the wall-clock end time and a final disk I/O snapshot before
        signalling the thread.  Blocks for up to 5 seconds for a clean join.
        """
        self._end_time = time.perf_counter()

        try:
            self._disk_end = psutil.disk_io_counters()
        except Exception:
            self._disk_end = None

        # Signal the sampling loop and wait for the thread to finish cleanly.
        self._stop_event.set()
        if self._thread is not None:
            self._thread.join(timeout=5)

    def get_stats(self) -> dict:
        """
        Return a dict of aggregated metrics from all collected samples.

        Must be called after stop().  Returns an empty dict when no samples
        were recorded (e.g. the run completed in under one interval).

        Keys
        ----
        wall_time_s      : float  — total elapsed seconds (start → stop)
        sample_count     : int    — number of samples taken
        cpu_avg          : float  — mean CPU % across all samples
        cpu_min          : float  — minimum CPU % observed
        cpu_max          : float  — maximum CPU % observed
        mem_avg_mb       : float  — mean RAM used in MiB
        mem_min_mb       : float  — minimum RAM used in MiB
        mem_max_mb       : float  — maximum RAM used in MiB  (peak)
        mem_avg_pct      : float  — mean RAM % of total
        mem_peak_pct     : float  — maximum RAM % observed
        disk_read_mb     : float  — MiB read from disk during the run
        disk_write_mb    : float  — MiB written to disk during the run
        sys_cpu_count    : int    — logical CPU count on this host
        sys_mem_total_mb : float  — total installed RAM in MiB
        sys_disk_total_gb: float  — total capacity of / in GiB (0 if unavailable)
        """
        if not self._samples:
            return {}

        cpu_vals = [s['cpu']         for s in self._samples]
        mem_mb   = [s['mem_used_mb'] for s in self._samples]
        mem_pct  = [s['mem_pct']     for s in self._samples]

        # Disk delta — zero if counters were unavailable on either end.
        disk_read_mb = disk_write_mb = 0.0
        if self._disk_start is not None and self._disk_end is not None:
            disk_read_mb  = (self._disk_end.read_bytes  - self._disk_start.read_bytes)  / 1024 / 1024
            disk_write_mb = (self._disk_end.write_bytes - self._disk_start.write_bytes) / 1024 / 1024

        wall_time = (
            (self._end_time - self._start_time)
            if self._end_time is not None and self._start_time is not None
            else 0.0
        )

        return {
            'wall_time_s':       wall_time,
            'sample_count':      len(self._samples),
            'cpu_avg':           sum(cpu_vals) / len(cpu_vals),
            'cpu_min':           min(cpu_vals),
            'cpu_max':           max(cpu_vals),
            'mem_avg_mb':        sum(mem_mb)  / len(mem_mb),
            'mem_min_mb':        min(mem_mb),
            'mem_max_mb':        max(mem_mb),
            'mem_avg_pct':       sum(mem_pct) / len(mem_pct),
            'mem_peak_pct':      max(mem_pct),
            'disk_read_mb':      disk_read_mb,
            'disk_write_mb':     disk_write_mb,
            # Static host baseline — useful for contextualising the percentages.
            'sys_cpu_count':     self._sys_cpu_count,
            'sys_mem_total_mb':  self._sys_mem_total_mb,
            'sys_disk_total_gb': self._sys_disk_total_gb,
        }

    # ------------------------------------------------------------------
    # Internal
    # ------------------------------------------------------------------

    def _collect(self) -> None:
        """
        Background sampling loop.

        Uses threading.Event.wait() as the sleep primitive so that stop()
        can interrupt the wait immediately rather than waiting up to INTERVAL
        seconds for a regular time.sleep() to expire.
        """
        while not self._stop_event.wait(timeout=self.INTERVAL):
            cpu = psutil.cpu_percent(interval=None)
            vm  = psutil.virtual_memory()
            self._samples.append({
                'cpu':         cpu,
                # Store as MiB for consistent unit handling in get_stats().
                'mem_used_mb': vm.used / 1024 / 1024,
                'mem_pct':     vm.percent,
            })


# ---------------------------------------------------------------------------
# Terminal output
# ---------------------------------------------------------------------------

def print_telemetry_summary(stats: dict) -> None:
    """
    Pretty-print a telemetry stats dict (from TelemetryCollector.get_stats())
    to stdout.

    Prints nothing meaningful when *stats* is empty (no samples were taken).
    """
    if not stats:
        print("  (no telemetry samples collected)")
        return

    width = 85
    print(f"\n{'=' * width}")
    print("  SYSTEM TELEMETRY SUMMARY")
    print(f"{'=' * width}")
    # --- Host baseline ---
    total_mem_gb  = stats['sys_mem_total_mb'] / 1024
    disk_total_gb = stats['sys_disk_total_gb']
    disk_str      = f"{disk_total_gb:.0f} GB" if disk_total_gb else "n/a"
    print(
        f"  Host                : {stats['sys_cpu_count']} logical CPUs   "
        f"total RAM {total_mem_gb:.1f} GB   "
        f"disk (/) {disk_str}"
    )
    print(f"  {'─' * (width - 2)}")
    # --- Dynamic measurements ---
    print(
        f"  Wall-clock duration : {stats['wall_time_s']:.1f}s  "
        f"({stats['sample_count']} samples @ 1s interval)"
    )
    print(
        f"  CPU usage           : avg {stats['cpu_avg']:.1f}%   "
        f"min {stats['cpu_min']:.1f}%   max {stats['cpu_max']:.1f}%"
    )
    print(
        f"  Memory (RSS)        : avg {stats['mem_avg_mb']:.0f} MB "
        f"({stats['mem_avg_pct']:.1f}%)   "
        f"peak {stats['mem_max_mb']:.0f} MB ({stats['mem_peak_pct']:.1f}%)"
    )
    print(
        f"  Disk I/O            : read {stats['disk_read_mb']:.2f} MB   "
        f"write {stats['disk_write_mb']:.2f} MB"
    )
    print(f"{'=' * width}\n")


# ---------------------------------------------------------------------------
# HTML rendering
# ---------------------------------------------------------------------------

#: CSS rules required by telemetry_html_section().
#: Inject this string once into a <style> block in your report template.
TELEMETRY_CSS: str = """
    /* ---- Telemetry section ---- */
    .telemetry-section { margin-bottom: 30px; }
    .telemetry-section h3 { font-size: 1rem; color: #1a3a5c; margin-bottom: 6px; }
    .tele-meta { font-size: 0.82rem; color: #888; margin-bottom: 14px; }
    .tele-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(150px, 1fr)); gap: 14px; }
    .tele-card { background: #fff; border-radius: 10px; padding: 16px 14px;
                 box-shadow: 0 2px 8px rgba(0,0,0,0.07); border-top: 4px solid #4a90d9; }
    .tele-label { font-size: 0.72rem; color: #888; text-transform: uppercase;
                  letter-spacing: 0.05em; margin-bottom: 4px; }
    .tele-value { font-size: 1.7rem; font-weight: 700; color: #1a3a5c; line-height: 1.1; }
    .tele-unit  { font-size: 0.9rem; font-weight: 400; color: #888; margin-left: 2px; }
    .tele-range { font-size: 0.72rem; color: #aaa; margin-top: 6px; }
"""


def telemetry_html_section(stats: dict) -> str:
    """
    Build and return an HTML ``<section>`` element containing a four-card
    telemetry summary (CPU avg, Memory peak, Disk read, Disk write) plus a
    host-baseline bar showing total CPUs, RAM, and disk capacity.

    The returned fragment relies on the CSS rules in :data:`TELEMETRY_CSS`;
    those must be included in the page's ``<style>`` block for correct
    rendering.

    Parameters
    ----------
    stats:
        Dict returned by :meth:`TelemetryCollector.get_stats`.
        An empty dict (no samples) produces an empty string.

    Returns
    -------
    str
        Raw HTML fragment, ready to insert into a report ``<body>``.
    """
    if not stats:
        return ''

    def _progress_bar(pct: float, color: str) -> str:
        """Inline progress bar; *pct* is clamped to [0, 100]."""
        filled = min(pct, 100.0)
        return (
            '<div style="background:#e9ecef;border-radius:4px;height:8px;overflow:hidden;">'
            f'<div style="width:{filled:.1f}%;background:{color};height:100%;border-radius:4px;"></div>'
            '</div>'
        )

    cpu_bar = _progress_bar(stats['cpu_avg'],      '#4a90d9')
    mem_bar = _progress_bar(stats['mem_peak_pct'], '#e67e22')

    # Host baseline strings shown as sub-text on the relevant cards.
    total_mem_gb   = stats['sys_mem_total_mb'] / 1024
    disk_total_gb  = stats['sys_disk_total_gb']
    disk_total_str = f"{disk_total_gb:.0f} GB" if disk_total_gb else "n/a"
    host_meta = (
        f"{stats['sys_cpu_count']} logical CPUs &nbsp;&bull;&nbsp; "
        f"{total_mem_gb:.1f} GB RAM total &nbsp;&bull;&nbsp; "
        f"disk (/) {disk_total_str}"
    )

    return f"""
  <section class="telemetry-section">
    <h3>&#128200; System Telemetry</h3>
    <p class="tele-meta">Duration: <strong>{stats['wall_time_s']:.1f}s</strong>
       &nbsp;&bull;&nbsp; {stats['sample_count']} samples (1 s interval)
       &nbsp;&bull;&nbsp; &#127968; {host_meta}</p>
    <div class="tele-grid">
      <div class="tele-card">
        <div class="tele-label">CPU avg</div>
        <div class="tele-value">{stats['cpu_avg']:.1f}<span class="tele-unit">%</span></div>
        {cpu_bar}
        <div class="tele-range">min {stats['cpu_min']:.1f}% &nbsp;&bull;&nbsp; max {stats['cpu_max']:.1f}%
          &nbsp;&bull;&nbsp; {stats['sys_cpu_count']} logical CPUs</div>
      </div>
      <div class="tele-card">
        <div class="tele-label">Memory peak</div>
        <div class="tele-value">{stats['mem_max_mb']:.0f}<span class="tele-unit">MB</span></div>
        {mem_bar}
        <div class="tele-range">avg {stats['mem_avg_mb']:.0f} MB &nbsp;&bull;&nbsp; {stats['mem_peak_pct']:.1f}% of {total_mem_gb:.1f} GB</div>
      </div>
      <div class="tele-card">
        <div class="tele-label">Disk read</div>
        <div class="tele-value">{stats['disk_read_mb']:.2f}<span class="tele-unit">MB</span></div>
        <div class="tele-range">disk (/) {disk_total_str} total</div>
      </div>
      <div class="tele-card">
        <div class="tele-label">Disk write</div>
        <div class="tele-value">{stats['disk_write_mb']:.2f}<span class="tele-unit">MB</span></div>
        <div class="tele-range">disk (/) {disk_total_str} total</div>
      </div>
    </div>
  </section>"""
