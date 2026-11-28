#!/usr/bin/env bash
# SMART health summary for Fedora/Linux.
set -u

if (( EUID != 0 )); then
  echo 'Error: run with sudo.' >&2
  exit 2
fi
if (( $# != 1 )); then
  echo "Usage: sudo $0 /dev/sdX (or /dev/nvme0)" >&2
  exit 2
fi
if [[ ! -b "$1" ]]; then
  echo "Error: $1 is not a block device." >&2
  exit 2
fi
for cmd in smartctl python3; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Missing $cmd. Install: sudo dnf install smartmontools python3" >&2
    exit 2
  fi
done

python3 - "$1" <<'PY'
import json
import os
import subprocess
import sys

device = sys.argv[1]
p = subprocess.run(['smartctl', '-j', '-a', device], capture_output=True, text=True)
try:
    data = json.loads(p.stdout)
except json.JSONDecodeError:
    sys.exit('Could not parse smartctl output: ' + (p.stderr.strip() or p.stdout[:300]))

# smartctl exit statuses are bitmasks; bits 0-2 are command/access/read problems.
if p.returncode & 0b111:
    for msg in data.get('smartctl', {}).get('messages', []):
        print('SMART message:', msg.get('string', ''), file=sys.stderr)
    print('Warning: smartctl reported a command, device, or SMART-read problem.', file=sys.stderr)

color = sys.stdout.isatty() and os.environ.get('NO_COLOR') is None
GREEN, YELLOW, RED, BLUE, RESET = ('\033[32m', '\033[33m', '\033[31m', '\033[36m', '\033[0m') if color else ('',)*5
warnings, critical = [], []

def value(obj, *keys):
    for key in keys:
        if not isinstance(obj, dict):
            return None
        obj = obj.get(key)
    return obj

def present(x):
    return 'N/A' if x is None else str(x)

def line(name, x, state=None):
    shade = {'OK': GREEN, 'WARN': YELLOW, 'ALERT': RED}.get(state, '')
    print(f'  {name:<29} {shade}{present(x)}{RESET}' + (f'  [{state}]' if state else ''))

def metric(name, n, *, caution=1, severe=None, note=None):
    if n is None:
        line(name, 'N/A (not reported)')
        return
    try:
        number = int(n)
    except (TypeError, ValueError):
        line(name, n)
        return
    state = 'OK' if number < caution else ('ALERT' if severe is not None and number >= severe else 'WARN')
    line(name, n, state)
    if state != 'OK':
        (critical if state == 'ALERT' else warnings).append(note or f'{name} is nonzero')

print(f'\n{BLUE}=== SMART HEALTH: {device} ==={RESET}')
print('\nDEVICE')
for name, key in [('Model', 'model_name'), ('Serial', 'serial_number'), ('Firmware', 'firmware_version')]:
    line(name, data.get(key))
cap = value(data, 'user_capacity', 'bytes')
line('Capacity', f'{cap / 1e12:.2f} TB ({cap:,} bytes)' if isinstance(cap, (int, float)) else None)
line('Rotation', f"{data['rotation_rate']} RPM" if isinstance(data.get('rotation_rate'), int) else ('Solid state' if data.get('rotation_rate') == 0 else None))
line('Protocol', data.get('device', {}).get('protocol'))

print('\nOVERALL HEALTH')
passed = value(data, 'smart_status', 'passed')
if passed is True:
    line('SMART assessment', 'PASSED', 'OK')
elif passed is False:
    line('SMART assessment', 'FAILED', 'ALERT')
    critical.append('SMART reports drive failure')
else:
    line('SMART assessment', 'Unavailable', 'WARN')
    warnings.append('SMART overall assessment unavailable')
if p.returncode & ((1 << 3) | (1 << 4)):
    critical.append('smartctl reports failure or a prefail threshold breach')
if p.returncode & (1 << 5):
    warnings.append('A SMART attribute crossed its threshold previously')
if p.returncode & 0b111:
    warnings.append('Some SMART information may be incomplete')

attributes = {}
for a in value(data, 'ata_smart_attributes', 'table') or []:
    attributes[a.get('id')] = a

def raw_attr(id):
    a = attributes.get(id)
    return value(a, 'raw', 'value')

print('\nUSAGE & TEMPERATURE')
hours = value(data, 'power_on_time', 'hours')
if hours is None:
    hours = raw_attr(9)
line('Power-on hours', f'{hours:,} h ({hours/24:.1f} days)' if isinstance(hours, int) else hours)
metric('Power cycles', raw_attr(12), caution=1000000)
metric('Start/stop count', raw_attr(4), caution=1000000)
metric('Load cycle count', raw_attr(193), caution=1000000)
temp = value(data, 'temperature', 'current')
if temp is None:
    temp = raw_attr(194)
if isinstance(temp, (int, float)):
    state = 'ALERT' if temp >= 60 else 'WARN' if temp >= 50 else 'OK'
    line('Temperature', f'{temp} °C', state)
    if state != 'OK':
        (critical if state == 'ALERT' else warnings).append('Elevated temperature; compare against manufacturer specifications')
else:
    line('Temperature', None)

print('\nDISK ERROR INDICATORS (raw counts)')
if attributes:
    metric('Reallocated sectors (05)', raw_attr(5), severe=1)
    metric('Reallocation events (196)', raw_attr(196), severe=1)
    metric('Pending sectors (197)', raw_attr(197), severe=1)
    metric('Offline uncorrectable (198)', raw_attr(198), severe=1)
    metric('Spin retries (10)', raw_attr(10), severe=1)
    metric('Calibration retries (11)', raw_attr(11), severe=1)
    metric('Interface CRC errors (199)', raw_attr(199), note='Interface CRC errors: check cable, connection, or enclosure')
    # Raw read/seek error fields are vendor encoded: do not interpret as sector counts.
else:
    nvme = data.get('nvme_smart_health_information_log', {})
    if nvme:
        metric('NVMe media/data errors', nvme.get('media_errors'), severe=1)
        metric('NVMe error log entries', nvme.get('num_err_log_entries'), note='NVMe error log entries exist; inspect details')
        line('Percentage used', f"{nvme['percentage_used']}%" if nvme.get('percentage_used') is not None else None)
        line('Available spare', f"{nvme['available_spare']}%" if nvme.get('available_spare') is not None else None)
        if nvme.get('critical_warning'):
            critical.append('NVMe critical warning is set')
    else:
        line('Individual error attributes', 'Unavailable')

print('\nLOGS & SELF-TESTS')
error_count = value(data, 'ata_smart_error_log', 'summary', 'count')
if error_count is None:
    error_count = value(data, 'ata_smart_error_log', 'extended', 'count')
if error_count is None:
    line('ATA SMART error log', 'Unavailable / not applicable')
else:
    line('ATA SMART error count', error_count, 'OK' if error_count == 0 else 'WARN')
    if error_count:
        warnings.append('ATA SMART error log has entries')

tests = value(data, 'ata_smart_self_test_log', 'standard', 'table')
if tests is None:
    tests = value(data, 'ata_smart_self_test_log', 'extended', 'table')
if tests:
    latest = tests[0]
    status = latest.get('status', {})
    description = status.get('string') if isinstance(status, dict) else str(status)
    line('Latest self-test', description or 'Unknown')
    line('Test lifetime hour', latest.get('lifetime_hours'))
    if status.get('passed') is False if isinstance(status, dict) else False:
        critical.append('Most recent SMART self-test did not pass')
    elif description and ('error' in description.lower() or 'failed' in description.lower() or 'aborted' in description.lower()):
        warnings.append('Review last self-test status')
else:
    line('Latest self-test', 'None recorded / unavailable')
    warnings.append('No completed self-test found; consider running one')

print('\nASSESSMENT')
for msg in dict.fromkeys(critical):
    print(f'  {RED}ALERT: {msg}{RESET}')
for msg in dict.fromkeys(warnings):
    print(f'  {YELLOW}NOTE:  {msg}{RESET}')
if critical:
    print(f'  {RED}ATTENTION: Back up data and investigate promptly.{RESET}')
elif warnings:
    print(f'  {YELLOW}CAUTION: Review warnings; SMART PASSED alone is not a guarantee.{RESET}')
else:
    print(f'  {GREEN}No problems detected in the reported SMART data.{RESET}')
print('\nTo run a short test: sudo smartctl -t short ' + device)
print('To view test results: sudo smartctl -l selftest ' + device)
print('To run an extended test: sudo smartctl -t long ' + device)
print('Full SMART output: sudo smartctl -x ' + device)
sys.exit(2 if critical else 1 if warnings else 0)
PY
