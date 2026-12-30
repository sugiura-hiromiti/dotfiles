# text の greeter の tuigreet。greetd が動かす。
{
  layers.programs.tuigreet.nixos =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.programs.tuigreet;
    in
    {
      options.dotfiles.programs.tuigreet = {
        package = lib.mkOption {
          type = lib.types.package;
          default = pkgs.tuigreet;
          defaultText = lib.literalExpression "pkgs.tuigreet";
          description = "tuigreet の package。";
        };
        sessionCommand = lib.mkOption {
          type = lib.types.str;
          description = "login の後に、session を起動する command。";
        };
        user = lib.mkOption {
          type = lib.types.str;
          default = "greeter";
          description = "greeter を動かす user。";
        };
      };

      config = {
        assertions = [
          {
            assertion = config.users.users ? ${cfg.user};
            message = "dotfiles.programs.tuigreet.user の user（${cfg.user}）が、users.users にない。";
          }
        ];

        environment.systemPackages = [ cfg.package ];
        services.greetd = {
          enable = true;
          useTextGreeter = true;
          settings.default_session = {
            command = lib.escapeShellArgs [
              (lib.getExe cfg.package)
              "--remember"
              "--cmd"
              cfg.sessionCommand
            ];
            inherit (cfg) user;
          };
        };
      };
    };
}
