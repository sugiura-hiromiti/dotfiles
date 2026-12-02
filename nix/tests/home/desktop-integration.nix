{
  lib,
  pkgs,
  nixpkgs,
  home-manager,
  catppuccin,
  glide,
}:
let
  fixtureArgs = {
    inherit
      lib
      pkgs
      home-manager
      catppuccin
      ;
  };
  # Keep negative cases observable without HM's assertion-throwing wrapper.
  evaluate = import ./desktop-integration-fixture.nix fixtureArgs;
  # A Home embedded in NixOS, which reads the given system configuration.
  integrated =
    osConfig: import ./desktop-integration-fixture.nix (fixtureArgs // { inherit osConfig; });
  darwin = import ./desktop-integration-fixture.nix (
    fixtureArgs // { pkgs = nixpkgs.legacyPackages.aarch64-darwin; }
  );

  chooserConfig = "xdg-desktop-portal-termfilechooser/config";
  selectionKey = "xdg-desktop-portal/niri-portals.conf";
  contains = package: packages: lib.elem (toString package) (map toString packages);
  # The messages of the failed assertions only.
  failures =
    config: map (entry: entry.message) (lib.filter (entry: !entry.assertion) config.assertions);
  valid = config: failures config == [ ];
  failsWith =
    fragment: config:
    # Force every message, including those after the expected failure.
    builtins.deepSeq (failures config) (
      lib.any (
        message:
        lib.hasInfix "dotfiles.features.desktopIntegration" message && lib.hasInfix fragment message
      ) (failures config)
    );
  targets = config: map (file: file.target) (lib.attrValues config.home.file);

  # The managed Niri session, which names the selection key file.
  session = {
    imports = [
      ../../modules/home/base/paths.nix
      ../../modules/home/features/session-gui.nix
      ../../modules/home/programs/niri
    ];
    dotfiles.features.sessionGui.enable = lib.mkDefault true;
  };
  stubProvider = import ./stub-portal-provider.nix { inherit lib pkgs; };
  stubPackage = (stubProvider "valid").package;
  selectingStub = {
    enable = true;
    fileChooser.provider = "stub";
  };
  stubVariant =
    variant:
    evaluate selectingStub {
      imports = [
        session
        (stubProvider variant).module
      ];
    };
  stubWith =
    extra:
    evaluate selectingStub {
      imports = [
        session
        (stubProvider "valid").module
        extra
      ];
    };
  stub = stubVariant "valid";
  # The derivation that checks the registration files before Home links them.
  registration = config: lib.head config.dbus.packages;
  brokenRegistration =
    variant: problem:
    pkgs.testers.testBuildFailure' {
      drv = registration (stubVariant variant);
      expectedBuilderLogEntries = [ "portal provider stub: ${problem}" ];
    };
  registrationFailures = [
    (brokenRegistration "wrong-portal-name" "missing .portal")
    (brokenRegistration "no-dbus" "missing D-Bus service")
    # The D-Bus definition must carry the .portal's DBusName.
    (brokenRegistration "dbus-name-mismatch" "missing D-Bus service")
    (brokenRegistration "no-unit" "missing systemd unit")
  ];
  # A Provider is registered whether or not it is selected.
  chooserNone = evaluate { enable = true; } {
    imports = [
      session
      (stubProvider "valid").module
    ];
  };
  # With desktopIntegration off nothing is selected, whatever provider says.
  stubOff =
    evaluate
      {
        enable = false;
        fileChooser.provider = "stub";
      }
      {
        imports = [
          session
          (stubProvider "valid").module
        ];
      };
  # The upstream Niri portal brings GNOME only; a null provider asks for nothing else.
  noneGnomeOnly = integrated {
    xdg.portal = {
      enable = true;
      extraPortals = [ pkgs.xdg-desktop-portal-gnome ];
    };
  } { enable = true; } { imports = [ session ]; };
  stubNoSession = stubWith { dotfiles.features.sessionGui.enable = false; };
  darwinStub = darwin selectingStub {
    imports = [
      session
      (import ./stub-portal-provider.nix {
        inherit lib;
        pkgs = nixpkgs.legacyPackages.aarch64-darwin;
      } "valid").module
    ];
  };
  stubWithUpstreamPortal = stubWith { xdg.portal.enable = true; };
  stubWithUpstreamPolicy = stubWith { xdg.portal.config.niri.default = "gtk"; };
  stubDoubleProvided =
    integrated
      {
        xdg.portal = {
          enable = true;
          extraPortals = [ stubPackage ];
        };
      }
      selectingStub
      {
        imports = [
          session
          (stubProvider "valid").module
        ];
      };
  customDirs = stubWith {
    xdg = {
      configHome = "/home/desktop-integration-test/.custom-config";
      dataHome = "/home/desktop-integration-test/.custom-data";
    };
  };
  unknownChooser =
    builtins.tryEval
      (evaluate {
        enable = true;
        fileChooser.provider = "unknown";
      } { imports = [ session ]; }).home.activationPackage.drvPath;
  # Removed options are gone, not redirected.
  removed =
    feature: !(builtins.tryEval (evaluate feature { }).home.activationPackage.drvPath).success;

  selectingTermfilechooser = {
    enable = true;
    fileChooser.provider = "termfilechooser";
  };
  termfilechooser =
    extra:
    evaluate selectingTermfilechooser {
      imports = [
        session
        extra
      ];
    };
  integratedTermfilechooser =
    portal: integrated { xdg.portal = portal; } selectingTermfilechooser { imports = [ session ]; };
  tfc = termfilechooser { };
  tfcNoTerminal = termfilechooser { dotfiles.features.terminal.enable = false; };
  tfcNoFileManager = termfilechooser { programs.yazi.package = null; };
  tfcIntegrated = integratedTermfilechooser {
    enable = true;
    extraPortals = [
      pkgs.xdg-desktop-portal-gnome
      pkgs.xdg-desktop-portal-gtk
    ];
  };
  tfcIntegratedPortalOff = integratedTermfilechooser {
    enable = false;
    extraPortals = [ ];
  };
  tfcDoubleProvided = integratedTermfilechooser {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-termfilechooser ];
  };
  customPackage = pkgs.xdg-desktop-portal-termfilechooser.overrideAttrs {
    pname = "desktop-test-termfilechooser";
  };
  tfcCustom = termfilechooser {
    dotfiles.features.desktopIntegration.termfilechooser.package = customPackage;
  };
  # An unselected chooser evaluates none of its dependencies.
  inactiveDependencies = {
    dotfiles.features = {
      terminal.enable = false;
      desktopIntegration.termfilechooser = {
        package = throw "inactive termfilechooser package was evaluated";
        fileManager.package = throw "inactive file manager was evaluated";
      };
    };
  };
  unselected = evaluate { enable = true; } {
    imports = [
      session
      inactiveDependencies
    ];
  };
  otherSelected = stubWith inactiveDependencies;
  disabledWithUnusedDependencies = evaluate { } inactiveDependencies;
  enabled = evaluate { enable = true; } { };
  disabled = evaluate { } { };
  # Without a selection the Feature leaves Home Manager's portal to the Host.
  upstreamPortalWithoutSelection = evaluate { enable = true; } {
    imports = [ session ];
    xdg.portal = {
      enable = true;
      extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
      config.niri.default = "gtk";
    };
  };
  sharedPortal = evaluate { } {
    xdg.portal = {
      enable = true;
      extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
      config.other."org.freedesktop.impl.portal.FileChooser" = "gtk";
    };
  };
  sharedKeyring =
    map
      (
        feature:
        evaluate feature {
          services.gnome-keyring.enable = true;
        }
      )
      [
        { }
        { enable = true; }
      ];

  # Load the real Browser Programs and Niri. The Terminal's startup item is off,
  # so every spawn-at-startup line in these configs comes from the Browser.
  browsing =
    feature: extra:
    evaluate feature {
      imports = [
        glide.homeModules.default
        ../../modules/home/base/paths.nix
        ../../modules/home/programs/firefox
        ../../modules/home/programs/glide
        ../../modules/home/programs/niri
        ../../modules/home/programs/qutebrowser
        extra
      ];
      dotfiles.programs.niri.enable = true;
      dotfiles.session.startup.terminal.enable = false;
    };
  # Each Browser Program registers itself, and selecting it requests the Program.
  selects =
    name:
    let
      config = browsing {
        enable = true;
        browser.provider = name;
      } { };
    in
    config.dotfiles.features.desktopIntegration.browser.selected == name
    && config.dotfiles.programs.${name}.enable
    && config.dotfiles.browserProviders ? ${name};
  fakeQutebrowser = pkgs.writeShellScriptBin "qutebrowser" "exit 0";
  q = browsing {
    enable = true;
    browser.provider = "qutebrowser";
  } { programs.qutebrowser.package = fakeQutebrowser; };
  # The Host keeps the selection and turns off only its autostart.
  noAutostart =
    browsing
      {
        enable = true;
        browser.provider = "qutebrowser";
      }
      {
        programs.qutebrowser.package = fakeQutebrowser;
        dotfiles.session.startup.browser.enable = false;
      };
  # With desktopIntegration off there is no selection, whatever provider says.
  off = browsing {
    enable = false;
    browser.provider = "glide";
  } { };
  none = browsing { enable = true; } { };
  hostFalse = browsing {
    enable = true;
    browser.provider = "qutebrowser";
  } { dotfiles.programs.qutebrowser.enable = false; };
  unknown =
    builtins.tryEval
      (browsing {
        enable = true;
        browser.provider = "unknown";
      } { }).home.activationPackage.drvPath;
  # Any module can register a provider; its command must reach sh -lc as one
  # argument even with spaces, quotes and backslashes.
  quoted =
    browsing
      {
        enable = true;
        browser.provider = "quoted";
      }
      {
        options.dotfiles = {
          features.desktopIntegration.browser.provider = lib.mkOption {
            type = lib.types.nullOr (lib.types.enum [ "quoted" ]);
          };
          programs.quoted.enable = lib.mkEnableOption "test Browser with a quoted command";
        };
        config.dotfiles.browserProviders.quoted.command = "test-browser --title \"a b\" 'c\\d'";
      };
  niriConfig = config: lib.escapeShellArg "${config.xdg.configFile.niri.source}/config.kdl";
  qutebrowserStartup = ''spawn-at-startup "sh" "-lc" "${fakeQutebrowser}/bin/qutebrowser"'';
  quotedStartup = ''spawn-at-startup "sh" "-lc" "test-browser --title \"a b\" 'c\\d'"'';
  stubBus = "org.freedesktop.impl.portal.desktop.stub";
  stubKey = "[preferred]\norg.freedesktop.impl.portal.FileChooser=stub\n";
in
assert lib.all valid [
  chooserNone
  stubOff
  noneGnomeOnly
  stub
  customDirs
  tfc
  tfcIntegrated
  tfcCustom
  unselected
  otherSelected
  disabledWithUnusedDependencies
  enabled
  disabled
  sharedPortal
  upstreamPortalWithoutSelection
  # Without a FileChooser selection a Terminal OFF asks for nothing.
  (evaluate { } { dotfiles.features.terminal.enable = false; })
  (evaluate { enable = true; } {
    imports = [ session ];
    dotfiles.features.terminal.enable = false;
  })
];
assert chooserNone.dotfiles.features.desktopIntegration.portal.selectedProviders == [ ];
assert !(chooserNone.xdg.configFile ? ${selectionKey});
assert chooserNone.dbus.packages == [ ];
assert failures noneGnomeOnly == [ ];
assert stub.dotfiles.features.desktopIntegration.portal.selectedProviders == [ "stub" ];
assert stub.xdg.configFile.${selectionKey}.text == stubKey;
assert !(stub.xdg.configFile ? "xdg-desktop-portal/portals.conf");
assert stub.xdg.dataFile ? "xdg-desktop-portal/portals/stub.portal";
assert lib.length stub.dbus.packages == 1;
assert !(contains stubPackage stub.home.packages);
# Home Manager's own portal module stays off.
assert !stub.xdg.portal.enable;
assert stubOff.dotfiles.features.desktopIntegration.portal.selectedProviders == [ ];
assert !(stubOff.xdg.configFile ? ${selectionKey});
assert stubOff.dbus.packages == [ ];
assert failsWith "sessionGui.enable" stubNoSession;
assert !(stubNoSession.xdg.configFile ? ${selectionKey});
assert failsWith "fileChooser.provider" darwinStub;
assert failsWith "xdg.portal.enable" stubWithUpstreamPortal;
assert failsWith "xdg.portal.config" stubWithUpstreamPolicy;
assert failsWith "extraPortals" stubDoubleProvided;
# Every registration file and the selection key follow the XDG base directories.
assert lib.all (target: lib.elem target (targets customDirs)) [
  ".custom-data/xdg-desktop-portal/portals/stub.portal"
  ".custom-data/dbus-1/services"
  ".custom-config/systemd/user"
  ".custom-config/xdg-desktop-portal/niri-portals.conf"
];
# A registered provider evaluates, so the unknown one fails on its type.
assert (builtins.tryEval stub.home.activationPackage.drvPath).success;
assert !unknownChooser.success;
assert lib.all removed [
  { portal.enable = true; }
  { portal.configName = "niri"; }
  { portal.defaultBackends = [ "gtk" ]; }
  { portal.accessBackend = "gtk"; }
  { portal.notificationBackend = "gtk"; }
  { portal.secretBackend = "gnome-keyring"; }
  { portal.fileChooser.backend = "gtk"; }
  { portal.fileChooserBackend = "gtk"; }
  { termfilechooser.enable = false; }
];
assert tfc.dotfiles.features.desktopIntegration.portal.selectedProviders == [ "termfilechooser" ];
assert tfc.xdg.configFile ? ${chooserConfig};
assert
  tfc.xdg.configFile.${selectionKey}.text
  == "[preferred]\norg.freedesktop.impl.portal.FileChooser=termfilechooser\n";
assert !(contains pkgs.xdg-desktop-portal-termfilechooser tfc.home.packages);
assert !tfc.xdg.portal.enable;
assert lib.assertMsg (failsWith "terminal.enable" tfcNoTerminal)
  "termfilechooser must diagnose a disabled terminal before evaluating terminal.selected";
assert !(tfcNoTerminal.xdg.configFile ? ${chooserConfig});
assert failsWith "fileManager.package" tfcNoFileManager;
assert !(tfcNoFileManager.xdg.configFile ? ${chooserConfig});
assert failsWith "xdg.portal.enable" tfcIntegratedPortalOff;
assert failsWith "extraPortals" tfcDoubleProvided;
assert contains customPackage [ tfcCustom.dotfiles.portalProviders.termfilechooser.package ];
assert tfcCustom.xdg.configFile.${chooserConfig}.text != tfc.xdg.configFile.${chooserConfig}.text;
assert !(unselected.xdg.configFile ? ${chooserConfig});
assert !(otherSelected.xdg.configFile ? ${chooserConfig});
assert !(disabledWithUnusedDependencies.xdg.configFile ? ${chooserConfig});
assert (builtins.tryEval unselected.home.activationPackage.drvPath).success;
assert !disabled.xdg.portal.enable;
assert sharedPortal.xdg.portal.enable;
assert sharedPortal.xdg.portal.extraPortals == [ pkgs.xdg-desktop-portal-gtk ];
assert sharedPortal.xdg.portal.config.other."org.freedesktop.impl.portal.FileChooser" == "gtk";
assert !enabled.services.gnome-keyring.enable;
assert lib.all (config: config.services.gnome-keyring.enable && valid config) sharedKeyring;
assert enabled.dotfiles.features.desktopIntegration.browser.selected == null;
assert lib.all valid [
  q
  off
  none
  quoted
];
assert lib.all selects [
  "firefox"
  "glide"
  "qutebrowser"
];
assert q.dotfiles.features.desktopIntegration.browser.selected == "qutebrowser";
assert q.programs.qutebrowser.enable;
assert noAutostart.dotfiles.features.desktopIntegration.browser.selected == "qutebrowser";
assert noAutostart.dotfiles.programs.qutebrowser.enable;
assert off.dotfiles.features.desktopIntegration.browser.selected == null;
assert !off.dotfiles.programs.glide.enable;
assert none.dotfiles.features.desktopIntegration.browser.selected == null;
# The Host's false wins over the selection's request and is reported.
assert failsWith "dotfiles.programs.qutebrowser.enable" hostFalse;
assert !hostFalse.programs.qutebrowser.enable;
# A registered provider evaluates, so the unknown one fails on its type.
assert (builtins.tryEval q.home.activationPackage.drvPath).success;
assert !unknown.success;
pkgs.runCommandLocal "desktop-integration-home-eval-test" { nativeBuildInputs = [ pkgs.niri ]; } ''
  lines() { grep -Fxc -- "$1" "$2" || true; }
  startups() { grep -c '^spawn-at-startup' "$1" || true; }
  mentions() { grep -Fc -- "$1" "$2" || true; }
  expect() {
    if [ "$2" != "$3" ]; then
      echo "$1: expected $3, found $2" >&2
      exit 1
    fi
  }

  expect "Qutebrowser startup line" "$(lines ${lib.escapeShellArg qutebrowserStartup} ${niriConfig q})" 1
  expect "startup lines with Qutebrowser" "$(startups ${niriConfig q})" 1
  expect "Glide mentions with Qutebrowser" "$(mentions glide ${niriConfig q})" 0
  expect "startup lines with the autostart off" "$(startups ${niriConfig noAutostart})" 0
  expect "startup lines with desktopIntegration off" "$(startups ${niriConfig off})" 0
  expect "Glide mentions with desktopIntegration off" "$(mentions glide ${niriConfig off})" 0
  expect "startup lines without a provider" "$(startups ${niriConfig none})" 0
  expect "quoted startup line" "$(lines ${lib.escapeShellArg quotedStartup} ${niriConfig quoted})" 1
  expect "startup lines with the quoted provider" "$(startups ${niriConfig quoted})" 1

  # Niri itself parses the generated lines, so the quoting is valid KDL.
  export HOME="$TMPDIR"
  for config in ${niriConfig q} ${niriConfig quoted}; do
    niri validate -c "$config"
  done

  # Home links each registration file through the checked derivation to the
  # Provider package, and writes the selection key without portals.conf.
  home=${stub.home-files}
  data="$home/.local/share"
  expect "stub .portal link" "$(readlink "$data/xdg-desktop-portal/portals/stub.portal")" \
    ${registration stub}/share/xdg-desktop-portal/portals/stub.portal
  expect "stub .portal" "$(readlink -f "$data/xdg-desktop-portal/portals/stub.portal")" \
    ${stubPackage}/share/xdg-desktop-portal/portals/stub.portal
  expect "stub D-Bus service" "$(readlink -f "$data/dbus-1/services/${stubBus}.service")" \
    ${stubPackage}/share/dbus-1/services/${stubBus}.service
  expect "stub systemd unit" "$(readlink -f "$home/.config/systemd/user/stub-portal.service")" \
    ${stubPackage}/share/systemd/user/stub-portal.service
  if [ -e "$home/.config/xdg-desktop-portal/portals.conf" ]; then
    echo "Home writes portals.conf" >&2
    exit 1
  fi
  printf '%s' ${lib.escapeShellArg stubKey} > expected-selection
  cmp expected-selection "$home/.config/xdg-desktop-portal/niri-portals.conf"

  # The real termfilechooser package passes the registration check.
  for file in xdg-desktop-portal/portals/termfilechooser.portal \
    dbus-1/services/org.freedesktop.impl.portal.desktop.termfilechooser.service \
    systemd/user/xdg-desktop-portal-termfilechooser.service; do
    test -e ${registration tfc}/share/"$file"
  done

  # Each broken registration fails the build with the problem it names.
  for check in ${lib.escapeShellArgs registrationFailures}; do
    test -e "$check"
  done
  touch "$out"
''
