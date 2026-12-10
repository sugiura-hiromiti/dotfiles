{
  accounts,
  config,
  lib,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
  inherit (config.services.greetd.settings.default_session) user;
in
mkProgram {
  inherit config;
  name = "noctalia-greeter";
  description = "the Noctalia greeter";

  options.defaultSession = lib.mkOption {
    type = lib.types.str;
    example = "niri";
    description = "Name of the session entry that the greeter selects.";
  };

  implementation = {
    services.displayManager.noctalia-greeter = {
      enable = true;
      passwordlessSyncUsers = [ accounts.primary ];
      settings = {
        session.default = config.dotfiles.programs.noctalia-greeter.defaultSession;
        keyboard.layout = "us";
      };
    };

    dotfiles.nixos.preservation.directories = [
      {
        directory = "/var/lib/noctalia-greeter";
        # Appearance sync rejects a root-owned state directory.
        inherit user;
        inherit (config.users.users.${user}) group;
        mode = "0750";
      }
    ];
  };
}
