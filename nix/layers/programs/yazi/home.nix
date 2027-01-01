# terminal の file manager の Yazi。
{ lib, pkgs, ... }:
{
  # desktop entry は Terminal=true で、xdg-terminal-exec が、
  # terminal の中で開く。
  xdg.mimeApps.defaultApplications = lib.genAttrs [
    "inode/directory"
    "text/uri-list"
  ] (_: "yazi.desktop");

  programs.yazi = {
    enable = true;
    plugins = { inherit (pkgs.yaziPlugins) chmod git; };
    settings = builtins.fromTOML (builtins.readFile ./config/yazi.toml);
    keymap = builtins.fromTOML (builtins.readFile ./config/keymap.toml);
    initLua = ./config/init.lua;
  };
}
