{
  lib,
  pkgs,
  home-manager,
  catppuccin,
  # The NixOS configuration a Home embedded in NixOS receives; null evaluates
  # a standalone Home.
  osConfig ? null,
}:
let
  hmLib = import "${home-manager}/modules/lib/stdlib-extended.nix" lib;
  hmModules = import "${home-manager}/modules/modules.nix" {
    inherit pkgs;
    lib = hmLib;
    useNixpkgsModule = false;
  };
  standIn = import ./stand-in-program.nix { inherit lib; };
in
feature: extra:
(hmLib.evalModules {
  class = "homeManager";
  specialArgs = {
    modulesPath = "${home-manager}/modules";
  }
  # Home Manager's NixOS module passes these two arguments.
  // lib.optionalAttrs (osConfig != null) {
    inherit osConfig;
    osClass = "nixos";
  };
  modules = hmModules ++ [
    catppuccin.homeModules.catppuccin
    ../../modules/shared/runtime.nix
    ../../modules/shared/base/theme.nix
    ../../modules/home/base/mime-apps.nix
    ../../modules/home/base/providers.nix
    ../../modules/home/base/session.nix
    ../../modules/home/features/desktop-integration.nix
    ../../modules/home/features/terminal.nix
    ../../modules/home/programs/kitty
    (standIn "emacs")
    (standIn "yazi")
    {
      home = {
        username = "desktop-integration-test";
        homeDirectory = "/home/desktop-integration-test";
        stateVersion = "26.05";
      };
      # Programs read the flavor that the shared theme derives from the runtime
      # context; Catppuccin stays disabled.
      dotfiles.runtime = {
        theme = "dark";
        session = "gui";
      };
      dotfiles.features = {
        terminal = {
          enable = lib.mkDefault true;
          provider = lib.mkDefault "kitty";
        };
        desktopIntegration = {
          mimeApps.enable = lib.mkDefault false;
          orgProtocol.enable = lib.mkDefault false;
        }
        // feature;
      };
    }
    extra
  ];
}).config
