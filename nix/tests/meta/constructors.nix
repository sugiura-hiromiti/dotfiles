# The constructors of Features and Programs (`nix/lib/constructors.nix`). Fake
# Features and Programs are built with them, and each case evaluates all of
# them with a Host's selection.
{ lib, pkgs }:
let
  inherit (import ../../lib/constructors.nix { inherit lib; })
    implementFeature
    implementProgram
    mkFeature
    mkProgram
    ;

  # A Program in two files. Both Features below request it.
  player =
    { config, ... }:
    mkProgram {
      inherit config;
      name = "player";
      description = "a fake Program";
      options.volume = lib.mkOption {
        type = lib.types.int;
        default = 1;
      };
      imports = [
        (
          { config, ... }:
          implementProgram {
            inherit config;
            name = "player";
            implementation.effects.playerPart = true;
          }
        )
      ];
      always.effects.playerAlways = true;
      implementation.effects.player = true;
    };

  viewer =
    { config, ... }:
    mkProgram {
      inherit config;
      name = "viewer";
      description = "a fake graphical Program for Linux";
      gui = true;
      platforms = [ "linux" ];
      implementation.effects.viewer = true;
    };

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
          implementation = {
            effects.media = true;
            dotfiles.programs.player.requestedBy.media = "plays films";
          };
        }
      )
    ];
  };

  # Requests the Program from its implementation, and the Feature `shell` from
  # its interface.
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
          implementation = {
            effects.desktop = true;
            dotfiles.programs.player.requestedBy.desktop = "plays alerts";
          };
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
        player
        viewer
        media
        desktop
        shell
        dock
        { dotfiles = selection; }
      ];
    }).config;

  always = {
    mediaAlways = true;
    playerAlways = true;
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

  # Only the Program: no Feature, no runtime context, and no `pkgs`.
  alone =
    (lib.evalModules {
      modules = [
        declarations
        player
        { dotfiles.programs.player.enable = true; }
      ];
    }).config;
  none = evaluate { } { };
  requested = evaluate { } { features.media.enable = true; };
  selected = evaluate { } {
    programs = {
      player.enable = true;
      viewer.enable = true;
    };
  };
  desktopWithShell = withShell: {
    features.desktop = {
      enable = true;
      inherit withShell;
    };
  };
  withShell = evaluate { } (desktopWithShell true);
  withoutShell = evaluate { } (desktopWithShell false);
  tty = evaluate { session = "tty"; } (
    lib.recursiveUpdate (desktopWithShell true) { programs.viewer.enable = true; }
  );
  playerOff =
    enable:
    evaluate { } {
      features = {
        desktop.enable = true;
        media.enable = true;
      };
      programs.player = { inherit enable; };
    };
  shellOff = evaluate { } (
    lib.recursiveUpdate (desktopWithShell true) { features.shell.enable = false; }
  );
  darwin = evaluate { system = "aarch64-darwin"; };
in
# The selection.
assert expect "nothing is enabled without a request" none.effects always;
assert expect "a request enables the Program" (switches requested.dotfiles.programs.player) on;
assert expect "a requested Program takes effect" requested.effects (
  always
  // {
    media = true;
    player = true;
    playerPart = true;
  }
);
assert expect "a Host enables a Program without a request" selected.effects (
  always
  // {
    player = true;
    playerPart = true;
    viewer = true;
  }
);
assert expect "a Program declares its own options" none.dotfiles.programs.player.volume 1;
assert expect "a Program needs no Feature" (reports alone) [ ];
assert expect "a Program takes effect without a Feature" alone.effects {
  player = true;
  playerAlways = true;
  playerPart = true;
};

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
assert expect "a graphical Program waits in a text console" (switches tty.dotfiles.programs.viewer)
  waiting;
assert expect "a waiting Feature requests no Program" (switches tty.dotfiles.programs.player) off;
assert expect "a waiting Feature requests no Feature" (switches tty.dotfiles.features.shell) off;
assert expect "a text console gets no graphical implementation" tty.effects always;

# Reports.
assert lib.all
  (
    enable:
    expect "a Host turns off a requested Program" (reports (playerOff enable)) [
      "dotfiles.programs.player.enable is false, but requested by: desktop (plays alerts), media (plays films)"
    ]
  )
  [
    false
    (lib.mkForce false)
  ];
assert expect "a Host turns off a requested Feature" (reports shellOff) [
  "dotfiles.features.shell.enable is false, but requested by: desktop (opens windows)"
];
assert expect "a Linux Program is enabled on Darwin" (reports (darwin {
  programs.viewer.enable = true;
})) [ "dotfiles.programs.viewer is Linux-only, but it is enabled on aarch64-darwin." ];
assert expect "a Darwin Feature is enabled on Linux" (reports (
  evaluate { } { features.dock.enable = true; }
)) [ "dotfiles.features.dock is Darwin-only, but it is enabled on x86_64-linux." ];
assert lib.all (config: expect "a consistent selection has no report" (reports config) [ ]) [
  none
  requested
  selected
  withShell
  withoutShell
  tty
  (darwin { })
  (darwin { features.dock.enable = true; })
];

# The value that the constructor sets, so that only `readOnly` stops it.
assert expect "a definition of active stops the evaluation"
  (builtins.tryEval
    (evaluate { } { programs.player.active = false; }).dotfiles.programs.player.active
  ).success
  false;
pkgs.runCommandLocal "meta-constructors" { } ''touch "$out"''
