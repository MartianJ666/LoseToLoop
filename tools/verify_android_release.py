"""Verify release metadata, alignment, certificate and absence of signing files."""
from pathlib import Path
from zipfile import ZipFile
import hashlib
import os
import subprocess
import configparser
import json
import io
from PIL import Image, ImageChops, ImageStat

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / 'godot_game'
presets = configparser.ConfigParser(interpolation=None)
presets.read(GAME/'export_presets.cfg',encoding='utf-8-sig')
section = next(s for s in presets.sections() if presets[s].get('platform')=='"Android"')
options = presets[section+'.options']
APK = GAME / json.loads(presets[section]['export_path'])
OUT = APK.parent
TOOLS = ROOT / '.tools/android-sdk/build-tools/35.0.1'
env = os.environ.copy()
env['JAVA_HOME'] = 'C:/Program Files/Eclipse Adoptium/jdk-21.0.11.10-hotspot'

def run(args):
    result = subprocess.run(args, env=env, capture_output=True, text=True, encoding='utf-8', errors='replace')
    if result.returncode:
        raise RuntimeError(result.stdout + result.stderr)
    return result.stdout

badging = run([str(TOOLS/'aapt.exe'), 'dump', 'badging', str(APK)])
assert json.loads(options['package/unique_name'])=='com.quastars.losetoloop'
assert f"name='com.quastars.losetoloop' versionCode='{options['version/code']}' versionName='{json.loads(options['version/name'])}'" in badging
assert hashlib.sha256((GAME/'assets/branding/android-icon-source.png').read_bytes()).hexdigest()=='7a8581a466e7dbb4e51877cf6cb359a6e3be096adac2c1c737a4a4075d211aa3'
assert "application-label:'失谐周期'" in badging
assert "sdkVersion:'24'" in badging
assert "native-code: 'arm64-v8a' 'x86_64'" in badging
assert 'application-debuggable' not in badging
assert 'uses-permission:' not in badging
manifest = run([str(TOOLS/'aapt.exe'), 'dump', 'xmltree', str(APK), 'AndroidManifest.xml'])
assert 'android:launchMode(0x0101001d)=(type 0x10)0x2' in manifest, 'Android requires singleTask to resume the existing Godot instance on API < 31'
assert 'android:debuggable' not in manifest or 'android:debuggable(0x0101000f)=(type 0x12)0x0' in manifest
alignment = run([str(TOOLS/'zipalign.exe'), '-c', '-P', '16', '-v', '4', str(APK)])
assert 'Verification succesful' in alignment
signer_jar = TOOLS / 'lib/apksigner.jar'
signature = run([str(Path(env['JAVA_HOME'])/'bin/java.exe'), '-jar', str(signer_jar), 'verify', '--verbose', '--print-certs', str(APK)])
expected_digest = '4a6797166970776c216b64b81584933b5c99abfc76511329dc4df59a4658172d'
assert expected_digest in signature.lower()
assert 'Verified using v2 scheme (APK Signature Scheme v2): true' in signature
assert 'Verified using v3 scheme (APK Signature Scheme v3): true' in signature
with ZipFile(APK) as bundle:
    assert bundle.testzip() is None
    if json.loads(options['version/name']) >= '0.6.2':
        assert b'application/config/use_custom_user_dir.mobile' in bundle.read('assets/project.binary'), 'Android save directory override missing'
    assert not any(name.lower().endswith(('.jks', '.keystore', '.passwords.txt', '.pem')) for name in bundle.namelist())
    for path in ['assets/export_presets.cfg', 'assets/.godot/export_credentials.cfg']:
        assert path not in bundle.namelist()
    icons = {
        'icon': 'android-icon-launcher.png',
        'icon_foreground': 'android-icon-foreground.png',
        'icon_background': 'android-icon-background.png',
        'icon_monochrome': 'android-icon-monochrome.png',
    }
    for name, source in icons.items():
        packed = Image.open(io.BytesIO(bundle.read('res/mipmap-xxxhdpi-v4/'+name+'.webp'))).convert('RGBA')
        expected = Image.open(GAME/'assets/branding'/source).convert('RGBA')
        expected = expected.resize(packed.size, Image.Resampling.LANCZOS)
        difference = ImageStat.Stat(ImageChops.difference(packed, expected)).mean
        assert max(difference)<10, f'APK launcher icon differs from approved artwork: {name}, {difference}'
summary = '\n'.join(line for line in badging.splitlines() if line.startswith((
    'package:', 'sdkVersion:', 'targetSdkVersion:', 'native-code:', 'uses-gl-es:', 'supports-screens:')))
report = (summary + '\n\n' + signature + '\n16 KB page alignment: PASS\n'
          'APK CRC: PASS\nSigning credentials excluded: PASS\nDebuggable: false\n'
          'Requested Android permissions: none\n'
          'Launcher icons: approved main, adaptive foreground/background and themed disc verified\n')
(OUT/'验证报告.txt').write_text(report, encoding='utf-8')
digest = hashlib.sha256(APK.read_bytes()).hexdigest()
(OUT/'SHA256.txt').write_text(f'{digest}  {APK.name}\n', encoding='utf-8')
print(summary)
print(f'RELEASE_APK_OK: signature, certificate match, manifest, alignment and contents ({APK.stat().st_size:,} bytes)')
