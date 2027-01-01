# installer の `nix build` の代わり。app が build を頼んだものを残す。
set -eu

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

printf '%s\n' "$2" >> "${BUILD_INSTALLER_TEST_BUILDS:?BUILD_INSTALLER_TEST_BUILDS が要る}"
if [ "${BUILD_INSTALLER_TEST_FAIL:-0}" = 1 ]; then
  printf '%s\n' 'fixture build failed' >&2
  exit 3
fi
printf '%s\n' /nix/store/fake-installer
