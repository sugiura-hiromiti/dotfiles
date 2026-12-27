# rm の代わりに使う、安全を重んじた rm-improved（command は `rip`）。
{
  layers.programs.rm-improved.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.rm-improved.active {
        home.packages = [ pkgs.rm-improved ];
      };
    };
}
