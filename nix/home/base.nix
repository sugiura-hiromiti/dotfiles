{ pkgs, ... }:
let
  mypkgs = import ../pkg {
    inherit pkgs;
  };
in
{
  home.packages = mypkgs;
}
