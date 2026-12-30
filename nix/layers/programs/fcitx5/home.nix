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
        description = "Home に足す、Fcitx5 の package。";
      };

      config = {
        home.packages = cfg.packages;
      };
    };
}
