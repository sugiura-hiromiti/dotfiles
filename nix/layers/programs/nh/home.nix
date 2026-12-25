# nh, the helper for Nix, which also collects the garbage of the Home.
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
