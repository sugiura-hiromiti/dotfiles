# The `nix build` of an installer: it keeps what the app asks for, and the
# source that the app has staged, which the app removes afterwards.
set -eu

state=${BUILD_INSTALLER_TEST_STATE:?BUILD_INSTALLER_TEST_STATE is required}
repository=${BUILD_INSTALLER_TEST_REPOSITORY:?BUILD_INSTALLER_TEST_REPOSITORY is required}

if [ "$#" -ne 5 ] \
  || [ "$1" != build ] \
  || [ "$3" != --no-link ] \
  || [ "$4" != --print-out-paths ] \
  || [ "$5" != --no-update-lock-file ]
then
  printf 'unexpected nix invocation:' >&2
  printf ' %s' "$@" >&2
  printf '\n' >&2
  exit 64
fi

case "$2" in
  path:*#*) ;;
  *)
    printf 'unexpected flake reference: %s\n' "$2" >&2
    exit 64
    ;;
esac
stage_and_attribute=${2#path:}
stage=${stage_and_attribute%%#*}
attribute=${stage_and_attribute#*#}
case "$stage/" in
  "$repository"/*)
    printf 'stage was created inside the checkout: %s\n' "$stage" >&2
    exit 65
    ;;
esac

mkdir -p "$state"
count=0
if [ -e "$state/count" ]; then
  count=$(cat "$state/count")
fi
count=$((count + 1))
printf '%s\n' "$count" > "$state/count"
printf '%s\n' "$attribute" > "$state/attribute-$count"
printf '%s\n' "$stage" > "$state/stage-path-$count"
cp -a -- "$stage" "$state/stage-$count"

if [ "${BUILD_INSTALLER_TEST_FAIL:-0}" = 1 ]; then
  printf '%s\n' 'fixture build failed' >&2
  exit 3
fi
printf '/nix/store/fake-installer-%s\n' "$count"
