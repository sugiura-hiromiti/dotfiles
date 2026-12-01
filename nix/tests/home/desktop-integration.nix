{
  lib,
  pkgs,
  home-manager,
  catppuccin,
  glide,
}:
let
  # Keep negative cases observable without HM's assertion-throwing wrapper.
  evaluate = import ./desktop-integration-fixture.nix {
    inherit
      lib
      pkgs
      home-manager
      catppuccin
      ;
  };

  chooser = "org.freedesktop.impl.portal.FileChooser";
  chooserConfig = "xdg-desktop-portal-termfilechooser/config";
  contains = package: packages: lib.elem (toString package) (map toString packages);
  failures = config: map (entry: if entry.assertion then null else entry.message) config.assertions;
  valid =
    config: builtins.deepSeq (failures config) (lib.all (message: message == null) (failures config));
  failsWith =
    fragment: config:
    builtins.deepSeq (failures config) (
      lib.any (
        message:
        message != null
        && lib.hasInfix "dotfiles.features.desktopIntegration" message
        && lib.hasInfix fragment message
      ) (failures config)
    );

  # Disabling the portal used to leave a terminal chooser wrapper deployed.
  portalOff = evaluate {
    enable = true;
    portal.enable = false;
  } { };
  enabled = evaluate { enable = true; } { };
  disabled = evaluate { } { };
  inactiveDependencies = {
    dotfiles.features = {
      terminal.enable = false;
      desktopIntegration.termfilechooser = {
        package = throw "inactive termfilechooser package was evaluated";
        fileManager.package = throw "inactive file manager was evaluated";
      };
    };
  };
  gtk = evaluate {
    enable = true;
    portal.fileChooser.backend = "gtk";
  } inactiveDependencies;
  unmanaged =
    evaluate
      {
        enable = true;
        portal.fileChooser.backend = null;
      }
      {
        imports = [ inactiveDependencies ];
        # null leaves backend provision to the session/other consumers.
        xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-gnome ];
        xdg.portal.config.niri.${chooser} = "external";
      };
  inactive = evaluate {
    enable = true;
    portal.enable = false;
  } inactiveDependencies;
  disabledWithUnusedDependencies = evaluate { } inactiveDependencies;
  sharedPortal = evaluate { } {
    xdg.portal = {
      enable = true;
      extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
      config.other.${chooser} = "gtk";
    };
  };
  customPackage = pkgs.xdg-desktop-portal-termfilechooser.overrideAttrs {
    pname = "desktop-test-termfilechooser";
  };
  customized = evaluate {
    enable = true;
    portal.configName = "other";
    termfilechooser.package = customPackage;
  } { };
  blockedEngine = evaluate { enable = true; } { xdg.portal.enable = false; };
  missingTerminal = evaluate { enable = true; } { dotfiles.features.terminal.enable = false; };
  missingBackend = evaluate { enable = true; } { xdg.portal.extraPortals = lib.mkForce [ ]; };
  wrongBackend = evaluate { enable = true; } {
    xdg.portal.config.niri.${chooser} = lib.mkForce "gtk";
  };
  unsupportedBackend =
    builtins.tryEval
      (evaluate {
        enable = true;
        portal.fileChooser.backend = "unknown";
      } { }).dotfiles.features.desktopIntegration.portal.fileChooser.backend;
  removedBackend = evaluate {
    portal.fileChooserBackend = "gtk";
  } { };
  removedToggle = evaluate {
    termfilechooser.enable = false;
  } { };
  customPolicy = evaluate {
    enable = true;
    portal = {
      configName = "common";
      fileChooser.backend = null;
      defaultBackends = [
        "external"
        "gtk"
      ];
      accessBackend = "external-access";
      notificationBackend = "external-notification";
      secretBackend = "external-secret";
    };
  } { xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-gtk ]; };
  contradictoryPolicies =
    map
      (
        key:
        evaluate {
          enable = true;
        } { xdg.portal.config.niri.${key} = lib.mkForce "wrong"; }
      )
      [
        "default"
        "org.freedesktop.impl.portal.Access"
        "org.freedesktop.impl.portal.Notification"
        "org.freedesktop.impl.portal.Secret"
      ];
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
        {
          enable = true;
          portal.enable = false;
        }
      ];

  # Load the real Browser Programs and Niri. Niri's Terminal integration is off,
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
      dotfiles.programs.niri = {
        enable = true;
        terminal.enable = false;
      };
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
in
assert lib.assertMsg (
  !(portalOff.xdg.configFile ? ${chooserConfig})
) "portal.enable=false still deploys the termfilechooser wrapper";
assert lib.all valid [
  enabled
  disabled
  portalOff
  gtk
  unmanaged
  inactive
  disabledWithUnusedDependencies
  sharedPortal
  customized
  customPolicy
];
assert enabled.xdg.portal.enable;
assert enabled.xdg.portal.config.niri.${chooser} == "termfilechooser";
assert enabled.xdg.portal.extraPortals == [ pkgs.xdg-desktop-portal-termfilechooser ];
assert contains pkgs.xdg-desktop-portal-termfilechooser enabled.home.packages;
assert enabled.xdg.configFile ? ${chooserConfig};
assert !disabled.xdg.portal.enable;
assert disabled.xdg.portal.extraPortals == [ ];
assert disabled.xdg.portal.config == { };
assert !(disabled.xdg.configFile ? ${chooserConfig});
assert !portalOff.xdg.portal.enable;
assert portalOff.xdg.portal.extraPortals == [ ];
assert portalOff.xdg.portal.config == { };
assert gtk.xdg.portal.config.niri.${chooser} == "gtk";
assert gtk.xdg.portal.extraPortals == [ pkgs.xdg-desktop-portal-gtk ];
assert contains pkgs.xdg-desktop-portal-gtk gtk.home.packages;
assert !(contains pkgs.xdg-desktop-portal-termfilechooser gtk.home.packages);
assert !(gtk.xdg.configFile ? ${chooserConfig});
assert unmanaged.xdg.portal.extraPortals == [ pkgs.xdg-desktop-portal-gnome ];
assert unmanaged.xdg.portal.config.niri.${chooser} == "external";
assert !(unmanaged.xdg.configFile ? ${chooserConfig});
assert !(inactive.xdg.configFile ? ${chooserConfig});
assert !(disabledWithUnusedDependencies.xdg.configFile ? ${chooserConfig});
assert sharedPortal.xdg.portal.enable;
assert sharedPortal.xdg.portal.extraPortals == [ pkgs.xdg-desktop-portal-gtk ];
assert sharedPortal.xdg.portal.config.other.${chooser} == "gtk";
assert customized.xdg.portal.config.other.${chooser} == "termfilechooser";
assert !(customized.xdg.portal.config ? niri);
assert customized.xdg.portal.extraPortals == [ customPackage ];
assert
  customized.xdg.configFile.${chooserConfig}.text != enabled.xdg.configFile.${chooserConfig}.text;
assert failsWith "xdg.portal.enable" blockedEngine;
assert lib.assertMsg (failsWith "terminal.enable" missingTerminal)
  "termfilechooser must diagnose a disabled terminal before evaluating terminal.selected";
assert !(missingTerminal.xdg.configFile ? ${chooserConfig});
assert failsWith "xdg.portal.extraPortals" missingBackend;
assert failsWith "portal.fileChooser.backend" wrongBackend;
assert !unsupportedBackend.success;
assert failsWith "portal.fileChooserBackend" removedBackend;
assert failsWith "termfilechooser.enable" removedToggle;
assert !enabled.services.gnome-keyring.enable;
assert lib.all (config: config.services.gnome-keyring.enable && valid config) sharedKeyring;
assert customPolicy.xdg.portal.config.common.default == "external;gtk";
assert lib.hasInfix "org.freedesktop.impl.portal.Secret=external-secret"
  customPolicy.xdg.configFile."xdg-desktop-portal/portals.conf".text;
assert lib.all (failsWith "portal.") contradictoryPolicies;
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
  touch "$out"
''
