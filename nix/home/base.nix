{
  pkgs,
  lib,
  ...
}:
let
  mypkgs = import ../pkg {
    inherit pkgs;
  };
in
{
  home.packages = mypkgs ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [ pkgs.wl-clipboard-rs ];
}
