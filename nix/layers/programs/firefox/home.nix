{
  config,
  lib,
  pkgs,
  layers,
  ...
}:
let
  inherit (layers.programs.firefox) values;
  shared = values.shared pkgs;
  firefoxAddons = values.addons pkgs;
in
{
  xdg.mimeApps.defaultApplications = lib.genAttrs shared.mimeTypes (_: "firefox.desktop");
  dotfiles.programs.duti.schemes = lib.genAttrs shared.urlSchemes (
    _: "${config.programs.firefox.finalPackage}/Applications/Firefox.app"
  );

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
}
