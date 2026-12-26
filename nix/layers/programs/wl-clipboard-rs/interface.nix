# wl-clipboard-rs reaches the clipboard of Wayland, and nixpkgs builds it for
# Linux only.
{
  layers.programs.wl-clipboard-rs.interface.platforms = [ "linux" ];
}
