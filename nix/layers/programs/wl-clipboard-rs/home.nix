# wl-clipboard-rs, `wl-copy` and `wl-paste`, the clipboard of Wayland on the
# command line.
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
