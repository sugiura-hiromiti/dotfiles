# OpenSSH の client。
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
          description = "設定に include する file。";
        };

        settings = lib.mkOption {
          inherit (options.programs.ssh.settings) type;
          default = { };
          description = "接続先ごとの設定。";
        };
      };

      config = {
        programs.ssh = {
          enable = true;
          enableDefaultConfig = false;
          inherit (cfg) includes settings;
        };
      };
    };
}
