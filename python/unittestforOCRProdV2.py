import os
import requests
import xml.etree.ElementTree as ET
from collections import namedtuple
from urllib.parse import quote
import time
from datetime import datetime

from telemetry import (
    TelemetryCollector,
    print_telemetry_summary,
    telemetry_html_section,
    TELEMETRY_CSS,
)

# ====================== SETTINGS ======================
# Host directory (for listing files)
HOST_IMAGE_DIR = '/home/ubuntu/projects/mediaserver/data/images/Kapish'

# Path INSIDE the container (this is what MediaServer expects)
CONTAINER_IMAGE_DIR = '/data/images/Kapish'
TRUTH_XML = 'test_truth.xml'
CERT = "/home/ubuntu/projects/mediaserver/mediaserver/ssl/bundle.crt"

truth_xml_path = os.path.join(os.path.dirname(__file__), TRUTH_XML)
output_dir = os.path.join(os.path.dirname(__file__), 'reports')
os.makedirs(output_dir, exist_ok=True)

# Set to a filename (e.g. 'TAS-DL.png') to test only that file.
# Leave as '' (empty string) to test all files in HOST_IMAGE_DIR.
SINGLE_FILE = ''

CONFIGS = ['Kapish_debug']
LIVE_REPORT_HTML  = 'report_{config}.html'   # {config} is substituted at runtime
XML_REPORT_HTML   = 'report_xml_outputv2.html'

# MediaServer XSLT-transformed XML output directory
MS_OUTPUT_DIR = '/home/ubuntu/projects/mediaserver/mediaserver/MediaServer_26.2.0_LINUX_X86_64/output'
MEDIA_SERVER_ENGINE_LOG = '/home/ubuntu/projects/mediaserver/mediaserver/MediaServer_26.2.0_LINUX_X86_64/logs/engine.log'

API_URL_TEMPLATE = (
    'https://mediaserver-gpu.idoldemos.net:14000/action=process'
    '&Source={source_path}'
    '&ConfigName={config}'
)

QUEUE_INFO_URL_TEMPLATE = (
    'https://mediaserver-gpu.idoldemos.net:14000/action=queueInfo'
    '&QueueName=process'
    '&QueueAction=getStatus'
    '&Token={token}'
)

POLL_INTERVAL = 0.5   # seconds between queue-status polls
POLL_TIMEOUT  = 120   # seconds before abandoning a queued job


# ====================== DOC SCHEMA ======================
# FieldSpec ties one XML output element to one truth XML element.
# Add a new FieldSpec for every OCR field a doc type produces.
# gen_chain.py inserts new doc-type entries above [GEN_CHAIN_INSERT].

FieldSpec = namedtuple('FieldSpec', ['xml_tag', 'truth_tag', 'label'])

_DOC_SCHEMA = {
    'ACT_DL':  [FieldSpec('ACT_DL_NUMBER',        'passport_number', 'Number')],
    'NSW_DL':  [FieldSpec('NSW_DL_NUMBER',         'passport_number', 'Number'),
                FieldSpec('NSW_DL_EXPIRY',         'expiry_date',     'Expiry'),
                FieldSpec('NSW_DL_DOB',            'dob',             'DOB')],
    'QLD_DL':  [FieldSpec('QLD_DL_NUMBER',         'passport_number', 'Number')],
    'TAS_DL':  [FieldSpec('TAS_DL_NUMBER',         'passport_number', 'Number'),
                FieldSpec('TAS_DL_NAME',           'person_name',     'Name')],
    'VIC_DL':  [FieldSpec('VIC_DL_NUMBER',         'passport_number', 'Number'),
                FieldSpec('VIC_DL_NAME',           'person_name',     'Name')],
    'WA_DL':   [FieldSpec('WA_DL_LICENCE_NUMBER',  'passport_number', 'Number'),
                FieldSpec('WA_DL_NAME',            'person_name',     'Name')],
    # [GEN_CHAIN_INSERT]
}

# Detection-confidence XML element per doc type
_CONFIDENCE_TAG = {
    'ACT_DL':  'ACT_CONFIDENCE',
    'NSW_DL':  'NSW_CONFIDENCE',
    'QLD_DL':  'QLD_CONFIDENCE',
    'TAS_DL':  'TAS_CONFIDENCE',
    'VIC_DL':  'VIC_DL_CONFIDENCE',
    'WA_DL':   'WA_DL_CONFIDENCE',
}


def _all_field_labels():
    """Return ordered unique field labels across all doc types (drives HTML columns)."""
    seen, out = set(), []
    for specs in _DOC_SCHEMA.values():
        for s in specs:
            if s.label not in seen:
                out.append(s.label)
                seen.add(s.label)
    return out


# ====================== TRUTH LOADING ======================

def load_truth(xml_path):
    """
    Load test_truth.xml and return {filename: {element_tag: value}}.
    All child elements of <file> (except <name>) become keys in the inner dict.
    """
    truth = {}
    try:
        root = ET.parse(xml_path).getroot()
        for file_elem in root.findall('file'):
            name_elem = file_elem.find('name')
            if name_elem is None or not name_elem.text:
                continue
            fname = name_elem.text.strip()
            truth[fname] = {
                child.tag: child.text.strip()
                for child in file_elem
                if child.tag != 'name' and child.text and child.text.strip()
            }
        print(f"✅ Loaded truth for {len(truth)} files from {xml_path}")
    except FileNotFoundError:
        print(f"❌ Truth XML not found: {xml_path}")
    except Exception as e:
        print(f"⚠️  Error loading truth XML: {e}")
    return truth


# ====================== FIELD COMPARISON ======================

def compare_image(doc_elem, truth_entry):
    """
    Compare one <document> element from a *_combined.xml file against truth.

    Returns:
      doc_type       : str | None
      detection_conf : str | None
      field_results  : list of {label, expected, extracted, pass}
      status         : 'PASS' | 'FAIL' | 'N/A'
    """
    doc_type = doc_elem.findtext('LICENSE_TYPE')
    conf_tag = _CONFIDENCE_TAG.get(doc_type)
    detection_conf = doc_elem.findtext(conf_tag) if conf_tag else None

    schema = _DOC_SCHEMA.get(doc_type, [])
    field_results = []
    for spec in schema:
        raw       = doc_elem.findtext(spec.xml_tag)
        extracted = raw.strip() if raw else None
        expected  = (truth_entry or {}).get(spec.truth_tag)

        if expected is not None and extracted is not None:
            passes = extracted.replace(' ', '').upper() == expected.replace(' ', '').upper()
        elif expected is not None:
            passes = False   # expected a value but extracted nothing
        else:
            passes = None    # no ground truth — cannot judge

        field_results.append({
            'label':     spec.label,
            'expected':  expected,
            'extracted': extracted,
            'pass':      passes,
        })

    judged = [f for f in field_results if f['pass'] is not None]
    if not judged:
        status = 'N/A'
    elif all(f['pass'] for f in judged):
        status = 'PASS'
    else:
        status = 'FAIL'

    return {
        'doc_type':       doc_type,
        'detection_conf': detection_conf,
        'field_results':  field_results,
        'status':         status,
    }


def run_config(config_name, files):
    """Submit each image to MediaServer asynchronously and report queue timing/status."""
    results = []
    print(f"\n{'='*85}")
    print(f"  Processing via API (async): {config_name}")
    print(f"{'='*85}")

    for file in files:
        container_path = f"{CONTAINER_IMAGE_DIR}/{file}"
        api_url = API_URL_TEMPLATE.format(
            source_path=quote(container_path), config=config_name
        )
        print(f"  {file:<52}", end=' ', flush=True)
        t_start = time.perf_counter()
        try:
            # Submit job — MediaServer queues it and returns a token immediately
            resp = requests.get(api_url, timeout=30, verify=CERT)
            if resp.status_code != 200:
                elapsed = time.perf_counter() - t_start
                print(f"[{elapsed:.3f}s] ❌ HTTP {resp.status_code}")
                results.append({'filename': file, 'status': f"HTTP {resp.status_code}", 'time': elapsed})
                continue

            root  = ET.fromstring(resp.text)
            token = root.findtext('.//token')
            if not token:
                elapsed = time.perf_counter() - t_start
                print(f"[{elapsed:.3f}s] ❌ No token in response")
                results.append({'filename': file, 'status': 'NO_TOKEN', 'time': elapsed})
                continue

            # Poll the queue until the job finishes (or times out)
            queue_url  = QUEUE_INFO_URL_TEMPLATE.format(token=quote(token))
            deadline   = time.perf_counter() + POLL_TIMEOUT
            status     = 'OK'
            queue_time = None   # server-reported duration in seconds
            while time.perf_counter() < deadline:
                time.sleep(POLL_INTERVAL)
                poll_resp = requests.get(queue_url, timeout=30, verify=CERT)
                if poll_resp.status_code != 200:
                    status = f"POLL_HTTP_{poll_resp.status_code}"
                    break
                poll_root  = ET.fromstring(poll_resp.text)
                job_status = (poll_root.findtext('.//status') or '').lower()
                if job_status in ('finished', 'complete'):
                    # Extract server-reported queue duration (milliseconds → seconds)
                    raw_dur = (poll_root.findtext('.//duration')
                               or poll_root.findtext('.//elapsedtime'))
                    if raw_dur:
                        try:
                            queue_time = float(raw_dur) / 1000.0
                        except ValueError:
                            pass
                    break
                if job_status in ('error', 'failed'):
                    err_str = poll_root.findtext('.//errorstring') or 'unknown error'
                    status  = f"MS_ERROR: {err_str[:120]}"
                    break
            else:
                status = 'TIMEOUT'

            elapsed      = time.perf_counter() - t_start
            record_time  = queue_time if queue_time is not None else elapsed
            time_label   = f"{queue_time:.3f}s(q)" if queue_time is not None else f"{elapsed:.3f}s"
            icon         = '✅' if status == 'OK' else '❌'
            print(f"[{time_label}] {icon} {status}")
            results.append({'filename': file, 'status': status, 'time': record_time})

        except Exception as e:
            elapsed = time.perf_counter() - t_start
            print(f"[{elapsed:.3f}s] 💥 {e}")
            results.append({'filename': file, 'status': 'EXCEPTION', 'time': elapsed})

    return results


# ====================== API TIMING REPORT ======================

def generate_html_report(config_name, results, output_path, run_timestamp, telemetry=None):
    """Timing/status report for the live API submission pass."""
    total    = len(results)
    ok       = sum(1 for r in results if r['status'] == 'OK')
    fail     = total - ok
    avg_time = sum(r['time'] for r in results) / total if total else 0

    rows_html = ''
    for i, r in enumerate(results, 1):
        row_class = 'row-pass' if r['status'] == 'OK' else 'row-fail'
        badge = ('<span class="badge pass">OK</span>' if r['status'] == 'OK'
                 else f'<span class="badge fail">{r["status"]}</span>')
        rows_html += (
            f'<tr class="{row_class}">'
            f'<td>{i}</td>'
            f'<td class="mono">{r["filename"]}</td>'
            f'<td>{badge}</td>'
            f'<td class="mono">{r["time"]:.4f}</td>'
            f'</tr>\n'
        )

    html = f"""<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8"/>
  <meta name="viewport" content="width=device-width, initial-scale=1.0"/>
  <title>MediaServer API Report – {config_name}</title>
  <style>
    *, *::before, *::after {{ box-sizing: border-box; margin: 0; padding: 0; }}
    body {{ font-family: 'Segoe UI', Arial, sans-serif; background: #f0f4f8; color: #333; padding: 30px 40px; }}
    header {{ margin-bottom: 28px; }}
    header h1 {{ font-size: 1.8rem; color: #1a3a5c; }}
    header h2 {{ font-size: 1.1rem; color: #4a90d9; margin-top: 4px; font-weight: normal; }}
    header p.meta {{ font-size: 0.85rem; color: #888; margin-top: 6px; }}
    .stats-grid {{ display: grid; grid-template-columns: repeat(auto-fit, minmax(140px, 1fr)); gap: 16px; margin-bottom: 30px; }}
    .stat-card {{ background: #fff; border-radius: 10px; padding: 18px 16px; text-align: center; box-shadow: 0 2px 8px rgba(0,0,0,0.08); border-top: 4px solid #4a90d9; }}
    .stat-card.green {{ border-top-color: #27ae60; }}
    .stat-card.red   {{ border-top-color: #e74c3c; }}
    .stat-card.teal  {{ border-top-color: #1abc9c; }}
    .stat-value {{ font-size: 2rem; font-weight: 700; color: #1a3a5c; line-height: 1.1; }}
    .stat-label {{ font-size: 0.78rem; color: #888; margin-top: 5px; text-transform: uppercase; letter-spacing: 0.05em; }}
    .card {{ background: #fff; border-radius: 10px; box-shadow: 0 2px 8px rgba(0,0,0,0.08); overflow: hidden; }}
    table {{ width: 100%; border-collapse: collapse; }}
    thead tr {{ background: #1a3a5c; color: #fff; }}
    thead th {{ padding: 12px 14px; text-align: left; font-size: 0.85rem; font-weight: 600; letter-spacing: 0.04em; }}
    tbody tr {{ border-bottom: 1px solid #eef0f3; }}
    tbody tr.row-pass {{ background: #f0fff4; }}
    tbody tr.row-fail {{ background: #fff5f5; }}
    td {{ padding: 10px 14px; font-size: 0.88rem; }}
    .mono {{ font-family: 'Cascadia Code', 'Consolas', monospace; }}
    .badge {{ display: inline-block; padding: 3px 10px; border-radius: 12px; font-size: 0.78rem; font-weight: 700; }}
    .badge.pass {{ background: #d4edda; color: #155724; }}
    .badge.fail {{ background: #f8d7da; color: #721c24; }}
    footer {{ margin-top: 30px; font-size: 0.8rem; color: #aaa; text-align: center; }}
    {TELEMETRY_CSS}
  </style>
</head>
<body>
  <header>
    <h1>🚗 MediaServer API Report</h1>
    <h2>Config: <strong>{config_name}</strong></h2>
    <p class="meta">Generated: {run_timestamp}</p>
  </header>
  <div class="stats-grid">
    <div class="stat-card"><div class="stat-value">{total}</div><div class="stat-label">Total Files</div></div>
    <div class="stat-card green"><div class="stat-value">{ok}</div><div class="stat-label">OK</div></div>
    <div class="stat-card red"><div class="stat-value">{fail}</div><div class="stat-label">Failed</div></div>
    <div class="stat-card teal"><div class="stat-value">{avg_time:.3f}s</div><div class="stat-label">Avg Time</div></div>
  </div>
  {telemetry_html_section(telemetry)}
  <div class="card">
    <table>
      <thead><tr><th>#</th><th>Filename</th><th>Status</th><th>Time (s)</th></tr></thead>
      <tbody>{rows_html}</tbody>
    </table>
  </div>
  <footer>IDOL MediaServer API Benchmark — {run_timestamp}</footer>
</body>
</html>"""

    with open(output_path, 'w', encoding='utf-8') as f:
        f.write(html)
    print(f"✅ API report saved: {output_path}")


# ====================== XML OUTPUT COMPARISON ======================

def read_xml_output_results(output_xml_dir, truth, files, api_timing=None):
    """
    Read *_combined.xml files from the MediaServer output directory for the
    given list of image filenames, compare each document against truth using
    _DOC_SCHEMA, and return results.

    api_timing: optional dict {filename: elapsed_seconds} from run_config().
    """
    # Build lookup for API processing times
    _api_time = {}
    if api_timing:
        for r in api_timing:
            _api_time[r['filename']] = r['time']
    all_images = files

    _STATE_CODES = ('ACT', 'NSW', 'QLD', 'TAS', 'VIC', 'WA')

    # Build two maps:
    #   xml_map       – image_stem → xml_path  (legacy single-file format)
    #   state_xml_map – image_stem → {state_code → xml_path}  (per-state format)
    xml_map = {}
    state_xml_map = {}
    if os.path.isdir(output_xml_dir):
        for fname in os.listdir(output_xml_dir):
            if not fname.endswith('_combined.xml') or fname.endswith('_pre.xml'):
                continue
            stem = fname[:-len('_combined.xml')]
            # Detect per-state suffix (e.g. "NSW-DL_NSW" → state="NSW", image_stem="NSW-DL")
            matched = next((sc for sc in _STATE_CODES if stem.endswith(f'_{sc}')), None)
            if matched:
                image_stem = stem[:-len(f'_{matched}')]
                state_xml_map.setdefault(image_stem, {})[matched] = os.path.join(output_xml_dir, fname)
            else:
                xml_map[stem] = os.path.join(output_xml_dir, fname)

    # For per-state files: pick the one whose state code matches the LICENSE_TYPE
    # in the XML (e.g. LICENSE_TYPE="NSW_DL" → first token "NSW").
    for image_stem, state_files in state_xml_map.items():
        for sc, path in state_files.items():
            try:
                doc = ET.parse(path).getroot().find('.//document')
                lt  = doc.findtext('LICENSE_TYPE') if doc is not None else None
                if lt and lt.split('_')[0] == sc:
                    xml_map[image_stem] = path
                    break
            except Exception:
                pass

    print(f"\n{'='*85}")
    print(f"  XML Output Comparison  ({len(xml_map)} XML files found)")
    print(f"{'='*85}")

    results = []
    for image_file in all_images:
        stem        = os.path.splitext(image_file)[0]
        truth_entry = truth.get(image_file)
        xml_path    = xml_map.get(stem)

        if xml_path is None:
            print(f"  {image_file:<52} ⚠️  NO OUTPUT")
            results.append({
                'filename': image_file, 'doc_type': None,
                'detection_conf': None, 'field_results': [],
                'status': 'NO_OUTPUT',
                'process_time': _api_time.get(image_file),
                'extract_time': None,
            })
            continue

        try:
            t_extract = time.perf_counter()
            doc    = ET.parse(xml_path).getroot().find('.//document')
            result = compare_image(doc, truth_entry)
            extract_time = time.perf_counter() - t_extract
            result['filename'] = image_file
            result['process_time'] = _api_time.get(image_file)
            result['extract_time'] = extract_time

            icon = {'PASS': '✅', 'FAIL': '❌', 'N/A': '⚠️'}.get(result['status'], '⚠️')
            doc_label = f"[{result['doc_type'] or '?'}]"
            conf_label = f"conf:{result['detection_conf']}" if result['detection_conf'] else ''
            fields_summary = '  '.join(
                "{}: {} {} {}".format(
                    f['label'],
                    f['extracted'] or '—',
                    '✓' if f['pass'] is True else ('✗' if f['pass'] is False else '~'),
                    f"(exp {f['expected']})" if f['expected'] is not None else '',
                )
                for f in result['field_results']
            )
            print(f"  {image_file:<45} {icon} {result['status']:<6}  {doc_label:<10} {conf_label:<9}  {fields_summary}")

        except Exception as e:
            print(f"  {image_file:<52} 💥 {e}")
            result = {
                'filename': image_file, 'doc_type': None,
                'detection_conf': None, 'field_results': [],
                'status': 'ERROR',
                'process_time': _api_time.get(image_file),
                'extract_time': None,
            }

        results.append(result)

    # ── Terminal summary ────────────────────────────────────────────────────
    total     = len(results)
    passes    = sum(1 for r in results if r['status'] == 'PASS')
    fails     = sum(1 for r in results if r['status'] == 'FAIL')
    na        = sum(1 for r in results if r['status'] == 'N/A')
    no_out    = sum(1 for r in results if r['status'] in ('NO_OUTPUT', 'ERROR'))
    pass_rate = passes / total * 100 if total else 0

    print(f"\n{'─'*85}")
    print(f"  RESULTS   {total} total  │  "
          f"✅ {passes} PASS  │  "
          f"❌ {fails} FAIL  │  "
          f"⚠️  {na} N/A  │  "
          f"🚫 {no_out} NO OUTPUT   "
          f"Pass rate: {pass_rate:.1f}%")
    print(f"{'─'*85}")

    return results


# ====================== XML OUTPUT HTML REPORT ======================

def generate_xml_output_report(results, output_path, run_timestamp, telemetry=None):
    """
    Card-per-image HTML report.  Each image gets a card with a header (filename,
    doc type, detection confidence, overall status) and a compact inner table
    showing one row per OCR field (label / expected / extracted / pass).
    Adding new fields to _DOC_SCHEMA automatically adds rows — the layout never
    gets too wide.
    """
    total     = len(results)
    passes    = sum(1 for r in results if r['status'] == 'PASS')
    fails     = sum(1 for r in results if r['status'] == 'FAIL')
    no_output = sum(1 for r in results if r['status'] in ('NO_OUTPUT', 'ERROR'))
    pass_rate = f'{passes/total*100:.1f}%' if total else '0%'

    cards_html = ''
    for i, r in enumerate(results, 1):
        s = r['status']
        card_cls = {
            'PASS':      'rc-pass',
            'FAIL':      'rc-fail',
            'N/A':       'rc-na',
            'NO_OUTPUT': 'rc-empty',
            'ERROR':     'rc-empty',
        }.get(s, 'rc-empty')

        badge = {
            'PASS':      '<span class="badge pass">PASS</span>',
            'FAIL':      '<span class="badge fail">FAIL</span>',
            'N/A':       '<span class="badge na">N/A</span>',
            'NO_OUTPUT': '<span class="badge no-output">NO OUTPUT</span>',
            'ERROR':     '<span class="badge error">ERROR</span>',
        }.get(s, f'<span class="badge error">{s}</span>')

        conf_str = (f'<span class="rc-conf">conf&nbsp;{r["detection_conf"]}</span>'
                    if r.get('detection_conf') else '')

        pt = r.get('process_time')
        et = r.get('extract_time')
        timing_parts = []
        if pt is not None:
            timing_parts.append(f'config&nbsp;{pt:.3f}s')
        if et is not None:
            timing_parts.append(f'extract&nbsp;{et:.4f}s')
        timing_str = (
            f'<span class="rc-timing">{" &nbsp;|&nbsp; ".join(timing_parts)}</span>'
            if timing_parts else ''
        )

        field_rows = ''
        for f in r.get('field_results', []):
            ext_cls  = ('match'    if f['pass'] is True
                        else 'mismatch' if f['pass'] is False else 'dim')
            tick     = ('&#10003;' if f['pass'] is True
                        else '&#10007;' if f['pass'] is False else '&mdash;')
            tick_cls = ('tick-pass' if f['pass'] is True
                        else 'tick-fail' if f['pass'] is False else 'tick-na')
            field_rows += (
                f'<tr>'
                f'<td class="field-name">{f["label"]}</td>'
                f'<td class="mono">{f["expected"] or "&mdash;"}</td>'
                f'<td class="mono {ext_cls}">{f["extracted"] or "&mdash;"}</td>'
                f'<td class="{tick_cls}">{tick}</td>'
                f'</tr>\n'
            )

        if not field_rows:
            field_rows = '<tr><td colspan="4" class="no-data">No output generated</td></tr>'

        doc_type = r.get('doc_type') or ''
        cards_html += (
            f'<div class="result-card {card_cls}">'
            f'<div class="rc-header">'
            f'<span class="rc-idx">{i}</span>'
            f'<span class="rc-filename mono">{r["filename"]}</span>'
            f'<span class="rc-type">{doc_type}</span>'
            f'{conf_str}'
            f'{timing_str}'
            f'<span class="rc-badge">{badge}</span>'
            f'</div>'
            f'<table class="fields-table">'
            f'<thead><tr><th>Field</th><th>Expected</th><th>Extracted</th><th></th></tr></thead>'
            f'<tbody>{field_rows}</tbody>'
            f'</table>'
            f'</div>\n'
        )

    html = f"""<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8"/>
  <meta name="viewport" content="width=device-width, initial-scale=1.0"/>
  <title>MediaServer XML Output Report</title>
  <style>
    *, *::before, *::after {{ box-sizing: border-box; margin: 0; padding: 0; }}
    body {{ font-family: 'Segoe UI', Arial, sans-serif; background: #f0f4f8; color: #333; padding: 30px 40px; }}
    header {{ margin-bottom: 28px; }}
    header h1 {{ font-size: 1.8rem; color: #1a3a5c; }}
    header h2 {{ font-size: 1.1rem; color: #4a90d9; margin-top: 4px; font-weight: normal; }}
    header p.meta {{ font-size: 0.85rem; color: #888; margin-top: 6px; }}

    /* ---- Summary stats ---- */
    .stats-grid {{ display: grid; grid-template-columns: repeat(auto-fit, minmax(140px, 1fr)); gap: 16px; margin-bottom: 30px; }}
    .stat-card {{ background: #fff; border-radius: 10px; padding: 18px 16px; text-align: center; box-shadow: 0 2px 8px rgba(0,0,0,0.08); border-top: 4px solid #4a90d9; }}
    .stat-card.green  {{ border-top-color: #27ae60; }}
    .stat-card.red    {{ border-top-color: #e74c3c; }}
    .stat-card.orange {{ border-top-color: #f39c12; }}
    .stat-card.grey   {{ border-top-color: #95a5a6; }}
    .stat-value {{ font-size: 2rem; font-weight: 700; color: #1a3a5c; line-height: 1.1; }}
    .stat-label {{ font-size: 0.78rem; color: #888; margin-top: 5px; text-transform: uppercase; letter-spacing: 0.05em; }}

    /* ---- Per-image result cards ---- */
    .result-card {{
      background: #fff;
      border-radius: 8px;
      box-shadow: 0 2px 6px rgba(0,0,0,0.07);
      margin-bottom: 12px;
      overflow: hidden;
      border-left: 5px solid #ccc;
    }}
    .rc-pass  {{ border-left-color: #27ae60; }}
    .rc-fail  {{ border-left-color: #e74c3c; }}
    .rc-na    {{ border-left-color: #95a5a6; }}
    .rc-empty {{ border-left-color: #f39c12; }}

    .rc-header {{
      display: flex;
      align-items: center;
      gap: 12px;
      padding: 10px 16px;
      background: #f8fafd;
      border-bottom: 1px solid #eef0f3;
    }}
    .rc-idx      {{ font-size: 0.78rem; color: #aaa; min-width: 20px; }}
    .rc-filename {{ font-size: 0.95rem; font-weight: 600; flex: 1; }}
    .rc-type     {{ font-size: 0.82rem; color: #4a90d9; font-weight: 500; }}
    .rc-conf     {{ font-size: 0.78rem; color: #999; }}
    .rc-timing   {{ font-size: 0.75rem; color: #7a8fa6; font-family: 'Cascadia Code', 'Consolas', monospace; }}
    .rc-badge    {{ margin-left: auto; }}

    /* ---- Fields inner table ---- */
    .fields-table {{ width: 100%; border-collapse: collapse; }}
    .fields-table thead tr {{ background: transparent; }}
    .fields-table th {{
      padding: 6px 16px;
      text-align: left;
      font-size: 0.73rem;
      color: #aaa;
      font-weight: 600;
      text-transform: uppercase;
      letter-spacing: 0.05em;
      border-bottom: 1px solid #eef0f3;
    }}
    .fields-table td {{ padding: 8px 16px; font-size: 0.88rem; vertical-align: middle; }}
    .fields-table tbody tr:not(:last-child) td {{ border-bottom: 1px solid #f5f7fa; }}

    .field-name {{ color: #555; font-weight: 500; min-width: 80px; }}
    .mono       {{ font-family: 'Cascadia Code', 'Consolas', monospace; }}
    .match      {{ color: #155724; font-weight: 600; }}
    .mismatch   {{ color: #721c24; font-weight: 600; text-decoration: underline dotted; }}
    .dim        {{ color: #aaa; }}
    .no-data    {{ color: #aaa; font-style: italic; padding: 10px 16px; }}
    .tick-pass  {{ color: #27ae60; font-weight: 700; font-size: 1rem; text-align: center; width: 28px; }}
    .tick-fail  {{ color: #e74c3c; font-weight: 700; font-size: 1rem; text-align: center; width: 28px; }}
    .tick-na    {{ color: #aaa;    font-size: 1rem; text-align: center; width: 28px; }}

    /* ---- Badges ---- */
    .badge {{ display: inline-block; padding: 3px 10px; border-radius: 12px; font-size: 0.78rem; font-weight: 700; letter-spacing: 0.05em; }}
    .badge.pass      {{ background: #d4edda; color: #155724; }}
    .badge.fail      {{ background: #f8d7da; color: #721c24; }}
    .badge.na        {{ background: #e2e3e5; color: #383d41; }}
    .badge.no-output {{ background: #fff3cd; color: #856404; }}
    .badge.error     {{ background: #fce8e8; color: #a00; }}

    footer {{ margin-top: 30px; font-size: 0.8rem; color: #aaa; text-align: center; }}
    {TELEMETRY_CSS}
  </style>
</head>
<body>
  <header>
    <h1>&#128203; MediaServer XML Output Report</h1>
    <h2>Source: <strong>Transformed Combined XML Files vs test_truth.xml</strong></h2>
    <p class="meta">Generated: {run_timestamp}</p>
  </header>

  <div class="stats-grid">
    <div class="stat-card"><div class="stat-value">{total}</div><div class="stat-label">Total Images</div></div>
    <div class="stat-card green"><div class="stat-value">{passes}</div><div class="stat-label">Pass</div></div>
    <div class="stat-card red"><div class="stat-value">{fails}</div><div class="stat-label">Fail</div></div>
    <div class="stat-card orange"><div class="stat-value">{pass_rate}</div><div class="stat-label">Pass Rate</div></div>
    <div class="stat-card grey"><div class="stat-value">{no_output}</div><div class="stat-label">No Output</div></div>
  </div>

  {telemetry_html_section(telemetry)}

  <div class="results-section">
    {cards_html}
  </div>

  <footer>IDOL MediaServer XML Output Benchmark &mdash; {run_timestamp}</footer>
</body>
</html>"""

    with open(output_path, 'w', encoding='utf-8') as f:
        f.write(html)
    print(f"XML output report saved: {output_path}")


# ====================== MAIN ======================
if __name__ == '__main__':
    import shutil, subprocess

    # Clear MediaServer output directory before running tests so results are fresh.
    # Files may be owned by root (MediaServer runs inside Docker), so fall back to sudo.
    if os.path.exists(MS_OUTPUT_DIR):
        try:
            shutil.rmtree(MS_OUTPUT_DIR)
        except PermissionError:
            subprocess.run(['sudo', 'rm', '-rf', MS_OUTPUT_DIR], check=True)
        print(f"Cleared output directory: {MS_OUTPUT_DIR}")
    os.makedirs(MS_OUTPUT_DIR, exist_ok=True)

    truth = load_truth(truth_xml_path)

    if SINGLE_FILE:
        files = [os.path.basename(SINGLE_FILE)]
        print(f"Single-file mode: {files[0]}")
    else:
        files = sorted([
            f for f in os.listdir(HOST_IMAGE_DIR)
            if os.path.isfile(os.path.join(HOST_IMAGE_DIR, f))
            and f.lower().endswith(('.png', '.jpg', '.jpeg', '.tiff'))
        ])
        print(f"Found {len(files)} image(s) in {HOST_IMAGE_DIR}")
    run_timestamp = datetime.now().strftime('%Y-%m-%d %H:%M:%S')

    # ── Telemetry: start sampling before any test work ──────────────────────
    telemetry = TelemetryCollector()
    telemetry.start()

    # ── Part 1: Live API test ───────────────────────────────────────────────
    config_name = CONFIGS[0]
    api_results = run_config(config_name, files)
    api_report  = os.path.join(output_dir, LIVE_REPORT_HTML.format(config=config_name))

    # ── Part 2: XML output file comparison ─────────────────────────────────
    xml_results = read_xml_output_results(MS_OUTPUT_DIR, truth, files, api_timing=api_results)

    # ── Stop telemetry and collect stats ────────────────────────────────────
    telemetry.stop()
    tele_stats = telemetry.get_stats()
    print_telemetry_summary(tele_stats)

    generate_html_report(config_name, api_results, api_report, run_timestamp, telemetry=tele_stats)
    xml_report  = os.path.join(output_dir, XML_REPORT_HTML)
    generate_xml_output_report(xml_results, xml_report, run_timestamp, telemetry=tele_stats)
    print(f"  Report → {xml_report}")