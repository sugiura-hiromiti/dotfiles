# nixpkgs が build するのは、Linux 用だけ。
{
  layers.programs.wl-clipboard-rs.interface.platforms = [ "linux" ];
}
