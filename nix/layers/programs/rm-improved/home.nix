# rm の代わりに使う、安全を重んじた rm-improved（command は `rip`）。
{ pkgs, ... }:
{
  home.packages = [ pkgs.rm-improved ];
}
