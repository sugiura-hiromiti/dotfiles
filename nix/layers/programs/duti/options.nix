# 既定の app にする app が、自分の開けるものを足す。app は `home.packages` で
# 入れておく。
{ lib, ... }:
let
  apps =
    description:
    lib.mkOption {
      type = lib.types.attrsOf lib.types.pathInStore;
      default = { };
      inherit description;
    };
in
{
  types = apps "file の種類（点の付いた拡張子か、uniform type identifier）ごとの、既定の app。";
  schemes = apps "URL scheme ごとの、既定の app。";
}
