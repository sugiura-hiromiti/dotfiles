# The Linux adapter of file-associations: the default applications of the
# desktop, which base writes to mimeapps.list.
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

      # The desktop entry of each Program in `choices`, a category of the
      # handlers to a Program or null, for each MIME type of its category.
      entriesOf = lib.concatMapAttrs (
        category: program:
        let
          handler = config.dotfiles.base.providers.handler.${program}.linux;
        in
        lib.optionalAttrs (program != null) (
          lib.genAttrs (handler.mimeTypes.${category} or [ ]) (_: [ handler.desktopId ])
        )
      );

      # Turning Org Protocol on selects its entry, so it does not depend on the
      # automatic defaults.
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

      # Each MIME type takes the entry of the last source that names it.
      config = lib.mkIf (cfg.active && pkgs.stdenv.hostPlatform.isLinux) {
        dotfiles.base.mime-apps.defaultApplications =
          entriesOf (automatic config) // orgProtocol // entriesOf cfg.handlers // cfg.linux.mime;
      };
    };
}
