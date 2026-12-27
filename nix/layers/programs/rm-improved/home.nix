# rm の代わりに使う、安全を重んじた rm-improved（command は `rip`）。
{
  layers.programs.rm-improved.home =
    {
      pkgs,
      ...
    }:
    {
      home.packages = [ pkgs.rm-improved ];
    };
}
