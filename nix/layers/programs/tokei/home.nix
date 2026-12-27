# コードの行数を数える tokei。
{
  layers.programs.tokei.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.tokei.active {
        home.packages = [ pkgs.tokei ];
      };
    };
}
