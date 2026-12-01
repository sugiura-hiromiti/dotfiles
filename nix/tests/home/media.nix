{
  lib,
  pkgs,
  home-manager,
  catppuccin,
}:
let
  fixture = import ./desktop-integration-fixture.nix {
    inherit
      lib
      pkgs
      home-manager
      catppuccin
      ;
  };
  # Load the mpv Program and Media on top of the Fixture. Media still requests
  # its media.programs entries, so only their options need to exist here.
  evaluate =
    extra:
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

  failures =
    config: map (entry: entry.message) (lib.filter (entry: !entry.assertion) config.assertions);
  contains = package: packages: lib.elem (toString package) (map toString packages);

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
