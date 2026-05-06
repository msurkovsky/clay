#!/usr/bin/env bats
# Tests for the jq merge logic in install.sh.
# The MERGE_EXPR below must stay in sync with install.sh.

REPO_ROOT="$(cd "$(dirname "$BATS_TEST_DIRNAME")" && pwd)"

MERGE_EXPR='
  .[0] as $existing |
  .[1] as $new |
  $new * $existing |
  . + {
    hooks: (
      ($existing.hooks // {}) as $eh |
      ($new.hooks // {}) as $nh |
      (($eh | keys) + ($nh | keys) | unique) as $all_keys |
      $all_keys | reduce .[] as $k ({}; . + {
        ($k): (($eh[$k] // []) + ($nh[$k] // []) | unique_by(.hooks[0].command))
      })
    )
  }
'

do_merge() {
  jq -s "$MERGE_EXPR" "$1" "$2"
}

setup() {
  TMPDIR="$(mktemp -d)"
}

teardown() {
  rm -rf "$TMPDIR"
}

@test "merge: existing scalar wins over new" {
  printf '%s\n' '{"theme":"light"}' > "$TMPDIR/existing.json"
  printf '%s\n' '{"theme":"dark"}' > "$TMPDIR/new.json"
  result=$(do_merge "$TMPDIR/existing.json" "$TMPDIR/new.json" | jq -r '.theme')
  [ "$result" = "light" ]
}

@test "merge: new scalar added when absent from existing" {
  printf '%s\n' '{"theme":"light"}' > "$TMPDIR/existing.json"
  printf '%s\n' '{"theme":"dark","autoCompactEnabled":true}' > "$TMPDIR/new.json"
  result=$(do_merge "$TMPDIR/existing.json" "$TMPDIR/new.json" | jq -r '.autoCompactEnabled')
  [ "$result" = "true" ]
}

@test "merge: hook types from existing not in new are preserved" {
  printf '%s\n' '{"hooks":{"PostToolUse":[{"hooks":[{"type":"command","command":"post-hook"}]}]}}' > "$TMPDIR/existing.json"
  printf '%s\n' '{"hooks":{"PreToolUse":[{"hooks":[{"type":"command","command":"pre-hook"}]}]}}' > "$TMPDIR/new.json"
  result=$(do_merge "$TMPDIR/existing.json" "$TMPDIR/new.json")
  echo "$result" | jq -e '.hooks | has("PostToolUse")'
  echo "$result" | jq -e '.hooks | has("PreToolUse")'
}

@test "merge: duplicate hooks with same command are deduplicated" {
  HOOK='{"hooks":[{"type":"command","command":"rtk hook claude"}]}'
  printf '%s\n' "{\"hooks\":{\"PreToolUse\":[$HOOK]}}" > "$TMPDIR/existing.json"
  printf '%s\n' "{\"hooks\":{\"PreToolUse\":[$HOOK]}}" > "$TMPDIR/new.json"
  count=$(do_merge "$TMPDIR/existing.json" "$TMPDIR/new.json" | jq '.hooks.PreToolUse | length')
  [ "$count" -eq 1 ]
}

@test "merge: real settings files produce valid JSON" {
  result=$(do_merge "$REPO_ROOT/global/settings.json" "$REPO_ROOT/templates/project-settings.json")
  echo "$result" | jq empty
}
