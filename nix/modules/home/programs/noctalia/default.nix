{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
  cfg = config.dotfiles.programs.noctalia;
in
{
  imports = [
    (mkProgram {
      name = "noctalia";
      description = "the Noctalia Wayland shell";
      gui = true;
    })
  ];

  options.dotfiles.programs.noctalia = {
    settings = lib.mkOption {
      # The attribute set form of the upstream option.
      inherit (pkgs.formats.toml { }) type;
      default = { };
      description = "Noctalia settings, written to the upstream `programs.noctalia.settings`.";
    };

    package = lib.mkOption {
      type = lib.types.nullOr lib.types.package;
      default = null;
      description = "Noctalia package. Null keeps the upstream Home Manager module default.";
    };
  };

  # The only module that writes the upstream `programs.noctalia`.
  config = lib.mkIf cfg.active {
    programs.noctalia = {
      enable = true;
      inherit (cfg) settings;
    }
    // lib.optionalAttrs (cfg.package != null) {
      inherit (cfg) package;
    };
  };
}
