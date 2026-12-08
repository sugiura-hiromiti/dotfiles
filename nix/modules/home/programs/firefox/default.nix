{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
  cfg = config.dotfiles.programs.firefox;
  shared = import ../firefox-common.nix { inherit pkgs; };
  firefoxAddons = pkgs.nur.repos.rycee.firefox-addons;
in
mkProgram {
  inherit config;
  name = "firefox";
  description = "Firefox";

  # Adds Firefox to the Browser choices declared by desktopIntegration.
  imports = [
    {
      options.dotfiles.features.desktopIntegration.browser.provider = lib.mkOption {
        type = lib.types.nullOr (lib.types.enum [ "firefox" ]);
      };
    }
  ];

  options = {
    addons = {
      force = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether to remove Firefox add-ons not listed in Nix configuration.";
      };

      packages = lib.mkOption {
        type = lib.types.listOf lib.types.package;
        default = shared.extensions ++ [
          firefoxAddons.ff2mpv
          firefoxAddons.firefox-color
          firefoxAddons.vimium-c
          firefoxAddons.org-capture
        ];
        defaultText = lib.literalExpression ''
          with pkgs.nur.repos.rycee.firefox-addons; [
            firefox-color
            bitwarden
            darkreader
            ff2mpv
            org-capture
            vimium-c
          ]
        '';
        example = lib.literalExpression ''
          with pkgs.nur.repos.rycee.firefox-addons; [
            firefox-color
            bitwarden
            darkreader
            ff2mpv
            org-capture
            vimium-c
            ublock-origin
          ]
        '';
        description = "Firefox add-on packages to install in the default profile.";
      };
    };
  };

  always = {
    dotfiles.browserProviders.firefox.command = lib.escapeShellArg (
      lib.getExe config.programs.firefox.finalPackage
    );
  };

  implementation = {
    programs.firefox = {
      enable = true;
      inherit (shared) policies;
      nativeMessagingHosts = [ pkgs.ff2mpv-rust ];
      profiles = {
        dflt = {
          isDefault = true;
          extensions.force = cfg.addons.force;
          extensions.packages = cfg.addons.packages;
          settings = shared.settings // {
          };
        };
      };
    };
  };
}
