# wl-clipboard-rs は、Wayland の clipboard を使う。nixpkgs が build するのは、
# Linux 用だけ。
{
  layers.programs.wl-clipboard-rs.interface.platforms = [ "linux" ];
}
