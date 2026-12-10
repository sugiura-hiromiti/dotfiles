{
  account ? { },
  config,
  lib,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
  gitAccount = account.git or { };
  userSettings =
    lib.optionalAttrs (gitAccount ? name) {
      inherit (gitAccount) name;
    }
    // lib.optionalAttrs (gitAccount ? email) {
      inherit (gitAccount) email;
    };
in
mkProgram {
  inherit config;
  name = "git";
  description = "Git";
  implementation = {
    programs.git = {
      enable = true;
      # The editor comes from VISUAL, which the emacs Program sets.
      settings = {
        init.defaultBranch = "main";
        pull = {
          rebase = false;
          ff = "only";
        };
      }
      // lib.optionalAttrs (userSettings != { }) { user = userSettings; };
      includes = gitAccount.includes or [ ];
      ignores = [
        ".direnv/"
        ".serena/"
        ".DS_Store"
        "dist-newstyle/"
        ".agent-shell/"
      ];
    };
  };
}
