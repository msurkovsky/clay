#!/usr/bin/env bats
# Run: bats tests/   (requires: apt install bats)
bats_require_minimum_version 1.5.0

REPO_ROOT="$(cd "$(dirname "$BATS_TEST_DIRNAME")" && pwd)"

setup() {
  FAKE_HOME="$(mktemp -d)"
}

teardown() {
  rm -rf "$FAKE_HOME"
}

@test "gstack absent: output is valid JSON" {
  HOME="$FAKE_HOME" run --separate-stderr bash "$REPO_ROOT/hooks/check-gstack.sh"
  [ "$status" -eq 0 ]
  echo "$output" | jq empty
}

@test "gstack absent: permissionDecision is deny" {
  HOME="$FAKE_HOME" run --separate-stderr bash "$REPO_ROOT/hooks/check-gstack.sh"
  result=$(echo "$output" | jq -r '.hookSpecificOutput.permissionDecision')
  [ "$result" = "deny" ]
}

@test "gstack absent: hookEventName is PreToolUse" {
  HOME="$FAKE_HOME" run --separate-stderr bash "$REPO_ROOT/hooks/check-gstack.sh"
  result=$(echo "$output" | jq -r '.hookSpecificOutput.hookEventName')
  [ "$result" = "PreToolUse" ]
}

@test "gstack present: output is empty object" {
  mkdir -p "$FAKE_HOME/.claude/skills/gstack/bin"
  HOME="$FAKE_HOME" run bash "$REPO_ROOT/hooks/check-gstack.sh"
  [ "$status" -eq 0 ]
  [ "$(echo "$output" | jq -c '.')" = "{}" ]
}
