# terminal の中の Yazi で file を選ばせる xdg-desktop-portal-termfilechooser。
{
  config,
  lib,
  pkgs,
  layers,
  ...
}:
let
  inherit (layers.programs.termfilechooser.values) wrapper;
  cfg = config.dotfiles.programs.termfilechooser;
  package = pkgs.xdg-desktop-portal-termfilechooser;
  termfilechooserWrapper = wrapper pkgs {
    inherit package;
    inherit (cfg) terminal;
    fileManager = cfg.fileManager.package;
  };
in
{
  dotfiles.programs.niri.portals.termfilechooser = {
    inherit package;
    interfaces = [ "org.freedesktop.impl.portal.FileChooser" ];
  };

  xdg.configFile."xdg-desktop-portal-termfilechooser/config".text = ''
    [filechooser]
    cmd=${lib.getExe termfilechooserWrapper}
    default_dir=$HOME
    open_mode=suggested
    save_mode=suggested
  '';
}
