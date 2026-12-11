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
        description = "Firefox add-on packages to install in the default profile, besides ff2mpv.";
      };
    };

    ff2mpv = shared.ff2mpv.options;
  };

  always = {
    dotfiles = {
      browserProviders.firefox.command = lib.escapeShellArg (
        lib.getExe config.programs.firefox.finalPackage
      );
      handlerProviders.firefox = {
        desktopId = "firefox.desktop";
        mimeTypes.browser = shared.mimeTypes;
      };
    };
  };

  implementation = {
    xdg.configFile = lib.mkIf cfg.ff2mpv.enable (shared.ff2mpv.configFile cfg.ff2mpv.player);
    programs.firefox = {
      enable = true;
      inherit (shared) policies;
      nativeMessagingHosts = lib.optional cfg.ff2mpv.enable shared.ff2mpv.nativeMessagingHost;
      profiles = {
        dflt = {
          isDefault = true;
          extensions.force = cfg.addons.force;
          extensions.packages = cfg.addons.packages ++ lib.optional cfg.ff2mpv.enable shared.ff2mpv.addon;
          settings = shared.settings // {
          };
        };
      };
    };
  };
}
