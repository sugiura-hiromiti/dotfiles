# Gives the XDG base directories of the primary account, from the entry of
# the base unit `paths`, to the apps that launchd starts, such as GUI apps.
{
  layers.base.xdg-env.darwin =
    {
      config,
      lib,
      ...
    }:
    let
      cfg = config.dotfiles.base.xdg-env;
      inherit (config.dotfiles.base) paths;
    in
    {
      options.dotfiles.base.xdg-env.enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether to export XDG paths to GUI apps through launchd.";
      };

      config = lib.mkIf cfg.enable {
        launchd.user.agents."xdg-env".serviceConfig = {
          RunAtLoad = true;
          KeepAlive = false;
          ProgramArguments = [
            "/bin/sh"
            "-c"
            ''
              /bin/launchctl setenv XDG_CONFIG_HOME ${lib.escapeShellArg paths.configHome}
              /bin/launchctl setenv XDG_DATA_HOME ${lib.escapeShellArg paths.dataHome}
              /bin/launchctl setenv XDG_STATE_HOME ${lib.escapeShellArg paths.stateHome}
              /bin/launchctl setenv XDG_CACHE_HOME ${lib.escapeShellArg paths.cacheHome}
            ''
          ];
        };
      };
    };
}
