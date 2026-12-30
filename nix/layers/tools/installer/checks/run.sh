set -eu

test_root=$(mktemp -d)
trap 'chmod -R u+w "$test_root"; rm -rf "$test_root"' EXIT
export HOME="$test_root/home"
export XDG_CONFIG_HOME="$test_root/config"
mkdir -p "$HOME" "$XDG_CONFIG_HOME"

# Linux では、build する機器の identity を、本物の system と同じ path に置く。
# Darwin には、そのための preload hook がない。
if [ "$INSTALLER_IDENTITY_REDIRECT" = 1 ]; then
  cmp /etc/dotfiles/identity.json "$INSTALLED_IDENTITY"
fi

repository="$test_root/repository"
state="$test_root/state"
mkdir -p "$repository/bin" "$repository/tmp"

printf '%s\n' ignored.txt > "$repository/.gitignore"
printf '%s\n' baseline > "$repository/tracked.txt"
printf '%s\n' '#!/bin/sh' 'printf executable\n' > "$repository/bin/tool"
chmod 0755 "$repository/bin/tool"
ln -s tracked.txt "$repository/tracked-link"

git -C "$repository" init -q
git -C "$repository" add .
git -C "$repository" \
  -c user.name=fixture \
  -c user.email=fixture@example.invalid \
  commit -qm 'fixture baseline'
jj git init --colocate "$repository" >/dev/null

printf '%s\n' 'modified working-copy bytes' > "$repository/tracked.txt"
printf '%s\n' 'ignored one' > "$repository/ignored.txt"
printf '%s\n' 'unversioned one' > "$repository/unversioned.txt"

run_build() {
  (
    cd "$repository"
    BUILD_INSTALLER_TEST_REPOSITORY="$repository" \
    BUILD_INSTALLER_TEST_STATE="$state" \
    DOTFILES_HOST=build-machine \
    DOTFILES_DEPLOYMENT=native \
    TMPDIR="$repository/tmp" \
      "$BUILD_INSTALLER_APP" "$@"
  )
}

# app が始めた build の数。
builds() {
  if [ -e "$state/count" ]; then
    cat "$state/count"
  else
    echo 0
  fi
}

# app は、`expected` の installer を 1 回だけ build し、その path を出し、
# source の写しを残さない。
expect_build() {
  expected=$1
  shift
  number=$(($(builds) + 1))
  output=$(run_build "$@")
  test "$output" = "/nix/store/fake-installer-$number"
  test "$(builds)" = "$number"
  test "$(cat "$state/attribute-$number")" = "$expected"
  test ! -e "$(cat "$state/stage-path-$number")"
}

# app は、`message` を出して止まり、何も build しない。
expect_refusal() {
  message=$1
  shift
  number=$(builds)
  if run_build "$@" > "$test_root/refusal.log" 2>&1; then
    printf '断るはずの引数を受け付けた：%s\n' "$*" >&2
    exit 1
  fi
  if ! grep -F -e "$message" "$test_root/refusal.log"; then
    cat "$test_root/refusal.log" >&2
    exit 1
  fi
  test "$(builds)" = "$number"
}

# deployment を名指さなければ、その Host の既定になる。session と theme は、
# いつも既定になる。
expect_build \
  installers.x86_64-linux.test-host--deployment-parallels--session-default--theme-default \
  --host test-host

# source には、version 管理されている file が、working copy の中身のまま入る。
test "$(cat "$state/stage-1/tracked.txt")" = 'modified working-copy bytes'
test -L "$state/stage-1/tracked-link"
test "$(readlink "$state/stage-1/tracked-link")" = tracked.txt
test -x "$state/stage-1/bin/tool"
test ! -e "$state/stage-1/ignored.txt"
test ! -e "$state/stage-1/unversioned.txt"
test ! -e "$state/stage-1/.git"
test ! -e "$state/stage-1/.jj"
test ! -e "$repository/result"

# ほかの file が変わっても、source は変わらない。
printf '%s\n' 'ignored two' > "$repository/ignored.txt"
printf '%s\n' 'unversioned two' > "$repository/unversioned.txt"
expect_build \
  installers.x86_64-linux.test-host--deployment-parallels--session-default--theme-default \
  --host test-host
test "$(nix hash path "$state/stage-1")" = "$(nix hash path "$state/stage-2")"

expect_build \
  installers.x86_64-linux.test-host--deployment-qemu--session-default--theme-default \
  --host test-host --deployment qemu
expect_build \
  installers.x86_64-linux.no-default--deployment-b--session-default--theme-default \
  --host no-default --deployment b
expect_build \
  installers.x86_64-linux.test-host--deployment-native--session-last--theme-first \
  --target test-host--deployment-native--session-last--theme-first
# platform は、build する機器のものではなく、Host のもの。
expect_build \
  installers.aarch64-linux.arm-host--deployment-native--session-default--theme-default \
  --host arm-host

# 引数が足りなければ止まる。build する機器の Host にも installer があるが、
# その identity から補うことはない。
expect_refusal '--target か --host が要る'
expect_refusal '--deployment には --host が要る' --deployment native
target=test-host--deployment-qemu--session-default--theme-default
expect_refusal '--target は、--host や --deployment と一緒には使えない' --target "$target" --host test-host
expect_refusal '--target は、--host や --deployment と一緒には使えない' --target "$target" --deployment qemu
expect_refusal '--host の値が空' --host ''
expect_refusal '--target の値が空' --target ''
expect_refusal '--deployment の値が空' --host test-host --deployment ''

# どの Host も宣言していないものは、build しない。`no-default` には、
# 既定の deployment がない。
expect_refusal '宣言されていない NixOS の構成' --target test-host
expect_refusal '宣言されていない installer' --host undeclared
expect_refusal '宣言されていない installer' --host test-host --deployment undeclared
expect_refusal '宣言されていない installer' --host no-default

# build が失敗したら、Nix の message と status で終わり、source の写しを
# 残さない。
status=0
(
  export BUILD_INSTALLER_TEST_FAIL=1
  run_build --host test-host
) > "$test_root/failure.log" 2>&1 || status=$?
test "$status" = 3
grep -F 'fixture build failed' "$test_root/failure.log"
test ! -e "$(cat "$state/stage-path-$(builds)")"

unsafe_state="$test_root/unsafe-state"
if (
  cd "$repository"
  BUILD_INSTALLER_TEST_REPOSITORY="$repository" \
  BUILD_INSTALLER_TEST_STATE="$unsafe_state" \
    "$BUILD_INSTALLER_UNSAFE_TEMP_APP" --host test-host
) > "$test_root/unsafe.log" 2>&1
then
  printf '%s\n' 'checkout の中に source の写しを作ったのに、成功した' >&2
  exit 1
fi
grep -F 'checkout の中には、source の写しを作らない' "$test_root/unsafe.log"
test ! -e "$unsafe_state/count"
test ! -e "$repository/in-checkout-stage"
