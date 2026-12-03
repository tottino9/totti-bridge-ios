#!/usr/bin/env bash
set -euo pipefail
: "${KOTLIN_CHECK_TOOLS:?Set to directory containing Kotlin 2.0.21 compiler/stdlib and coroutines 1.9.0 jars}"
root="$(cd "$(dirname "$0")/.." && pwd)"
build="$(mktemp -d)"
trap 'rm -rf "$build"' EXIT
classpath="$(find "$KOTLIN_CHECK_TOOLS" -maxdepth 1 -name '*.jar' -print | paste -sd: -)"
java -cp "$classpath" org.jetbrains.kotlin.cli.jvm.K2JVMCompiler \
    -no-stdlib -no-reflect -classpath "$classpath" -d "$build/checks.jar" \
    "$root/android-readiness-validation/app/src/main/java/com/helm/rode/RodeClient.kt" \
    "$root"/preflight/readiness-jvm/*.kt
java -cp "$build/checks.jar:$classpath" com.helm.rode.ReadinessChecksKt
