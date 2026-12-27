# file-associations の、Linux のための adapter。desktop の既定の app を
# 決める。それを mimeapps.list に書くのは base。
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

      # `choices` は、handler の分類ごとに、Program か null を持つ。
      # その Program の desktop entry を、分類に入る MIME type ごとに並べる。
      entriesOf = lib.concatMapAttrs (
        category: program:
        let
          handler = config.dotfiles.base.providers.handler.${program}.linux;
        in
        lib.optionalAttrs (program != null) (
          lib.genAttrs (handler.mimeTypes.${category} or [ ]) (_: [ handler.desktopId ])
        )
      );

      # Org Protocol を有効にすることが、その desktop entry を選ぶことになる。
      # だから、自動の既定には左右されない。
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
          MIME types and the desktop file IDs that open them, in order of
          preference. An entry replaces the automatic default and the handler of
          its MIME type. Its desktop entries come from elsewhere: no Program is
          requested for them.
        '';
      };

      # 同じ MIME type が何度も挙がるときは、最後のものの desktop entry を
      # 使う。
      config = lib.mkIf (cfg.active && pkgs.stdenv.hostPlatform.isLinux) {
        dotfiles.base.mime-apps.defaultApplications =
          entriesOf (automatic config) // orgProtocol // entriesOf cfg.handlers // cfg.linux.mime;
      };
    };
}
