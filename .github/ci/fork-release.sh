#!/usr/bin/env bash
# The fork still builds Eclipse 4.41. Its Maven snapshots and I-build repository
# can expire. Use the corresponding release commit and verify both input files.
set -euo pipefail
dir=$(realpath -m "${1:-../eclipse-platform-parent}")
base='https://raw.githubusercontent.com/eclipse-platform/eclipse.platform.releng.aggregator/10be605e8924c917d5f0013930278a2b1cb756f5'
mkdir -p "$dir"
cd "$dir"
curl -fsSL --max-time 90 "$base/eclipse-platform-parent/pom.xml" -o pom.xml
curl -fsSL --max-time 90 "$base/eclipse.platform.releng.prereqs.sdk/eclipse-sdk-prereqs.target" -o eclipse-sdk-prereqs.target
sha256sum --check <<'DIGESTS'
ba0faef6c195c0085259919d21aa72c992ffe28a9930ab13ee699f0fb627de31  pom.xml
357ac57ce7f146a6f077c9e5db17443e0c85393d0820089953d737d074378476  eclipse-sdk-prereqs.target
DIGESTS
# The upstream version check forces Maven snapshot updates. A locally
# installed SNAPSHOT can still resolve to a removed timestamped artifact.
# Point only the CI parent copy at the verified file through Tycho's file input.
python3 - "$dir" <<'PY'
from pathlib import Path
import sys
from xml.sax.saxutils import escape

directory = Path(sys.argv[1])
target = Path("eclipse-sdk-prereqs.target").resolve(strict=True)
source = Path("pom.xml").read_text(encoding="utf-8")
coordinate = """<artifact>
              <groupId>org.eclipse</groupId>
              <artifactId>eclipse-sdk-prereqs</artifactId>
              <version>4.41.0-SNAPSHOT</version>
            </artifact>"""
if source.count(coordinate) != 1:
    raise SystemExit("Expected one matching Eclipse SDK target in the release parent")
prepared = source.replace(coordinate, f"<file>{escape(str(target))}</file>")
(directory / "pom.xml").write_text(prepared, encoding="utf-8")
PY
echo "MAVEN_ARGS=${MAVEN_ARGS:-} -Declipse-sdk-repo=https://download.eclipse.org/eclipse/updates/4.41/R-4.41-202608281142/" >> "${GITHUB_ENV:?}"
