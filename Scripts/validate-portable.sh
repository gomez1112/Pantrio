#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "Parsing all Swift source files..."
find "$ROOT" -path '*/.build' -prune -o -name '*.swift' -print0 \
  | xargs -0 -n1 -P4 swiftc -frontend -parse

echo "Running PantrioCore Swift Testing suites..."
(
  cd "$ROOT/Packages/PantrioCore"
  swift test --parallel
)

echo "Validating property lists and entitlements..."
python3 - "$ROOT" <<'PY'
from pathlib import Path
import plistlib
import sys

root = Path(sys.argv[1])
for suffix in (".plist", ".entitlements", ".xcprivacy"):
    for path in root.rglob(f"*{suffix}"):
        if ".build" in path.parts:
            continue
        with path.open("rb") as handle:
            plistlib.load(handle)
        print(f"  OK {path.relative_to(root)}")
PY

echo "Validating StoreKit configuration JSON..."
python3 -m json.tool "$ROOT/Configuration/Pantrio.storekit" >/dev/null

echo "Validating the Xcode project structure and shared scheme..."
plutil -lint "$ROOT/Pantrio.xcodeproj/project.pbxproj" >/dev/null
python3 - "$ROOT" <<'PYPROJECT'
from pathlib import Path
import json
import plistlib
import subprocess
import sys
import xml.etree.ElementTree as ET

root = Path(sys.argv[1])
project = root / "Pantrio.xcodeproj"
pbx_path = project / "project.pbxproj"
scheme_path = project / "xcshareddata/xcschemes/Pantrio.xcscheme"

ET.parse(scheme_path)
scheme_text = scheme_path.read_text()
assert '../Configuration/Pantrio.storekit' in scheme_text
assert (root / 'Configuration/Pantrio.storekit').is_file()

converted = subprocess.check_output(
    ['plutil', '-convert', 'json', '-o', '-', str(pbx_path)],
    text=True,
)
pbx = json.loads(converted)
objects = pbx['objects']
targets = [value for value in objects.values() if value.get('isa') == 'PBXNativeTarget']
assert {target['name'] for target in targets} == {
    'Pantrio', 'PantrioWidgets', 'PantrioReceiptShare', 'PantrioTests'
}

pbx_text = pbx_path.read_text()
for expected in (
    'IPHONEOS_DEPLOYMENT_TARGET = "27.0";',
    'MACOSX_DEPLOYMENT_TARGET = "27.0";',
    'SWIFT_STRICT_CONCURRENCY = "complete";',
    'SWIFT_VERSION = "6.0";',
):
    assert expected in pbx_text, expected

source_roots = ('PantrioApp', 'PantrioWidgets', 'PantrioReceiptShare', 'PantrioTests')
source_files = [
    path
    for source_root in source_roots
    for path in (root / source_root).rglob('*.swift')
]
source_names = [path.name for path in source_files]
assert len(source_names) == len(set(source_names)), 'Duplicate Swift source basenames found.'
missing = [str(path.relative_to(root)) for path in source_files if path.name not in pbx_text]
assert not missing, f'Swift sources missing from the Xcode project: {missing}'

expected_by_target = {
    'Pantrio': {path.name for path in (root / 'PantrioApp').rglob('*.swift')},
    'PantrioWidgets': {path.name for path in (root / 'PantrioWidgets').rglob('*.swift')},
    'PantrioReceiptShare': {
        path.name for path in (root / 'PantrioReceiptShare').rglob('*.swift')
    },
    'PantrioTests': {path.name for path in (root / 'PantrioTests').rglob('*.swift')},
}
for target in targets:
    source_phase_ids = [
        phase_id
        for phase_id in target.get('buildPhases', [])
        if objects[phase_id].get('isa') == 'PBXSourcesBuildPhase'
    ]
    assert len(source_phase_ids) == 1, target['name']
    names = set()
    for build_file_id in objects[source_phase_ids[0]].get('files', []):
        file_ref_id = objects[build_file_id]['fileRef']
        path = objects[file_ref_id].get('path') or objects[file_ref_id].get('name')
        if path and path.endswith('.swift'):
            names.add(Path(path).name)
    assert names == expected_by_target[target['name']], (
        target['name'],
        sorted(expected_by_target[target['name']] - names),
        sorted(names - expected_by_target[target['name']]),
    )

management_path = project / 'xcshareddata/xcschememanagement.plist'
with management_path.open('rb') as handle:
    plistlib.load(handle)

print(f"  OK 4 native targets, {len(source_files)} target Swift sources, shared scheme")
PYPROJECT

echo "Checking forbidden architecture patterns..."
if rg -n --glob '*.swift' \
  '\bObservableObject\b|@Published\b|\bDispatchQueue\b|\bAnyView\b|\bGeometryReader\b|String\s*\(\s*format:' \
  "$ROOT"; then
  echo "Forbidden pattern found." >&2
  exit 1
fi

echo "Portable validation passed. Apple target compilation still requires Xcode with the requested SDKs."
