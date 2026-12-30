set -eu

new_repository() {
  repository=$1
  mkdir -p "$repository"
  git -C "$repository" init -q
  printf '%s\n' L0 > "$repository/flake.lock"
  # app が持つ source は S0。変えておけば、どちらを有効にしたかが分かる。
  printf '%s\n' S1 > "$repository/source-marker"
  git -C "$repository" add flake.lock source-marker
  git -C "$repository" \
    -c user.name=fixture \
    -c user.email=fixture@example.invalid \
    commit -qm 'fixture baseline'
}

run_update() {
  repository=$1
  shift
  (
    cd "$repository"
    env "$@" "$UPDATE_APP" \
      --host test \
      --account tester \
      --theme dark \
      --session tty \
  )
}

run_nixos_update() {
  repository=$1
  shift
  (
    cd "$repository"
    env "$@" "$UPDATE_NIXOS_APP" \
      --host test \
      --account tester \
      --theme dark \
      --session tty
  )
}

run_operation() {
  repository=$1
  shift
  (
    cd "$repository"
    env "$@" "$OPERATION_APP"
  )
}

wait_for_file() {
  marker=$1
  pid=$2
  message=$3
  attempt=0
  while [ ! -e "$marker" ]; do
    if ! kill -0 "$pid" 2>/dev/null; then
      wait "$pid" || true
      printf '%s\n' "$message" >&2
      exit 1
    fi
    attempt=$((attempt + 1))
    if [ "$attempt" -gt 200 ]; then
      printf '%s\n' "$message" >&2
      kill "$pid" 2>/dev/null || true
      exit 1
    fi
    sleep 0.05
  done
}

root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT

check_selection() {
  case_name=$1
  identity=$2
  expected=$3
  shift 3
  repository="$root/$case_name-repo"
  state="$root/$case_name-state"
  new_repository "$repository"
  if [ -n "$identity" ]; then
    printf '%s\n' "$identity" > "$repository/identity.json"
  fi
  (
    cd "$repository"
    env TEST_STATE="$state" TEST_REPOSITORY="$repository" TEST_CANDIDATE=LA \
      DOTFILES_HOST=other "$UPDATE_NIXOS_APP" \
      --account tester --theme dark --session tty "$@"
  ) >"$root/$case_name.log" 2>&1 || {
    cat "$root/$case_name.log" >&2
    printf '成功するはずの %s が失敗した\n' "$case_name" >&2
    exit 1
  }
  test "$(cat "$state/preflight-targets")" = "$expected"
  test "$(cat "$state/activation")" = 'S0 LA'
}

check_selection_error() {
  case_name=$1
  identity=$2
  expected_error=$3
  shift 3
  repository="$root/$case_name-repo"
  state="$root/$case_name-state"
  new_repository "$repository"
  if [ -n "$identity" ]; then
    printf '%s\n' "$identity" > "$repository/identity.json"
  fi
  if (
    cd "$repository"
    env TEST_STATE="$state" TEST_REPOSITORY="$repository" TEST_CANDIDATE=LA \
      DOTFILES_HOST=test "$UPDATE_NIXOS_APP" \
      --account tester --theme dark --session tty "$@"
  ) >"$root/$case_name.log" 2>&1
  then
    printf '失敗するはずの %s が成功した\n' "$case_name" >&2
    exit 1
  fi
  grep -F "$expected_error" "$root/$case_name.log"
  test ! -e "$state/generated"
  test ! -e "$state/activation"
  test "$(cat "$repository/flake.lock")" = L0
}

check_selection explicit-deployment '' \
  'nixosConfigurations.nixos-qemu-tty-test.config.system.build.toplevel.drvPath' \
  --host test --deployment qemu
check_selection installed-deployment '{"host":"test","deployment":"qemu"}' \
  'nixosConfigurations.nixos-qemu-tty-test.config.system.build.toplevel.drvPath'
check_selection different-host '{"host":"test","deployment":"qemu"}' \
  'nixosConfigurations.nixos-parallels-tty-test.config.system.build.toplevel.drvPath' \
  --host other
check_selection logical-host '{"host":"logical-test","deployment":"qemu"}' \
  'nixosConfigurations.nixos-qemu-tty-test.config.system.build.toplevel.drvPath' \
  --host test
check_selection explicit-ignores-malformed '{broken' \
  'nixosConfigurations.nixos-qemu-tty-test.config.system.build.toplevel.drvPath' \
  --host test --deployment qemu
check_selection explicit-overrides-stale '{"host":"test","deployment":"removed"}' \
  'nixosConfigurations.nixos-qemu-tty-test.config.system.build.toplevel.drvPath' \
  --host test --deployment qemu
check_selection_error unknown-deployment '{"host":"test","deployment":"qemu"}' \
  'test に宣言されていない deployment：missing' --host test --deployment missing
check_selection_error stale-identity '{"host":"test","deployment":"removed"}' \
  '機器の identity にある deployment は、test に宣言されていない：removed' --host test
check_selection_error unready-deployment '' \
  'まだ機器の報告がない deployment：test/pending' --host test --deployment pending
check_selection_error no-default '' \
  'nodefault の deployment を決められない' --host nodefault
check_selection_error malformed-identity-host '{broken' \
  '機器の identity が正しくない' --deployment qemu
check_selection_error malformed-identity-deployment '{broken' \
  '機器の identity が正しくない' --host test
check_selection_error invalid-identity-host '{"host":1,"deployment":"qemu"}' \
  '機器の identity が正しくない'
check_selection_error invalid-identity-deployment '{"host":"test","deployment":""}' \
  '機器の identity が正しくない' --host test
check_selection_error unknown-explicit-host '{"host":"test","deployment":"qemu"}' \
  '対象の Host を決められない' --host missing --deployment qemu

publish_repo="$root/publish-repo"
publish_state="$root/publish-state"
new_repository "$publish_repo"
# Home だけの更新は、deployment を選ばないので、identity を読まない。
printf '%s\n' '{broken' > "$publish_repo/identity.json"
run_update "$publish_repo" \
  TEST_STATE="$publish_state" \
  TEST_REPOSITORY="$publish_repo" \
  TEST_CANDIDATE=LA
test "$(cat "$publish_repo/flake.lock")" = LA
test "$(cat "$publish_state/preflight")" = 'S0 LA'
test "$(cat "$publish_state/activation")" = 'S0 LA'

drift_repo="$root/drift-repo"
drift_state="$root/drift-state"
new_repository "$drift_repo"
run_update "$drift_repo" \
  TEST_STATE="$drift_state" \
  TEST_REPOSITORY="$drift_repo" \
  TEST_CANDIDATE=LA \
  TEST_BLOCK_AFTER_PREFLIGHT=1 \
  >"$root/drift.log" 2>&1 &
drift_pid=$!

wait_for_file \
  "$drift_state/after-preflight-waiting" \
  "$drift_pid" \
  '評価の後で待つ所まで進まなかった'
printf '%s\n' S2 > "$drift_repo/source-marker"
touch "$drift_state/release-after-preflight"
wait "$drift_pid"
test "$(cat "$drift_state/preflight")" = 'S0 LA'
test "$(cat "$drift_state/activation")" = 'S0 LA'
test "$(cat "$drift_repo/source-marker")" = S2
test "$(cat "$drift_repo/flake.lock")" = LA

failure_repo="$root/failure-repo"
failure_state="$root/failure-state"
new_repository "$failure_repo"
if run_update "$failure_repo" \
  TEST_STATE="$failure_state" \
  TEST_REPOSITORY="$failure_repo" \
  TEST_CANDIDATE=LA \
  TEST_FAIL_PREFLIGHT=1
then
  printf '%s\n' '評価が失敗したのに、update が成功した' >&2
  exit 1
fi
test "$(cat "$failure_repo/flake.lock")" = L0
test ! -e "$failure_state/activation"

multi_failure_repo="$root/multi-failure-repo"
multi_failure_state="$root/multi-failure-state"
new_repository "$multi_failure_repo"
if run_operation "$multi_failure_repo" \
  TEST_STATE="$multi_failure_state" \
  TEST_REPOSITORY="$multi_failure_repo" \
  TEST_CANDIDATE=LA \
  TEST_FAIL_PREFLIGHT_TARGET='homeConfigurations.home-test-second.activationPackage.drvPath'
then
  printf '%s\n' '2 つ目の構成の評価が失敗したのに、update が成功した' >&2
  exit 1
fi
test "$(cat "$multi_failure_repo/flake.lock")" = L0
test ! -e "$multi_failure_state/activation"
test "$(cat "$multi_failure_state/preflight")" = \
  "$(printf '%s\n%s' 'S0 LA' 'S0 LA')"
test "$(cat "$multi_failure_state/preflight-targets")" = \
  "$(printf '%s\n%s' \
    'homeConfigurations.home-test.activationPackage.drvPath' \
    'homeConfigurations.home-test-second.activationPackage.drvPath')"

build_failure_repo="$root/build-failure-repo"
build_failure_state="$root/build-failure-state"
new_repository "$build_failure_repo"
if run_operation "$build_failure_repo" \
  TEST_STATE="$build_failure_state" \
  TEST_REPOSITORY="$build_failure_repo" \
  TEST_CANDIDATE=LA \
  TEST_FAIL_BUILD=1
then
  printf '%s\n' 'build が失敗したのに、update が成功した' >&2
  exit 1
fi
test "$(cat "$build_failure_repo/flake.lock")" = L0
test ! -e "$build_failure_state/activation"
test "$(cat "$build_failure_state/build")" = \
  "$(printf '%s\n%s' \
    '/nix/store/homeConfigurations.home-test.activationPackage.drvPath.drv^*' \
    '/nix/store/homeConfigurations.home-test-second.activationPackage.drvPath.drv^*')"

activation_failure_repo="$root/activation-failure-repo"
activation_failure_state="$root/activation-failure-state"
new_repository "$activation_failure_repo"
if run_update "$activation_failure_repo" \
  TEST_STATE="$activation_failure_state" \
  TEST_REPOSITORY="$activation_failure_repo" \
  TEST_CANDIDATE=LA \
  TEST_FAIL_ACTIVATION=1
then
  printf '%s\n' '切り替えが失敗したのに、update が成功した' >&2
  exit 1
fi
test "$(cat "$activation_failure_repo/flake.lock")" = LA
test "$(cat "$activation_failure_state/activation")" = 'S0 LA'
test ! -e "$failure_repo/.git/dotfiles-update.lock"
test ! -e "$activation_failure_repo/.git/dotfiles-update.lock"

concurrent_repo="$root/concurrent-repo"
state_a="$root/state-a"
state_b="$root/state-b"
new_repository "$concurrent_repo"

concurrent_worktree="$root/concurrent-worktree"
git -C "$concurrent_repo" worktree add -q -b update-operation-b \
  "$concurrent_worktree" HEAD
test -f "$concurrent_worktree/.git"

common_a=$(git -C "$concurrent_repo" \
  rev-parse --path-format=absolute --git-common-dir)
common_b=$(git -C "$concurrent_worktree" \
  rev-parse --path-format=absolute --git-common-dir)
test "$common_a" = "$common_b"

run_update "$concurrent_repo" \
  TEST_STATE="$state_a" \
  TEST_REPOSITORY="$concurrent_repo" \
  TEST_CANDIDATE=LA \
  TEST_BLOCK_PREFLIGHT=1 \
  >"$root/a.log" 2>&1 &
pid_a=$!

wait_for_file \
  "$state_a/preflight-waiting" \
  "$pid_a" \
  'A が、評価で待つ所まで進まなかった'
test -d "$common_a/dotfiles-update.lock"

if run_update "$concurrent_worktree" \
  TEST_STATE="$state_b" \
  TEST_REPOSITORY="$concurrent_worktree" \
  TEST_CANDIDATE=LB \
  >"$root/b.log" 2>&1
then
  printf '%s\n' 'A が動いている間に、B が成功した' >&2
  touch "$state_a/release-preflight"
  wait "$pid_a"
  exit 1
fi

nixos_repo="$root/nixos-repo"
nixos_state="$root/nixos-state"
new_repository "$nixos_repo"

run_nixos_update "$nixos_repo" \
  TEST_STATE="$nixos_state" \
  TEST_REPOSITORY="$nixos_repo" \
  TEST_CANDIDATE=LA

test "$(cat "$nixos_state/preflight-targets")" = \
  'nixosConfigurations.nixos-parallels-tty-test.config.system.build.toplevel.drvPath'

nixos_legacy_session_repo="$root/nixos-legacy-session-repo"
nixos_legacy_session_state="$root/nixos-legacy-session-state"
new_repository "$nixos_legacy_session_repo"

if (
  cd "$nixos_legacy_session_repo"
  env \
    TEST_STATE="$nixos_legacy_session_state" \
    TEST_REPOSITORY="$nixos_legacy_session_repo" \
    TEST_CANDIDATE=LA \
    "$UPDATE_NIXOS_APP" \
      --host test \
      --account tester \
      --theme dark \
      --session tty \
      --system-session gui
) >"$root/nixos-legacy-session.log" 2>&1
then
  printf '%s\n' 'NixOS で、--system-session が通った' >&2
  exit 1
fi

grep -F -- \
  'NixOS では、--system-session は使えない。--session を使う' \
  "$root/nixos-legacy-session.log"

grep -F 'ほかの update が動いている' "$root/b.log"
test ! -e "$state_b/generated"
touch "$state_a/release-preflight"
wait "$pid_a"
test "$(cat "$state_a/preflight")" = 'S0 LA'
test "$(cat "$state_a/activation")" = 'S0 LA'
test "$(cat "$concurrent_repo/flake.lock")" = LA
test ! -e "$common_a/dotfiles-update.lock"
