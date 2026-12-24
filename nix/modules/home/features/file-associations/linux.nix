# The Linux adapter of fileAssociations: the default applications of the
# desktop, which base writes to mimeapps.list.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) implementFeature;
  cfg = config.dotfiles.features.fileAssociations;
  inherit (config.dotfiles) programs;
  automatic = import ./automatic.nix { inherit config lib; };

  # The desktop entry of each Program in `choices`, a category of the handlers
  # to a Program or null, for each MIME type of its category.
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
implementFeature {
  inherit config;
  name = "fileAssociations";

  options.dotfiles.features.fileAssociations.linux.mime = lib.mkOption {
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
  implementation.dotfiles.base.mime-apps.defaultApplications =
    lib.mkIf pkgs.stdenv.hostPlatform.isLinux
      (entriesOf automatic // orgProtocol // entriesOf cfg.handlers // cfg.linux.mime);
}
