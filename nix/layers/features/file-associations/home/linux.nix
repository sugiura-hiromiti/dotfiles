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
      inherit (config.dotfiles) programs;

      # 分類ごとの Program（か null）から、その分類の MIME type ごとの
      # desktop entry を作る。
      entriesOf = lib.concatMapAttrs (
        category: program:
        let
          handler = config.dotfiles.base.providers.handler.${program}.linux;
        in
        lib.optionalAttrs (program != null) (
          lib.genAttrs (handler.mimeTypes.${category} or [ ]) (_: [ handler.desktopId ])
        )
      );

      # Org Protocol を有効にすることが、その desktop entry を選ぶことなので、
      # `autoDefaults` には左右されない。
      orgProtocol = lib.optionalAttrs (programs.emacs.active && programs.emacs.orgProtocol.enable) {
        "x-scheme-handler/org-protocol" = [ "org-protocol.desktop" ];
      };
    in
    {
      options.dotfiles.features.file-associations.linux.mime = lib.mkOption {
        type = lib.types.attrsOf (
          lib.types.coercedTo lib.types.str lib.toList (lib.types.listOf lib.types.str)
        );
        default = { };
        example."application/pdf" = "org.pwmt.zathura.desktop";
        description = ''
          MIME type ごとの、それを開く desktop file ID（優先する順）。自動の既定にも
          handler にも勝つ。Program は要求しないので、desktop entry は別に入れておく。
        '';
      };

      # 同じ MIME type では、後のものが勝つ。
      config = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
        dotfiles.base.mime-apps.defaultApplications =
          entriesOf (automatic config) // orgProtocol // entriesOf cfg.handlers // cfg.linux.mime;
      };
    };
}
