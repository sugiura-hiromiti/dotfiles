# launchd が起動する app（GUI の app など）は、shell の環境変数を
# 受け取らない。
{
  layers.base.xdg-env.darwin =
    { config, lib, ... }:
    let
      inherit (config.dotfiles.base) paths;
    in
    {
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
}
