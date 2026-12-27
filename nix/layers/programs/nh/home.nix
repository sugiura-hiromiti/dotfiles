# Nix の操作を助ける nh。Home の garbage collection もする。
{
  layers.programs.nh.home =
    { config, lib, ... }:
    {
      config = lib.mkIf config.dotfiles.programs.nh.active {
        programs.nh = {
          enable = true;
          clean.enable = true;
        };
      };
    };
}
