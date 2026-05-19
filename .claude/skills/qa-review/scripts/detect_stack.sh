#!/usr/bin/env bash
set -euo pipefail
ROOT="${1:-.}"
cd "$ROOT"

stack=()
test_fw=()
build_tool="unknown"
test_dir="not detected"

has() { [ -e "$1" ]; }
any() { compgen -G "$1" > /dev/null 2>&1; }

if has build.gradle || has build.gradle.kts; then
  stack+=("Kotlin/Android"); test_fw+=("JUnit")
  build_tool="Gradle"
fi
if has package.json; then
  if has tsconfig.json; then stack+=("TypeScript"); else stack+=("JavaScript"); fi
  if has yarn.lock; then build_tool="Yarn"
  elif has pnpm-lock.yaml; then build_tool="pnpm"
  else build_tool="npm"; fi
fi
if has requirements.txt || has pyproject.toml || has setup.py; then
  stack+=("Python"); test_fw+=("pytest")
  [ "$build_tool" = "unknown" ] && build_tool="pip"
fi
has pubspec.yaml && { stack+=("Flutter/Dart"); test_fw+=("flutter_test"); }
has go.mod && { stack+=("Go"); test_fw+=("go test"); build_tool="go"; }
has Cargo.toml && { stack+=("Rust"); test_fw+=("cargo test"); build_tool="cargo"; }

if has package.json; then
  grep -q '"jest"' package.json 2>/dev/null && test_fw+=("Jest")
  grep -q '"vitest"' package.json 2>/dev/null && test_fw+=("Vitest")
  grep -q '"@playwright/test"' package.json 2>/dev/null && test_fw+=("Playwright")
  grep -q '"cypress"' package.json 2>/dev/null && test_fw+=("Cypress")
  grep -q '"detox"' package.json 2>/dev/null && test_fw+=("Detox")
fi
any 'jest.config.*' && test_fw+=("Jest")
any 'vitest.config.*' && test_fw+=("Vitest")
any 'playwright.config.*' && test_fw+=("Playwright")
any 'cypress.config.*' && test_fw+=("Cypress")
any '.detoxrc*' && test_fw+=("Detox")
has .maestro && test_fw+=("Maestro")

# Espresso (Android instrumented tests)
has src/androidTest && { test_fw+=("Espresso"); }

# XCUITest (native iOS — root-level *UITests/ or ios/*UITests/)
xcuitest_dir=$(find . -maxdepth 3 -name "*UITests" -type d 2>/dev/null | head -1 | sed 's|^\./||')
[ -n "$xcuitest_dir" ] && test_fw+=("XCUITest")

# Appium
if has package.json; then
  grep -q '"appium"' package.json 2>/dev/null && test_fw+=("Appium")
fi
any 'appium.config.*' && test_fw+=("Appium")
any 'wdio.conf.*'     && test_fw+=("Appium/WDIO")

e2e_dirs=()
has .maestro        && e2e_dirs+=(".maestro")
has e2e             && e2e_dirs+=("e2e")
has detox           && e2e_dirs+=("detox")
has src/androidTest && e2e_dirs+=("src/androidTest")
has appium          && e2e_dirs+=("appium")
has wdio            && e2e_dirs+=("wdio")
[ -n "$xcuitest_dir" ] && e2e_dirs+=("$xcuitest_dir")

for d in test tests __tests__ spec src/test src/androidTest src/commonTest e2e; do
  [ -d "$d" ] && test_dir="$d" && break
done

has_ci="no"
for c in .github/workflows Jenkinsfile .circleci .travis.yml .gitlab-ci.yml; do
  [ -e "$c" ] && has_ci="yes" && break
done

dedup() { printf '%s\n' "$@" | awk '!seen[$0]++' | paste -sd '+' -; }
stack_out=$(dedup "${stack[@]:-Unknown}")
fw_out=$(dedup "${test_fw[@]:-unknown}")

e2e_out=$(printf '%s\n' "${e2e_dirs[@]:-none}" | paste -sd ',' -)

cat <<OUT
stack=$stack_out
test_framework=$fw_out
build_tool=$build_tool
test_dir=$test_dir
e2e_dirs=$e2e_out
ci=$has_ci
OUT
