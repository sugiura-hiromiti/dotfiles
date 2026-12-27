set -eu

test_root=$(mktemp -d)
trap 'chmod -R u+w "$test_root"; rm -rf "$test_root"' EXIT
export HOME="$test_root/home"
export XDG_CONFIG_HOME="$test_root/config"
mkdir -p "$HOME" "$XDG_CONFIG_HOME"

# On Linux, the build machine has an identity of its own, at the path where a
# system has it. Darwin runs the same cases without the Linux preload hook.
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

# The number of builds that the app has started.
builds() {
  if [ -e "$state/count" ]; then
    cat "$state/count"
  else
    echo 0
  fi
}

# The app builds the installer at `expected` once, prints its path, and leaves
# no staged source.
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

# The app stops with `message`, and builds nothing.
expect_refusal() {
  message=$1
  shift
  number=$(builds)
  if run_build "$@" > "$test_root/refusal.log" 2>&1; then
    printf 'accepted: %s\n' "$*" >&2
    exit 1
  fi
  if ! grep -F -e "$message" "$test_root/refusal.log"; then
    cat "$test_root/refusal.log" >&2
    exit 1
  fi
  test "$(builds)" = "$number"
}

# A Host alone means its default deployment, and always its default session and
# theme.
expect_build \
  installers.x86_64-linux.test-host--deployment-parallels--session-default--theme-default \
  --host test-host

# The source has the versioned files as the working copy has them.
test "$(cat "$state/stage-1/tracked.txt")" = 'modified working-copy bytes'
test -L "$state/stage-1/tracked-link"
test "$(readlink "$state/stage-1/tracked-link")" = tracked.txt
test -x "$state/stage-1/bin/tool"
test ! -e "$state/stage-1/ignored.txt"
test ! -e "$state/stage-1/unversioned.txt"
test ! -e "$state/stage-1/.git"
test ! -e "$state/stage-1/.jj"
test ! -e "$repository/result"

# The other files do not change the source.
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
# The platform is that of the Host, not that of the build machine.
expect_build \
  installers.aarch64-linux.arm-host--deployment-native--session-default--theme-default \
  --host arm-host

# The app asks for what it needs. It does not take it from the identity of the
# build machine, whose Host has installers too.
expect_refusal '--target or --host is required'
expect_refusal '--deployment requires --host' --deployment native
target=test-host--deployment-qemu--session-default--theme-default
expect_refusal '--target cannot be combined' --target "$target" --host test-host
expect_refusal '--target cannot be combined' --target "$target" --deployment qemu
expect_refusal '--host must not be empty' --host ''
expect_refusal '--target must not be empty' --target ''
expect_refusal '--deployment must not be empty' --host test-host --deployment ''

# It builds nothing that no Host declares. `no-default` has no deployment that
# a person means who names none.
expect_refusal 'not a declared NixOS target' --target test-host
expect_refusal 'not a declared installer selection' --host undeclared
expect_refusal 'not a declared installer selection' --host test-host --deployment undeclared
expect_refusal 'not a declared installer selection' --host no-default

# When the build fails, the app ends with the message and the status of Nix,
# and leaves no staged source.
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
  printf '%s\n' 'checkout-contained stage unexpectedly succeeded' >&2
  exit 1
fi
grep -F 'refusing to stage inside the checkout' "$test_root/unsafe.log"
test ! -e "$unsafe_state/count"
test ! -e "$repository/in-checkout-stage"
