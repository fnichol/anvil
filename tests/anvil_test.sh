#!/usr/bin/env sh
# shellcheck disable=SC3043

# shuck: source=_ksh_local.sh
. "${0%/*}/_ksh_local.sh"

oneTimeSetUp() {
  commonOneTimeSetUp

  # shuck: source=../vendor/lib/libsh.full.sh
  . "$SRC_ROOT/vendor/lib/libsh.full.sh"
}

setUp() {
  commonSetUp

  # shuck: source=../lib/anvil/anvil.sh
  . "${SRC:=lib/anvil/anvil.sh}"
}

testInstallsPathDefaultsToXdgDataHome() {
  unset XDG_DATA_HOME

  run anvil_installs_path

  assertTrue 'function failed' "$return_status"
  assertStdoutContains "$HOME/.local/share/anvil/installs"
  assertStderrNull
}

testInstallsPathRespectsXdgDataHome() {
  export XDG_DATA_HOME="$tmpdir/data"

  run anvil_installs_path

  assertTrue 'function failed' "$return_status"
  assertStdoutContains "$XDG_DATA_HOME/anvil/installs"
  assertStderrNull
}

testExtractAssetUnpacksGzipTarball() {
  mkdir -p "$tmpdir/src/anvil-1.0" "$tmpdir/work"
  echo "payload" >"$tmpdir/src/anvil-1.0/file"
  (cd "$tmpdir/src" && tar czf "$tmpdir/work/anvil-1.0.tar.gz" anvil-1.0)
  cd "$tmpdir/work" || fail 'cannot enter work directory'

  run extract_asset "anvil-1.0.tar.gz"

  assertTrue 'function failed' "$return_status"
  assertEquals 'payload' "$(cat "$tmpdir/work/anvil-1.0/file")"
}

testInstallReleaseRefusesMissingSource() {
  # An empty source would otherwise be copied as `/.`, the whole filesystem.
  # The stub keeps this test harmless if the guard is ever lost.
  # shellcheck disable=SC2329
  cp() { echo "$*" >>"$tmpdir/cp_calls"; }

  run install_release "" "$tmpdir/installs" "1.0" "anvil"
  unset -f cp

  assertFalse 'should fail' "$return_status"
  assertFalse 'should not copy' "[ -e '$tmpdir/cp_calls' ]"
  assertFalse 'should not create the destination' "[ -e '$tmpdir/installs' ]"
  assertStdoutContains 'No extracted release'
}

testVersionLtReturnsTrueWhenPatchOlder() {
  assertTrue '0.1.0 < 0.1.1' "anvil_version_lt 0.1.0 0.1.1"
}

testVersionLtReturnsTrueWhenMinorOlder() {
  assertTrue '0.1.0 < 0.2.0' "anvil_version_lt 0.1.0 0.2.0"
}

testVersionLtReturnsTrueWhenMajorOlder() {
  assertTrue '0.9.9 < 1.0.0' "anvil_version_lt 0.9.9 1.0.0"
}

testVersionLtReturnsFalseWhenEqual() {
  assertFalse '0.1.0 !< 0.1.0' "anvil_version_lt 0.1.0 0.1.0"
}

testVersionLtReturnsFalseWhenNewer() {
  assertFalse '0.2.0 !< 0.1.0' "anvil_version_lt 0.2.0 0.1.0"
}

testLatestAnvilVersionParsesTagName() {
  # shellcheck disable=SC2329
  download() {
    printf '{"tag_name":"v0.2.0","name":"Anvil 0.2.0"}' >"$2"
  }

  run latest_anvil_version

  assertTrue 'function failed' "$return_status"
  assertStdoutEquals '0.2.0'
  assertStderrNull
}

testLatestAnvilVersionReturnsEmptyOnDownloadFailure() {
  # shellcheck disable=SC2329
  download() {
    return 1
  }

  run latest_anvil_version

  assertTrue 'function should not fail' "$return_status"
  assertStdoutEquals ''
  assertStderrNull
}

# shuck: source=test_helpers.sh
. "${0%/*}/test_helpers.sh"

shell_compat "$0"

# shuck: source=../vendor/lib/shunit2.sh
. "${0%/*}/../$shunit2RelRoot"
