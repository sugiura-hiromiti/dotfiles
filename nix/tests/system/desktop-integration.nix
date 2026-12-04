{
  lib,
  pkgs,
  self,
}:
let
  homeCases = lib.cartesianProduct {
    host = [
      "x86_64-linux-a"
      "aarch64-linux-a"
    ];
    theme = [
      "light"
      "dark"
    ];
    session = [
      "gui"
      "tty"
    ];
  };
  deployments = {
    x86_64-linux-a = [ "native" ];
    aarch64-linux-a = [
      "parallels"
      "qemu"
    ];
  };
  systemCases = lib.concatMap (
    case: map (deployment: case // { inherit deployment; }) deployments.${case.host}
  ) homeCases;
  homeName = case: "${case.host}--account-a--theme-${case.theme}--session-${case.session}";
  systemName =
    case: "${case.host}--deployment-${case.deployment}--theme-${case.theme}--session-${case.session}";
  expect = name: condition: lib.assertMsg condition "desktopIntegration hosts: ${name}";
  chooser = "org.freedesktop.impl.portal.FileChooser";
  chooserConfig = "xdg-desktop-portal-termfilechooser/config";
  providerPortal = "xdg-desktop-portal/portals/termfilechooser.portal";
  homePortal = "xdg-desktop-portal/niri-portals.conf";
  systemPortal = "xdg/${homePortal}";
  # The Home selects only the FileChooser; the session's other choices stay in
  # the system file.
  homeSelection = "[preferred]\n${chooser}=termfilechooser\n";
  # The system keeps the Niri session's policy. With useNautilus = false it
  # selects GTK for the FileChooser, which the Home selection overrides.
  portalPolicy = {
    default = "gnome;gtk";
    "org.freedesktop.impl.portal.Access" = "gtk";
    ${chooser} = "gtk";
    "org.freedesktop.impl.portal.Notification" = "gtk";
    "org.freedesktop.impl.portal.Secret" = "gnome-keyring";
  };
  systemPortals = [
    "xdg-desktop-portal-gnome"
    "xdg-desktop-portal-gtk"
    "gnome-keyring"
  ];
  desktopMime = {
    "inode/directory" = [ "yazi.desktop" ];
    "text/uri-list" = [ "yazi.desktop" ];
    "text/plain" = [ "emacsclient.desktop" ];
    "x-scheme-handler/org-protocol" = [ "org-protocol.desktop" ];
    "text/html" = [ "glide.desktop" ];
    "application/xhtml+xml" = [ "glide.desktop" ];
    "x-scheme-handler/http" = [ "glide.desktop" ];
    "x-scheme-handler/https" = [ "glide.desktop" ];
  };

  # Select source positions before forcing booleans: unrelated embedded Home
  # assertions evaluate Catppuccin Bottom's IFD source. Standalone HM's public
  # config wrapper still checks all of its assertions and can require theme IFD
  # sources. This is not a full host/Home build. Keep package checks to names;
  # no home.packages or host-architecture builds are requested by this check.
  relevantAssertions =
    config:
    lib.filter (
      entry:
      let
        position = builtins.unsafeGetAttrPos "assertion" entry;
      in
      position != null
      && lib.any (source: lib.hasSuffix source position.file) [
        "/nix/modules/home/features/desktop-integration.nix"
        "/nix/modules/home/features/desktop-integration/browser.nix"
        "/nix/modules/home/features/desktop-integration/portal.nix"
        "/nix/modules/home/features/desktop-integration/termfilechooser.nix"
        "/nix/modules/home/features/desktop-integration/org-protocol.nix"
      ]
    ) config.assertions;
  assertContracts =
    name: config:
    let
      assertions = relevantAssertions config;
    in
    expect "${name}: contract assertion source metadata remains available" (
      !config.dotfiles.features.desktopIntegration.active || assertions != [ ]
    )
    && lib.all (entry: expect "${name}: ${entry.message}" entry.assertion) assertions;
  checkHome =
    name: case: config:
    let
      gui = case.session == "gui";
      files = config.xdg.configFile;
      defaults = config.xdg.mimeApps.defaultApplications;
    in
    expect "${name}: Feature follows GUI policy" (
      config.dotfiles.features.desktopIntegration.active == gui
    )
    # Home leaves the upstream Home Manager portal unused.
    && expect "${name}: upstream Home portal stays off" (
      !config.xdg.portal.enable
      && config.xdg.portal.config == { }
      && config.xdg.portal.extraPortals == [ ]
    )
    && expect "${name}: GUI selects the termfilechooser Portal Provider" (
      config.dotfiles.features.desktopIntegration.portal.selectedProviders
      == (if gui then [ "termfilechooser" ] else [ ])
    )
    && expect "${name}: Provider registration, chooser and selection follow GUI policy" (
      builtins.hasAttr providerPortal config.xdg.dataFile == gui
      && builtins.hasAttr chooserConfig files == gui
      && builtins.hasAttr homePortal files == gui
      && (!gui || files.${homePortal}.text == homeSelection)
      && !(builtins.hasAttr "xdg-desktop-portal/portals.conf" files)
    )
    && assertContracts name config
    && expect "${name}: Org Protocol entry follows Feature distribution" (
      builtins.hasAttr "org-protocol" config.xdg.desktopEntries == gui
      && (
        !gui
        || (
          config.xdg.desktopEntries.org-protocol.mimeType == [ "x-scheme-handler/org-protocol" ]
          && !config.xdg.desktopEntries.org-protocol.terminal
        )
      )
    )
    && expect "${name}: desktop MIME contributions follow GUI policy" (
      lib.all (mime: (defaults.${mime} or [ ]) == (if gui then desktopMime.${mime} else [ ])) (
        builtins.attrNames desktopMime
      )
    )
    && expect "${name}: independent media MIME defaults survive TTY" (
      config.xdg.mimeApps.enable
      && lib.all (mime: defaults.${mime} == [ "mpv.desktop" ]) [
        "audio/*"
        "image/*"
        "video/*"
      ]
    )
    && expect "${name}: Terminal and Keyring ownership remain independent" (
      config.dotfiles.features.terminal.enable
      && config.dotfiles.features.terminal.provider == "kitty"
      && !config.services.gnome-keyring.enable
    );
  checkSystem =
    case:
    let
      name = systemName case;
      config = self.nixosConfigurations.${name}.config;
      home = config.home-manager.users.a;
      gui = case.session == "gui";
      etc = config.environment.etc;
    in
    expect "${name}: Portal gate follows runtime policy" (config.xdg.portal.enable == gui)
    # NixOS no longer provides termfilechooser; the embedded Home registers it.
    && expect "${name}: system Portal keeps the session policy and backends" (
      (config.xdg.portal.config.niri or { }) == (if gui then portalPolicy else { })
      &&
        lib.sort builtins.lessThan (map lib.getName config.xdg.portal.extraPortals)
        == lib.sort builtins.lessThan (if gui then systemPortals else [ ])
    )
    && expect "${name}: Keyring follows the independent Niri session" (
      config.programs.niri.enable == gui && config.services.gnome.gnome-keyring.enable == gui
    )
    && expect "${name}: system Portal file follows GUI policy" (
      builtins.hasAttr systemPortal etc == gui
    )
    && checkHome "${name} embedded Home" case home
    # Both layers write niri-portals.conf; the user file's FileChooser key wins.
    && expect "${name}: Home selection sits beside the system Portal policy" (
      !gui
      || (
        "/etc/${etc.${systemPortal}.target}" == "/etc/xdg/${homePortal}"
        && lib.hasInfix "${chooser}=gtk" etc.${systemPortal}.text
        && home.xdg.configFile.${homePortal}.text == homeSelection
      )
    );

  # provider = null leaves the FileChooser to the system, whose Niri session
  # sets useNautilus = false and therefore selects GTK. The Host selects
  # termfilechooser, so overriding its choice needs mkForce.
  nullProvider =
    (self.nixosConfigurations.x86_64-linux-a--deployment-native--theme-dark--session-gui.extendModules {
      modules = [
        {
          home-manager.users.a.dotfiles.features.desktopIntegration.fileChooser.provider = lib.mkForce null;
        }
      ];
    }).config;
  nullHome = nullProvider.home-manager.users.a;

  # Darwin leaves the FileChooser to the OS and its applications. Until Phase 4
  # selects Glide through browser.provider, the Host requests it directly;
  # Darwin's Krita comes from Homebrew, not from the Krita Program.
  darwinHomes = lib.filter (lib.hasPrefix "aarch64-darwin-") (
    builtins.attrNames self.homeConfigurations
  );
in
assert lib.all (
  case: checkHome (homeName case) case self.homeConfigurations.${homeName case}.config
) homeCases;
assert lib.all checkSystem systemCases;
assert expect "provider null leaves the FileChooser to the system's GTK" (
  !nullProvider.programs.niri.useNautilus
  && nullHome.dotfiles.features.desktopIntegration.portal.selectedProviders == [ ]
  && !(builtins.hasAttr homePortal nullHome.xdg.configFile)
  && !(builtins.hasAttr chooserConfig nullHome.xdg.configFile)
  && lib.hasInfix "${chooser}=gtk" nullProvider.environment.etc.${systemPortal}.text
);
assert lib.all (
  name:
  let
    config = self.homeConfigurations.${name}.config;
  in
  expect "${name}: Darwin keeps the FileChooser provider null" (
    config.dotfiles.features.desktopIntegration.fileChooser.provider == null
  )
  && expect "${name}: Darwin requests Glide directly and leaves Krita to Homebrew" (
    config.dotfiles.programs.glide.enable && !config.dotfiles.programs.krita.enable
  )
) darwinHomes;
pkgs.runCommandLocal "desktop-integration-host-contract-test" { } ''touch "$out"''
