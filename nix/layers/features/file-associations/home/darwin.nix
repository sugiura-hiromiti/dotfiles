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

      # 分類ごとの Program（か null）から、その分類の file の種類か
      # URL scheme（`kind`）ごとの app を作る。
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
      # 同じ file の種類や scheme では、後のものが勝つ。
      config = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
        dotfiles.base.launch-services = lib.genAttrs [ "types" "schemes" ] (
          kind: entriesOf kind (automatic config) // entriesOf kind cfg.handlers
        );
      };
    };
}
