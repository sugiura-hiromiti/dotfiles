{ nix-hazkey }:
{ config, lib, ... }:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) mkProgram;
  cfg = config.dotfiles.programs.hazkey;
in
{
  imports = [
    nix-hazkey.nixosModules.hazkey
    (mkProgram {
      name = "hazkey";
      description = "Hazkey input method";
      gui = true;
    })
  ];
  config = lib.mkIf cfg.active {
    services = {
      hazkey = {
        enable = true;
      };
    };
    i18n = {
      inputMethod = {
        fcitx5 = {
          settings = {
            inputMethod = {
              "Groups/0" = {
                DefaultIM = "hazkey";
              };
              "Groups/0/Items/1" = {
                Name = "hazkey";
              };
              "Groups/0/Items/2" = {
                Name = "skk";
              };
            };
          };
        };
      };
    };
  };
}
