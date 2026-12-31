set -eu

test_root=$(mktemp -d)
trap 'rm -rf "$test_root"' EXIT
export HOME="$test_root/home"
export XDG_CONFIG_HOME="$test_root/config"
export BUILD_INSTALLER_TEST_BUILDS="$test_root/builds"
mkdir -p "$HOME" "$XDG_CONFIG_HOME"

# Linux では、build する機器の identity を、本物の system と同じ path に置く。
# Darwin には、そのための preload hook がない。
if [ "$INSTALLER_IDENTITY_REDIRECT" = 1 ]; then
  cmp /etc/dotfiles/identity.json "$INSTALLED_IDENTITY"
fi

repository="$test_root/repository"
jj git init --colocate "$repository"

run_build() {
  (
    cd "$repository"
    DOTFILES_HOST=build-machine \
    DOTFILES_DEPLOYMENT=native \
      "$BUILD_INSTALLER_APP" "$@"
  )
}

# app は、`expected` の installer を 1 回だけ build し、その path を出す。
expect_build() {
  expected=$1
  shift
  : > "$BUILD_INSTALLER_TEST_BUILDS"
  test "$(run_build "$@")" = /nix/store/fake-installer
  test "$(cat "$BUILD_INSTALLER_TEST_BUILDS")" = ".#installers.$expected"
}

# app は、`message` を出して止まり、何も build しない。
expect_refusal() {
  message=$1
  shift
  : > "$BUILD_INSTALLER_TEST_BUILDS"
  if run_build "$@" > "$test_root/refusal.log" 2>&1; then
    printf '断るはずの引数を受け付けた：%s\n' "$*" >&2
    exit 1
  fi
  if ! grep -F -e "$message" "$test_root/refusal.log"; then
    cat "$test_root/refusal.log" >&2
    exit 1
  fi
  test ! -s "$BUILD_INSTALLER_TEST_BUILDS"
}

# deployment を名指さなければ、その Host の既定になる。session と theme は、
# いつも既定になる。
expect_build \
  x86_64-linux.test-host--deployment-parallels--session-default--theme-default \
  --host test-host
expect_build \
  x86_64-linux.test-host--deployment-qemu--session-default--theme-default \
  --host test-host --deployment qemu
expect_build \
  x86_64-linux.no-default--deployment-b--session-default--theme-default \
  --host no-default --deployment b
expect_build \
  x86_64-linux.test-host--deployment-native--session-last--theme-first \
  --target test-host--deployment-native--session-last--theme-first
# platform は、build する機器のものではなく、Host のもの。
expect_build \
  aarch64-linux.arm-host--deployment-native--session-default--theme-default \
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

# 新しい file も、build の前に取り込むので、Nix から見える。
touch "$repository/new"
run_build --host test-host
test "$(git -C "$repository" ls-files)" = new

# build が失敗したら、Nix の message と status で終わる。
status=0
BUILD_INSTALLER_TEST_FAIL=1 run_build --host test-host > "$test_root/failure.log" 2>&1 || status=$?
test "$status" = 3
grep -F 'fixture build failed' "$test_root/failure.log"
