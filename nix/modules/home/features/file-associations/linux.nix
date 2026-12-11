# The Linux adapter of fileAssociations: the default applications of the
# desktop, which base writes to mimeapps.list.
{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) implementFeature;
  cfg = config.dotfiles.features.fileAssociations;
  inherit (config.dotfiles) handlerProviders programs;

  # The desktop entry of each Program in `choices`, a category of the handlers
  # to a Program or null, for each MIME type of its category.
  entriesOf = lib.concatMapAttrs (
    category: program:
    let
      handler = handlerProviders.${program};
    in
    lib.optionalAttrs (program != null) (
      lib.genAttrs (handler.mimeTypes.${category} or [ ]) (_: [ handler.desktopId ])
    )
  );

  # The Program that each category defaults to without a handler, while the
  # Program is active. Yazi opens in a Terminal through xdg-terminal-exec.
  automatic = lib.filterAttrs (_: program: program != null && programs.${program}.active) {
    video = "mpv";
    audio = "mpv";
    image = "mpv";
    browser = config.dotfiles.features.desktopIntegration.browser.selected;
    directory = if programs.terminal-exec.active then "yazi" else null;
    textEditor = "emacs";
  };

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
  implementation.dotfiles.mimeApps.defaultApplications =
    lib.optionalAttrs cfg.autoDefaults.enable (entriesOf automatic)
    // orgProtocol
    // entriesOf cfg.handlers
    // cfg.linux.mime;
}
