{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
  cfg = config.dotfiles.programs.firefox;
  shared = (import ../../../../layers/programs/firefox/values.nix).layers.programs.firefox.values.shared pkgs;
  firefoxAddons = pkgs.nur.repos.rycee.firefox-addons;
in
mkProgram {
  inherit config;
  name = "firefox";
  description = "Firefox";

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
          firefoxAddons.firefox-color
          firefoxAddons.vimium-c
          firefoxAddons.org-capture
        ];
        defaultText = lib.literalExpression ''
          with pkgs.nur.repos.rycee.firefox-addons; [
            firefox-color
            bitwarden
            darkreader
            org-capture
            vimium-c
            ublock-origin
          ]
        '';
        example = lib.literalExpression ''
          with pkgs.nur.repos.rycee.firefox-addons; [
            firefox-color
            bitwarden
            darkreader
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
    dotfiles.base.providers = {
      browser.firefox.command = lib.escapeShellArg (lib.getExe config.programs.firefox.finalPackage);
      handler.firefox = {
        linux = {
          desktopId = "firefox.desktop";
          mimeTypes.browser = shared.mimeTypes;
        };
        darwin = {
          app = "${config.programs.firefox.finalPackage}/Applications/Firefox.app";
          schemes.browser = shared.urlSchemes;
        };
      };
    };
  };

  implementation = {
    programs.firefox = {
      enable = true;
      inherit (shared) policies;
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
