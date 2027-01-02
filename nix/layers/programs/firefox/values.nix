# Firefox を元にした browser（この Program と glide）が共有するもの。
{ nur, ... }:
let
  # NUR にある Firefox の add-on。
  addons =
    pkgs:
    (import nur {
      nurpkgs = pkgs;
      inherit pkgs;
    }).repos.rycee.firefox-addons;
in
{
  inherit addons;

  shared =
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
      };

      # 既定の app として開く MIME type。file のものは、Glide で開けると
      # 確かめた形式だけにする（wav や avi は、開けない）。xdg-open は
      # 別名をたどらないので、shared-mime-info が file に付ける名前を書く。
      mimeTypes = [
        "text/html"
        "application/xhtml+xml"
        "x-scheme-handler/http"
        "x-scheme-handler/https"

        "application/pdf"
        "image/jpeg"
        "image/png"
        "video/matroska"
        "video/mp4"
        "video/quicktime"
        "video/webm"
        "audio/aac"
        "audio/flac"
        "audio/matroska"
        "audio/mp4"
        "audio/mpeg"
        "audio/x-opus+ogg"
        "audio/x-vorbis+ogg"
      ];

      # macOS で、既定の browser として開く URL scheme。macOS は、http を
      # 変えると、https と HTML の file も一緒に変える。
      urlSchemes = [ "http" ];

      extensions = [
        firefoxAddons.bitwarden
        firefoxAddons.darkreader
        firefoxAddons.ublock-origin
      ];
    };
}
