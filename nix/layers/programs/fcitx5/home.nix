# The Fcitx 5 packages that a Host adds to the Home.
{
  layers.programs.fcitx5.home =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.programs.fcitx5;
    in
    {
      options.dotfiles.programs.fcitx5.packages = lib.mkOption {
        type = lib.types.listOf lib.types.package;
        default = [ ];
        description = "Additional Fcitx 5 user packages to install.";
      };

      config = lib.mkIf config.dotfiles.programs.fcitx5.active {
        home.packages = cfg.packages;
      };
    };
}
