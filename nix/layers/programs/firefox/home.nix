# Firefox, with what the Browsers based on Firefox share (`values.nix`) and the
# add-ons of its default profile. It is a browser Provider, and a handler of
# web pages, whether or not it is selected.
{ config, ... }:
let
  inherit (config.layers.programs.firefox) values;
in
{
  layers.programs.firefox.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.programs.firefox;
      shared = values.shared pkgs;
      firefoxAddons = values.addons pkgs;
    in
    {
      options.dotfiles.programs.firefox = {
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
              with (import nur { nurpkgs = pkgs; inherit pkgs; }).repos.rycee.firefox-addons; [
                firefox-color
                bitwarden
                darkreader
                org-capture
                vimium-c
                ublock-origin
              ]
            '';
            example = lib.literalExpression ''
              with (import nur { nurpkgs = pkgs; inherit pkgs; }).repos.rycee.firefox-addons; [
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

      config = lib.mkMerge [
        {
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
        }
        (lib.mkIf config.dotfiles.programs.firefox.active {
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
        })
      ];
    };
}
