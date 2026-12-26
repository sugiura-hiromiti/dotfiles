{
  layers.base.xdg-env.home =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.base.xdg-env;
      home = config.home.homeDirectory;
    in
    {
      options.dotfiles.base.xdg-env.enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether to export XDG paths to the session of the Home.";
      };

      config = lib.mkIf cfg.enable {
        home.sessionVariables = {
          XDG_CONFIG_HOME = "${home}/.config";
          XDG_DATA_HOME = "${home}/.local/share";
          XDG_STATE_HOME = "${home}/.local/state";
          XDG_CACHE_HOME = "${home}/.cache";
        };
      };
    };
}
