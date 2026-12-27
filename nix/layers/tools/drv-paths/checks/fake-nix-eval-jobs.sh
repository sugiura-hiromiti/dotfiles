# Stands in for nix-eval-jobs in the drv-paths tests. It records its arguments
# and prints the results of the case that DRV_PATHS_TEST_CASE names.
state=${DRV_PATHS_TEST_STATE:?DRV_PATHS_TEST_STATE is required}
printf '<%s>' "$@" >"$state/arguments"

home='{"attr":"home.h","attrPath":["home","h"],"drvPath":"/nix/store/h.drv"}'
nixos='{"attr":"nixos.n","attrPath":["nixos","n"],"drvPath":"/nix/store/n.drv"}'
darwin='{"attr":"darwin.d","attrPath":["darwin","d"],"drvPath":"/nix/store/d.drv"}'

case ${DRV_PATHS_TEST_CASE:?DRV_PATHS_TEST_CASE is required} in
  complete)
    # nix-eval-jobs prints each result when its worker finishes it.
    printf '%s\n' "$nixos" "$darwin" "$home"
    ;;
  error)
    printf '%s\n' "$home" "$darwin" \
      '{"attr":"nixos.n","attrPath":["nixos","n"],"error":"error: fake evaluation failure","fatal":false}'
    ;;
  missing)
    printf '%s\n' "$home" "$nixos"
    ;;
  unexpected)
    printf '%s\n' "$home" "$nixos" "$darwin" \
      '{"attr":"home.x","attrPath":["home","x"],"drvPath":"/nix/store/x.drv"}'
    ;;
  crashed)
    printf '%s\n' 'error: fake worker failure' >&2
    exit 1
    ;;
  *)
    printf 'unknown test case: %s\n' "$DRV_PATHS_TEST_CASE" >&2
    exit 64
    ;;
esac
