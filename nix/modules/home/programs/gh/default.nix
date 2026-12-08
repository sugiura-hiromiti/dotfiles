{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
  cfg = config.dotfiles.programs.gh;
in
mkProgram {
  inherit config;
  name = "gh";
  description = "GitHub CLI";

  options.gitCredentialHelper = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to configure Git to use GitHub CLI as a credential helper.";
    };

    hosts = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [
        "https://github.com"
        "https://gist.github.com"
      ];
      description = "GitHub hosts to configure for the GitHub CLI credential helper.";
    };
  };

  implementation.programs.gh = {
    enable = true;
    inherit (cfg) gitCredentialHelper;
    settings = {
      git_protocol = "ssh";
      prompt = "enabled";
      color_labels = "enabled";
    };
  };
}
