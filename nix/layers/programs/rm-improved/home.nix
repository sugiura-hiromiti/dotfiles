# rm-improved, `rip`, the replacement for rm with a focus on safety.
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
