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
# Run outside the source checkout, before Tycho resolves its target definition.
(
  cd "${RUNNER_TEMP:?}"
  mvn -B -ntp org.apache.maven.plugins:maven-install-plugin:3.1.4:install-file \
    -DgroupId=org.eclipse -DartifactId=eclipse-sdk-prereqs \
    -Dversion=4.41.0-SNAPSHOT -Dpackaging=target -Dfile="$dir/eclipse-sdk-prereqs.target"
)
echo "MAVEN_ARGS=${MAVEN_ARGS:-} -Declipse-sdk-repo=https://download.eclipse.org/eclipse/updates/4.41/R-4.41-202608281142/" >> "${GITHUB_ENV:?}"
