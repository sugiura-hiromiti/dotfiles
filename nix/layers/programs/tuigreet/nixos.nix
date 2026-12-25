# tuigreet, the text greeter, run by greetd. Whoever selects it gives the
# command that starts the session.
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
          description = "Text greeter package used by greetd.";
        };
        sessionCommand = lib.mkOption {
          type = lib.types.str;
          description = "Command that starts the session after the login.";
        };
        user = lib.mkOption {
          type = lib.types.str;
          default = "greeter";
          description = "User that runs the greeter.";
        };
      };

      config = lib.mkIf cfg.active {
        assertions = [
          {
            assertion = config.users.users ? ${cfg.user};
            message = "dotfiles.programs.tuigreet.user requires an existing users.users account.";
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
