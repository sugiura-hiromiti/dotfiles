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
      shared = values.shared pkgs;
      firefoxAddons = values.addons pkgs;
    in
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

      programs.firefox = {
        enable = true;
        inherit (shared) policies;
        profiles.dflt = {
          isDefault = true;
          extensions = {
            # ここに挙げていない add-on は消す。
            force = true;
            packages = shared.extensions ++ [
              firefoxAddons.firefox-color
              firefoxAddons.vimium-c
              firefoxAddons.org-capture
            ];
          };
          inherit (shared) settings;
        };
      };
    };
}
