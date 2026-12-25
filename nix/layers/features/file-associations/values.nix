# `automatic`: the Program that each category of file-associations defaults
# to without a handler, while the Program is active, a function of the
# configuration of a Home. The adapters of both platforms read it. A Program
# that registers nothing in a category for the platform does not become a
# default there.
{ lib, ... }:
{
  layers.features.file-associations.values.automatic =
    config:
    let
      inherit (config.dotfiles) features programs;
    in
    lib.optionalAttrs features.file-associations.autoDefaults.enable (
      lib.filterAttrs (_: program: program != null && programs.${program}.active) {
        video = "mpv";
        audio = "mpv";
        image = "mpv";
        browser = features.desktop-integration.browser.selected;
        # Yazi opens in a Terminal through xdg-terminal-exec.
        directory = if programs.terminal-exec.active then "yazi" else null;
        textEditor = "emacs";
      }
    );
}
