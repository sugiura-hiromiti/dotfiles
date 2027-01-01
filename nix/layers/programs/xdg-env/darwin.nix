# XDG の path を launchd に渡す agent。launchd が起動する app（GUI の app など）は、
# shell の環境変数を受け取らない。上流の `launchd.user.envVariables` は、login の
# ときには効かない。
{
  config,
  identity,
  lib,
  ...
}:
let
  inherit (config.users.users.${identity.account}) home;
in
{
  launchd.user.agents."xdg-env".serviceConfig = {
    RunAtLoad = true;
    KeepAlive = false;
    ProgramArguments = [
      "/bin/sh"
      "-c"
      ''
        /bin/launchctl setenv XDG_CONFIG_HOME ${lib.escapeShellArg "${home}/.config"}
        /bin/launchctl setenv XDG_DATA_HOME ${lib.escapeShellArg "${home}/.local/share"}
        /bin/launchctl setenv XDG_STATE_HOME ${lib.escapeShellArg "${home}/.local/state"}
        /bin/launchctl setenv XDG_CACHE_HOME ${lib.escapeShellArg "${home}/.cache"}
      ''
    ];
  };
}
