{
  lib,
  pkgs,
  nixpkgs,
  home-manager,
  catppuccin,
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
  # Load the mpv and Krita Programs and Media on top of a Fixture. The real
  # Krita Program shows whether Krita is actually provided. Media no longer
  # refers to Glide, so no Glide option exists here and a request would stop
  # the evaluation.
  withMedia =
    fixture: extra:
    fixture { } {
      imports = [
        ../../modules/home/programs/mpv
        ../../modules/home/programs/krita
        (import ./stand-in-program.nix { inherit lib; } "firefox")
        ../../modules/home/features/media.nix
        extra
      ];
    };
  evaluate = withMedia (import ./desktop-integration-fixture.nix fixtureArgs);
  darwin = withMedia (
    import ./desktop-integration-fixture.nix (
      fixtureArgs // { pkgs = nixpkgs.legacyPackages.aarch64-darwin; }
    )
  );

  failures =
    config: map (entry: entry.message) (lib.filter (entry: !entry.assertion) config.assertions);
  contains = package: packages: lib.elem (toString package) (map toString packages);

  on = evaluate { dotfiles.programs.mpv.enable = true; };
  hostOverride = evaluate {
    dotfiles.programs.mpv.enable = true;
    programs.mpv.config.ytdl-format = "host-format";
  };
  viaMedia = evaluate { dotfiles.features.media.enable = true; };
  mediaWithoutMpv = evaluate {
    dotfiles.features.media = {
      enable = true;
      mpv.enable = false;
    };
  };
  hostDisabled = evaluate {
    dotfiles.features.media.enable = true;
    dotfiles.programs.mpv.enable = false;
  };
  fakeMpv = pkgs.writeShellScriptBin "mpv" "exit 0";
  custom = evaluate {
    dotfiles.programs.mpv.enable = true;
    programs.mpv.package = fakeMpv;
  };
  nullPackage = evaluate {
    dotfiles.programs.mpv.enable = true;
    programs.mpv.package = null;
  };
  withScripts = evaluate {
    dotfiles.programs.mpv.enable = true;
    programs.mpv.scripts = [ pkgs.mpvScripts.mpris ];
  };

  # media.programs is gone on both platforms: a definition stops the
  # evaluation like any undeclared option.
  definesPrograms =
    platform:
    (builtins.tryEval
      (platform {
        dotfiles.features.media = {
          enable = true;
          programs = [ "glide" ];
        };
      }).dotfiles.features.media.enable
    ).success;

  krita = evaluate {
    dotfiles.features.media = {
      enable = true;
      graphics.krita.enable = true;
    };
  };
  kritaHostDisabled = evaluate {
    dotfiles.features.media = {
      enable = true;
      graphics.krita.enable = true;
    };
    dotfiles.programs.krita.enable = false;
  };
  kritaWithoutMedia = evaluate { dotfiles.features.media.graphics.krita.enable = true; };

  # Darwin Media requests no GUI Program. Darwin installs Krita through
  # Homebrew, so a Krita request is reported instead of providing nothing.
  darwinDefault = darwin { dotfiles.features.media.enable = true; };
  darwinKrita = darwin {
    dotfiles.features.media = {
      enable = true;
      graphics.krita.enable = true;
    };
  };

  mpvConf = pkgs.writeText "mpv.conf" on.xdg.configFile."mpv/mpv.conf".text;
in
assert lib.all (config: failures config == [ ]) [
  on
  hostOverride
  viaMedia
  mediaWithoutMpv
  custom
  nullPackage
  withScripts
];
assert on.programs.mpv.enable;
assert on.programs.mpv.scripts == [ ];
# A Host's normal-priority key wins without discarding the other defaults,
# whatever they are.
assert
  hostOverride.programs.mpv.config == on.programs.mpv.config // { ytdl-format = "host-format"; };
assert viaMedia.dotfiles.programs.mpv.enable;
assert viaMedia.programs.mpv.enable;
assert !mediaWithoutMpv.dotfiles.programs.mpv.enable;
assert !mediaWithoutMpv.programs.mpv.enable;
# The Host's false wins over Media's request and is reported, not a conflict.
assert !hostDisabled.programs.mpv.enable;
assert lib.any (lib.hasInfix "dotfiles.programs.mpv.enable") (failures hostDisabled);
assert custom.programs.mpv.finalPackage == fakeMpv;
# pkgs.mpv is named mpv-with-scripts, so compare packages instead of names.
assert contains on.programs.mpv.finalPackage on.home.packages;
assert nullPackage.programs.mpv.finalPackage == null;
assert !(contains on.programs.mpv.finalPackage nullPackage.home.packages);
assert nullPackage.xdg.configFile ? "mpv/mpv.conf";
assert
  !(builtins.tryEval
    (evaluate { dotfiles.features.media.mpv.settings = { }; }).home.activationPackage.drvPath
  ).success;
assert lib.assertMsg (
  !(viaMedia.dotfiles.features.media ? programs)
  && !(darwinDefault.dotfiles.features.media ? programs)
  && !(definesPrograms evaluate)
  && !(definesPrograms darwin)
) "media.programs must not exist on Linux or Darwin";
assert lib.assertMsg (
  !viaMedia.dotfiles.programs.krita.enable
) "Linux Media must not request Krita by default";
assert lib.assertMsg (
  failures krita == [ ]
  && krita.dotfiles.programs.krita.enable
  && contains pkgs.krita krita.home.packages
) "media.graphics.krita.enable must provide Krita";
# The Host's false wins over the Krita request and is reported, as for mpv.
assert lib.assertMsg (
  !kritaHostDisabled.dotfiles.programs.krita.enable
  && lib.any (
    message:
    lib.hasInfix "dotfiles.features.media.graphics.krita.enable" message
    && lib.hasInfix "dotfiles.programs.krita.enable" message
  ) (failures kritaHostDisabled)
) "the Host's false must win over the Krita request and be reported";
assert lib.assertMsg (
  failures kritaWithoutMedia == [ ] && !kritaWithoutMedia.dotfiles.programs.krita.enable
) "disabled Media must not request Krita";
assert lib.assertMsg (
  failures darwinDefault == [ ] && !darwinDefault.dotfiles.programs.krita.enable
) "Darwin Media must request no GUI Program";
assert lib.assertMsg (lib.any (
  message: lib.hasInfix "dotfiles.programs.krita" message && lib.hasInfix "Linux-only" message
) (failures darwinKrita)) "a Krita request on Darwin must be reported instead of providing nothing";
pkgs.runCommandLocal "media-home-test" { } ''
  # Scripts still reach the wrapper that HM builds from the default package.
  grep -qF ${pkgs.mpvScripts.mpris} ${withScripts.programs.mpv.finalPackage}/bin/mpv

  # The generated mpv.conf alone must be accepted by the default package.
  mkdir config
  cp ${mpvConf} config/mpv.conf
  export HOME="$TMPDIR"
  if ! ${on.programs.mpv.finalPackage}/bin/mpv --config-dir="$PWD/config" \
    --idle=no --vo=null --ao=null --frames=1 av://lavfi:testsrc > mpv.log 2>&1; then
    cat mpv.log
    exit 1
  fi
  if grep -q 'Error parsing option' mpv.log; then
    cat mpv.log
    exit 1
  fi
  touch "$out"
''
