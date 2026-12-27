# Wayland の clipboard を command line から使う wl-clipboard-rs。
# command は、`wl-copy` と `wl-paste`。
{
  layers.programs.wl-clipboard-rs.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.wl-clipboard-rs.active {
        home.packages = [ pkgs.wl-clipboard-rs ];
      };
    };
}
