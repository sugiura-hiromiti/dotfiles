# Wayland の clipboard を command line から使う wl-clipboard-rs。
# command は、`wl-copy` と `wl-paste`。
{
  layers.programs.wl-clipboard-rs.home =
    {
      pkgs,
      ...
    }:
    {
      home.packages = [ pkgs.wl-clipboard-rs ];
    };
}
