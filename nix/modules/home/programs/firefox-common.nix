{ pkgs }:
let
  inherit (pkgs) lib;
  addons = pkgs.nur.repos.rycee.firefox-addons;
in
{
  # Web Playback: the ff2mpv add-on sends the URL of a page to the native
  # messaging host ff2mpv-rust, which starts the player with it.
  ff2mpv = {
    options = {
      enable = lib.mkEnableOption "ff2mpv, which sends the URL of a page to mpv";
      player = lib.mkOption {
        type = lib.types.package;
        description = "mpv package whose main program receives the URLs.";
      };
    };
    addon = addons.ff2mpv;
    nativeMessagingHost = pkgs.ff2mpv-rust;
    # The configuration of ff2mpv-rust, which every Browser shares. The
    # arguments are its defaults: `--` keeps a URL from passing options to mpv.
    # It is a path, not text: text from a second Browser would join two
    # documents, and the check of upstream writers stops a second path.
    configFile = player: {
      "ff2mpv-rust.json".source = (pkgs.formats.json { }).generate "ff2mpv-rust.json" {
        player_command = lib.getExe player;
        player_args = [
          "--no-terminal"
          "--"
        ];
      };
    };
  };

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

  extensions = [
    addons.bitwarden
    addons.darkreader
    # addons.ff2mpv
    # addons.org-capture
    addons.ublock-origin
  ];
}
