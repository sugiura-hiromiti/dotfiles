{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "niri";
  description = "the Niri session";

  # What a greeter needs to start the session.
  options.session = {
    desktopName = lib.mkOption {
      type = lib.types.str;
      default = "niri";
      readOnly = true;
      description = "Name of the session's entry in the display manager.";
    };
    command = lib.mkOption {
      type = lib.types.str;
      default = lib.getExe' config.programs.niri.package "niri-session";
      defaultText = lib.literalExpression ''lib.getExe' config.programs.niri.package "niri-session"'';
      readOnly = true;
      description = "Command that starts the session.";
    };
  };

  implementation.programs.niri = {
    enable = true;
    useNautilus = false;
  };
}
