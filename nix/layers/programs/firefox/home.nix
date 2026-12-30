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
            description = "ここに挙げていない add-on を消すかどうか。";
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
            description = "既定の profile に入れる add-on。";
          };
        };
      };

      config = {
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
    };
}
