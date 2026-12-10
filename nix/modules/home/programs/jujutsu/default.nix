{
  account ? { },
  config,
  lib,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
  jujutsuAccount = account.jujutsu or account.git or { };
  userSettings =
    lib.optionalAttrs (jujutsuAccount ? name) {
      inherit (jujutsuAccount) name;
    }
    // lib.optionalAttrs (jujutsuAccount ? email) {
      inherit (jujutsuAccount) email;
    };
in
mkProgram {
  inherit config;
  name = "jujutsu";
  description = "Jujutsu";
  implementation = {
    programs.jujutsu = {
      enable = true;
      # The editor comes from VISUAL, which the emacs Program sets.
      settings = lib.optionalAttrs (userSettings != { }) { user = userSettings; };
    };
  };
}
