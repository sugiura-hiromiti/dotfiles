# The Program that each category of fileAssociations defaults to without a
# handler, while the Program is active. The adapters of both platforms read
# it. A Program that registers nothing in a category for the platform does not
# become a default there.
{ config, lib }:
let
  inherit (config.dotfiles) features programs;
in
lib.optionalAttrs features.fileAssociations.autoDefaults.enable (
  lib.filterAttrs (_: program: program != null && programs.${program}.active) {
    video = "mpv";
    audio = "mpv";
    image = "mpv";
    browser = features.desktop-integration.browser.selected;
    # Yazi opens in a Terminal through xdg-terminal-exec.
    directory = if programs.terminal-exec.active then "yazi" else null;
    textEditor = "emacs";
  }
)
