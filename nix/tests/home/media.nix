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
  # Load the mpv Program and Media on top of a Fixture. Media requests Krita,
  # and Darwin Media still requests its media.programs entries, so only the
  # options of those Programs need to exist here.
  withMedia =
    fixture: extra:
    fixture { } {
      imports = [
        ../../modules/home/programs/mpv
        ../../modules/home/features/media.nix
        extra
      ];
      options.dotfiles.programs = {
        glide.enable = lib.mkEnableOption "test Glide request";
        krita.enable = lib.mkEnableOption "test Krita request";
      };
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
  # The GUI Programs that media.programs requests by default.
  requests = config: {
    glide = config.dotfiles.programs.glide.enable;
    krita = config.dotfiles.programs.krita.enable;
  };

  on = evaluate { dotfiles.programs.mpv.enable = true; };
  hostOverride = evaluate {
    dotfiles.programs.mpv.enable = true;
    programs.mpv.config.ytdl-format = "best";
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

  # Linux no longer reads media.programs. Any definition of it, even one equal
  # to the default, stops the evaluation whether or not Media is enabled.
  definePrograms =
    media: programs:
    evaluate {
      _file = "host-media-programs.nix";
      dotfiles.features.media = {
        enable = media;
        inherit programs;
      };
    };
  linuxExplicit = [
    (definePrograms true [ "glide" ])
    (definePrograms true (lib.mkDefault [ "krita" ]))
    (definePrograms true [
      "glide"
      "krita"
    ])
    (definePrograms false [ "glide" ])
  ];
  # The report names the option, where it is defined and what replaces it.
  reportsPrograms =
    config:
    lib.any (
      message:
      lib.all (fragment: lib.hasInfix fragment message) [
        "dotfiles.features.media.programs"
        "host-media-programs.nix"
        "dotfiles.features.desktopIntegration.browser.provider"
        "dotfiles.programs.glide.enable"
        "dotfiles.features.media.graphics.krita.enable"
      ]
    ) (failures config);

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

  # Darwin keeps reading media.programs until Phase 4.
  darwinDefault = darwin { dotfiles.features.media.enable = true; };
  darwinExplicit = darwin {
    dotfiles.features.media = {
      enable = true;
      programs = [ "krita" ];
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
assert on.programs.mpv.config.autofit-larger == "80%x80%";
assert on.programs.mpv.scripts == [ ];
# A Host's normal-priority key wins without discarding the other defaults.
assert hostOverride.programs.mpv.config.ytdl-format == "best";
assert hostOverride.programs.mpv.config.autofit-larger == "80%x80%";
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
assert lib.assertMsg (lib.all reportsPrograms linuxExplicit)
  "every Linux definition of media.programs must be reported with its location and replacements";
assert lib.assertMsg (
  requests viaMedia == {
    glide = false;
    krita = false;
  }
) "Linux Media must request neither Glide nor Krita by default";
assert lib.assertMsg (
  failures krita == [ ]
  &&
    requests krita == {
      glide = false;
      krita = true;
    }
) "media.graphics.krita.enable must request Krita";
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
  lib.all (config: failures config == [ ]) [
    darwinDefault
    darwinExplicit
  ]
  &&
    requests darwinDefault == {
      glide = true;
      krita = true;
    }
  &&
    requests darwinExplicit == {
      glide = false;
      krita = true;
    }
) "Darwin Media must keep requesting its media.programs entries";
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
