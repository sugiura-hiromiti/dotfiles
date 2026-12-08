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
    dotfiles.programs.wvkbd.requestedBy.osk = "osk shows and hides wvkbd";
    home = {
      packages = [
        (pkgs.writeShellScriptBin "osk-toggle" ''
          exec ${config.dotfiles.programs.wvkbd.toggleCommand}
        '')
      ];
    };
  };
}
