"""Exercise the actual official EXE using isolated APPDATA, never player saves."""
from pathlib import Path
import os
import subprocess
import json
import sys
import re
from uuid import uuid4

root = Path(__file__).resolve().parents[1]
version = re.search(r'const VERSION="([0-9.]+)"', (root / 'godot_game/scripts/main.gd').read_text(encoding='utf-8')).group(1)
tag = 'v' + version.replace('.', '')
run_id = uuid4().hex[:12]
exe = root / f'godot_game/builds/windows-v{version}/LoseToLoop.exe'
env = dict(os.environ)
env.pop('LTL_DECISION_URL', None)
env.pop('LTL_DECISION_TOKEN', None)
report = []
cases = [
    ('smoke', ['--release-smoke'], 'RELEASE_EXPORT_OK'),
    ('mouse', ['--rain-qa'], 'RAIN_CHAPTER_QA_OK'),
    ('touch', ['--rain-qa', '--touch', '--silent', '--mobile-layout'], 'RAIN_CHAPTER_QA_OK'),
    ('opening', ['--opening-qa'], 'OPENING_QA_OK'),
    ('tutorial', ['--tutorial-qa', '--touch'], 'TUTORIAL_QA_OK'),
    ('overload-mouse', ['--overload-qa'], 'OVERLOAD_INPUT_OK'),
    ('overload-touch', ['--overload-qa', '--touch', '--silent'], 'OVERLOAD_INPUT_OK'),
    ('door-mouse', ['--door-qa'], 'DOOR_INPUT_OK'),
    ('door-touch', ['--door-qa', '--touch', '--silent', '--mobile-layout'], 'DOOR_INPUT_OK'),
]
if '--smoke-only' in sys.argv:
    cases = cases[:1]
elif '--chapter-only' in sys.argv:
    cases = cases[1:3]
elif '--overload-only' in sys.argv:
    cases = [cases[0], *cases[5:]]
elif '--tutorial-overload-only' in sys.argv:
    cases = [cases[0], *cases[4:]]
elif '--opening-and-later' in sys.argv:
    cases = [cases[0], *cases[3:]]
for name, args, marker in cases:
    env['APPDATA'] = str(root / f'.tools/release-{tag}-profile/{run_id}/{name}')
    Path(env['APPDATA']).mkdir(parents=True, exist_ok=True)
    log = root / f'tools/release-{tag}-export-{name}.log'
    captures = root / f'playtest/{tag}/{name}'
    captures.mkdir(parents=True, exist_ok=True)
    log.unlink(missing_ok=True)
    result = subprocess.run([
        str(exe), '--audio-driver', 'Dummy', '--log-file', str(log), '--resolution',
        '1440x1080' if 'touch' in name else '1280x720', '--',
        *args, f'--capture={captures.as_posix()}',
    ], env=env, timeout=240)
    output = log.read_text(encoding='utf-8', errors='replace')
    checked = output.replace('ERROR: Failed to read the root certificate store.', 'ENVIRONMENT NOTICE: certificate store unavailable.')
    assert result.returncode == 0 and marker in output, f'{name}: export verification failed, see {log}'
    assert not any(line.startswith(('ERROR:', 'SCRIPT ERROR:')) for line in checked.splitlines()), f'{name}: engine error, see {log}'
    counts = re.search(re.escape(marker) + r':\s*(\d+) checks', output)
    report.append({'case': name, 'status': 'passed', 'checks': int(counts.group(1)) if counts else None, 'log': str(log), 'captures': str(captures), 'isolated_appdata': env['APPDATA']})
    (root/f'playtest/{tag}/windows-current-run.json').write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8')
    print(f'WINDOWS_RELEASE_{name.upper()}_OK', flush=True)
name = 'windows-first-chapter-report.json' if '--chapter-only' in sys.argv else 'windows-release-smoke-report.json' if '--smoke-only' in sys.argv else 'windows-overload-report.json' if '--overload-only' in sys.argv else 'windows-layout-overload-report.json' if '--tutorial-overload-only' in sys.argv else 'windows-release-report.json'
(root / f'playtest/{tag}' / name).write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding='utf-8')
