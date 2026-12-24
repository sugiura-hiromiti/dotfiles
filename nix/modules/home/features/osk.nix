{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) implementFeature;
in
implementFeature {
  inherit config;
  name = "osk";
  imports = [ ../../shared/features/osk.nix ];

  implementation = {
    dotfiles = {
      programs.wvkbd.requestedBy.osk = "osk shows and hides wvkbd";
      base.session.barButtons.osk = lib.mapAttrs (_: lib.mkDefault) {
        glyph = "keyboard";
        tooltip = "Toggle on-screen keyboard";
        command = [ "osk-toggle" ];
      };
    };
    home = {
      packages = [
        (pkgs.writeShellApplication {
          name = "osk-toggle";
          text = "exec ${config.dotfiles.programs.wvkbd.toggleCommand}";
        })
      ];
    };
  };
}
