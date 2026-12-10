{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
  cfg = config.dotfiles.programs.tuigreet;
in
mkProgram {
  inherit config;
  name = "tuigreet";
  description = "the tuigreet text greeter";

  options = {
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

  implementation = {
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
}
