# The values of the Browsers based on Firefox, this Program and glide, both
# functions of `pkgs`: `addons`, the add-ons of Firefox in the NUR, and
# `shared`, the policies, the settings and the extensions that both install,
# and the types that make either the default Browser.
{ nur, ... }:
let
  # The add-ons of Firefox in the NUR, from the nur input instead of an overlay
  # of nixpkgs.
  addons =
    pkgs:
    (import nur {
      nurpkgs = pkgs;
      inherit pkgs;
    }).repos.rycee.firefox-addons;
in
{
  layers.programs.firefox.values.addons = addons;

  layers.programs.firefox.values.shared =
    pkgs:
    let
      firefoxAddons = addons pkgs;
    in
    {
      policies = {
        DisablePocket = true;
        DontCheckDefaultBrowser = true;
        DisableAppUpdate = true;

        EnableTrackingProtection = {
          Value = true;
          Locked = true;
          Cryptomining = true;
          Fingerprinting = true;
        };

        # 既存の他の policies もここへ移動
      };

      settings = {
        "browser.autofocus" = false;
        "browser.startup.page" = 3;
        "browser.startup.homepage" = "https://www.google.com";
        "browser.uidensity" = 1;
        "browser.translations.enable" = false;
        "browser.bookmarks.restore_default_bookmarks" = false;
        "browser.toolbars.bookmarks.visibility" = "never";
        "browser.bookmarks.showMobileBookmarks" = false;
        "browser.crashReports.unsubmittedCheck.autoSubmit2" = true;
        "browser.toolbarbuttons.introduced.sidebar-button" = false;
        "widget.use-xdg-desktop-portal.file-picker" = 1;
        "widget.use-xdg-desktop-portal.mime-handler" = 1;
        "widget.use-xdg-desktop-portal.settings" = 1;
        "widget.use-xdg-desktop-portal.open-url" = 1;
        "extensions.autoDisableScopes" = 0;
        "sidebar.visibility" = "hide-sidebar";
        "sidebar.main.tools" = "syncedtabs,bookmarks,passwords";
        "sidebar.verticalTabs" = false;

        # 既存の他の共通 settings もここへ移動
      };

      # The MIME types that the desktop entry of a Firefox-based Browser opens as
      # the default Browser.
      mimeTypes = [
        "text/html"
        "application/xhtml+xml"
        "x-scheme-handler/http"
        "x-scheme-handler/https"
      ];

      # The URL schemes that make the app of a Firefox-based Browser the default
      # Browser of macOS. macOS changes https and HTML files together with http.
      urlSchemes = [ "http" ];

      extensions = [
        firefoxAddons.bitwarden
        firefoxAddons.darkreader
        # firefoxAddons.ff2mpv
        # firefoxAddons.org-capture
        firefoxAddons.ublock-origin
      ];
    };
}
