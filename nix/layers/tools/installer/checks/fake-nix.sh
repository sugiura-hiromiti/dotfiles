# installer の `nix build` の代わり。app が何を頼んだかと、app が後で消す
# source の写しを、残しておく。
set -eu

state=${BUILD_INSTALLER_TEST_STATE:?BUILD_INSTALLER_TEST_STATE が要る}
repository=${BUILD_INSTALLER_TEST_REPOSITORY:?BUILD_INSTALLER_TEST_REPOSITORY が要る}

if [ "$#" -ne 5 ] \
  || [ "$1" != build ] \
  || [ "$3" != --no-link ] \
  || [ "$4" != --print-out-paths ] \
  || [ "$5" != --no-update-lock-file ]
then
  printf 'nix の引数が違う：' >&2
  printf ' %s' "$@" >&2
  printf '\n' >&2
  exit 64
fi

case "$2" in
  path:*#*) ;;
  *)
    printf 'flake の参照が違う：%s\n' "$2" >&2
    exit 64
    ;;
esac
stage_and_attribute=${2#path:}
stage=${stage_and_attribute%%#*}
attribute=${stage_and_attribute#*#}
case "$stage/" in
  "$repository"/*)
    printf 'checkout の中に source の写しを作った：%s\n' "$stage" >&2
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
