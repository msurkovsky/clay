#!/usr/bin/env bats
# Tests for install.sh behavior when stdin is not a tty.

REPO_ROOT="$(cd "$(dirname "$BATS_TEST_DIRNAME")" && pwd)"

setup() {
  FAKE_HOME="$(mktemp -d)"
}

teardown() {
  rm -rf "$FAKE_HOME"
}

@test "non-interactive: fails with message when gstack absent" {
  HOME="$FAKE_HOME" run bash "$REPO_ROOT/install.sh" <<< ""
  [ "$status" -eq 1 ]
  [[ "$output" == *"Non-interactive"* ]]
}

@test "non-interactive: fails with message when caveman absent but gstack present" {
  mkdir -p "$FAKE_HOME/.claude/skills/gstack/bin"
  HOME="$FAKE_HOME" run bash "$REPO_ROOT/install.sh" <<< ""
  [ "$status" -eq 1 ]
  [[ "$output" == *"Non-interactive"* ]]
}
