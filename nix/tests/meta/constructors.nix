# The constructors of Features (`nix/lib/constructors.nix`). Fake Features are
# built with them, and each case evaluates all of them with a Host's
# selection.
{ lib, pkgs }:
let
  inherit (import ../../lib/constructors.nix { inherit lib; })
    implementFeature
    mkFeature
    ;

  media = {
    imports = [
      (mkFeature {
        name = "media";
        description = "a fake Feature";
      })
      (
        { config, ... }:
        implementFeature {
          inherit config;
          name = "media";
          always.effects.mediaAlways = true;
          implementation.effects.media = true;
        }
      )
    ];
  };

  # Requests the Feature `shell` from its interface.
  desktop = {
    imports = [
      (mkFeature {
        name = "desktop";
        description = "a fake graphical Feature";
        gui = true;
        options.withShell = lib.mkEnableOption "the request for the fake shell";
        requests = cfg: {
          shell = lib.mkIf cfg.withShell "opens windows";
        };
      })
      (
        { config, ... }:
        implementFeature {
          inherit config;
          name = "desktop";
          implementation.effects.desktop = true;
        }
      )
    ];
  };

  shell = mkFeature {
    name = "shell";
    description = "a fake Feature that another Feature requests";
  };

  dock = mkFeature {
    name = "dock";
    description = "a fake Feature for Darwin";
    platforms = [ "darwin" ];
  };

  declarations.options = {
    assertions = lib.mkOption { type = lib.types.listOf lib.types.raw; };
    # Which definitions of the fakes take effect.
    effects = lib.mkOption { type = lib.types.attrsOf lib.types.bool; };
    # The session, which the assembly writes in the entry of the base unit
    # `identity` (`nix/layers/base/identity/`).
    dotfiles.base.identity.runtime.session = lib.mkOption { type = lib.types.str; };
  };
  evaluate =
    {
      system ? "x86_64-linux",
      session ? "gui",
    }:
    selection:
    (lib.evalModules {
      modules = [
        declarations
        {
          _module.args.pkgs.stdenv.hostPlatform = lib.systems.elaborate system;
          dotfiles.base.identity.runtime = {
            inherit session;
          };
        }
        media
        desktop
        shell
        dock
        { dotfiles = selection; }
      ];
    }).config;

  always = {
    mediaAlways = true;
  };
  on = {
    enable = true;
    active = true;
  };
  off = {
    enable = false;
    active = false;
  };
  # Selected, but without effect.
  waiting = {
    enable = true;
    active = false;
  };

  switches = entry: { inherit (entry) enable active; };
  reports =
    config: map (entry: entry.message) (lib.filter (entry: !entry.assertion) config.assertions);
  expect =
    name: actual: expected:
    lib.assertMsg (
      actual == expected
    ) "meta-constructors: ${name}: got ${builtins.toJSON actual}, not ${builtins.toJSON expected}";

  none = evaluate { } { };
  selected = evaluate { } { features.media.enable = true; };
  desktopWithShell = withShell: {
    features.desktop = {
      enable = true;
      inherit withShell;
    };
  };
  withShell = evaluate { } (desktopWithShell true);
  withoutShell = evaluate { } (desktopWithShell false);
  tty = evaluate { session = "tty"; } (desktopWithShell true);
  shellOff = evaluate { } (
    lib.recursiveUpdate (desktopWithShell true) { features.shell.enable = false; }
  );
  darwin = evaluate { system = "aarch64-darwin"; };
in
# The selection.
assert expect "nothing is enabled without a request" none.effects always;
assert expect "a selected Feature takes effect" selected.effects (always // { media = true; });

# Requests between Features.
assert expect "a Feature enables the Feature that it requests"
  (switches withShell.dotfiles.features.shell)
  on;
assert expect "a request under a false condition is absent"
  (switches withoutShell.dotfiles.features.shell)
  off;

# A text console keeps the selection, and nothing else.
assert expect "a graphical Feature waits in a text console" (switches tty.dotfiles.features.desktop)
  waiting;
assert expect "a waiting Feature requests no Feature" (switches tty.dotfiles.features.shell) off;
assert expect "a text console gets no graphical implementation" tty.effects always;

# Reports.
assert expect "a Host turns off a requested Feature" (reports shellOff) [
  "dotfiles.features.shell.enable is false, but requested by: desktop (opens windows)"
];
assert expect "a Darwin Feature is enabled on Linux" (reports (
  evaluate { } { features.dock.enable = true; }
)) [ "dotfiles.features.dock is Darwin-only, but it is enabled on x86_64-linux." ];
assert lib.all (config: expect "a consistent selection has no report" (reports config) [ ]) [
  none
  selected
  withShell
  withoutShell
  tty
  (darwin { })
  (darwin { features.dock.enable = true; })
];

# The value that the constructor sets, so that only `readOnly` stops it.
assert expect "a definition of active stops the evaluation"
  (builtins.tryEval (evaluate { } { features.media.active = false; }).dotfiles.features.media.active)
  .success
  false;
pkgs.runCommandLocal "meta-constructors" { } ''touch "$out"''
