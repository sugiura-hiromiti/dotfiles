# drv-paths のテストで、nix-eval-jobs の代わりをする。引数を記録し、
# DRV_PATHS_TEST_CASE が名指す場合の結果を出す。
state=${DRV_PATHS_TEST_STATE:?DRV_PATHS_TEST_STATE が要る}
printf '<%s>' "$@" >"$state/arguments"

home='{"attr":"home.h","attrPath":["home","h"],"drvPath":"/nix/store/h.drv"}'
nixos='{"attr":"nixos.n","attrPath":["nixos","n"],"drvPath":"/nix/store/n.drv"}'
darwin='{"attr":"darwin.d","attrPath":["darwin","d"],"drvPath":"/nix/store/d.drv"}'

case ${DRV_PATHS_TEST_CASE:?DRV_PATHS_TEST_CASE が要る} in
  complete)
    # nix-eval-jobs は、worker が終えた順に結果を出す。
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
    printf '知らない場合：%s\n' "$DRV_PATHS_TEST_CASE" >&2
    exit 64
    ;;
esac
