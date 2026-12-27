# file-associations の、Darwin のための adapter。macOS の既定の app を決める。
# それを macOS に渡すのは base。
{ config, ... }:
let
  inherit (config.layers.features.file-associations.values) automatic;
in
{
  layers.features.file-associations.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.features.file-associations;

      # `choices` は、handler の分類ごとに、Program か null を持つ。
      # その Program の app を、分類に入る file の type か
      # URL scheme（`kind`）ごとに並べる。
      entriesOf =
        kind:
        lib.concatMapAttrs (
          category: program:
          let
            handler = config.dotfiles.base.providers.handler.${program}.darwin;
          in
          lib.optionalAttrs (program != null && handler != null) (
            lib.genAttrs (handler.${kind}.${category} or [ ]) (_: handler.app)
          )
        );
    in
    {
      # 同じ type や scheme が何度も挙がるときは、最後のものの app を使う。
      config = lib.mkIf (cfg.active && pkgs.stdenv.hostPlatform.isDarwin) {
        dotfiles.base.launch-services = lib.genAttrs [ "types" "schemes" ] (
          kind: entriesOf kind (automatic config) // entriesOf kind cfg.handlers
        );
      };
    };
}
