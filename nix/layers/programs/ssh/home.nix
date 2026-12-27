# このリポジトリが設定する OpenSSH の client。include する file と、
# 接続先の設定は、Host が、Home の account のために渡す。
{
  layers.programs.ssh.home =
    {
      config,
      lib,
      options,
      ...
    }:
    let
      cfg = config.dotfiles.programs.ssh;
    in
    {
      options.dotfiles.programs.ssh = {
        includes = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "The files that the configuration of the client includes.";
        };

        settings = lib.mkOption {
          inherit (options.programs.ssh.settings) type;
          default = { };
          description = "The settings of the client, by the hosts that they are for.";
        };
      };

      config = lib.mkIf cfg.active {
        programs.ssh = {
          enable = true;
          enableDefaultConfig = false;
          inherit (cfg) includes settings;
        };
      };
    };
}
