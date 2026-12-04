{
  config,
  lib,
  pkgs,
  ...
}:
let
  gui = config.dotfiles.runtime.session == "gui";
in
{
  boot = {
    kernelPackages = pkgs.linuxPackages_latest.extend (
      _final: prev: {
        v4l2loopback = prev.v4l2loopback.overrideAttrs (old: {
          postInstall = (old.postInstall or "") + ''
            find "$out/lib/modules" \
              -mindepth 2 -maxdepth 2 \
              -type f -name 'modules.*' -delete
          '';
        });
      }
    );
  };
  dotfiles = {
    programs = {
      hazkey = {
        enable = lib.mkDefault gui;
      };
    };
    features = {
      autoRotation = {
        enable = lib.mkDefault gui;
        monitor = "eDP-1";
        pollingSensorName = "accel_3d";
      };
      osk = {
        enable = lib.mkDefault gui;
      };
    };
    nixos = {
      boot = {
        performanceTuning = {
          enable = lib.mkDefault true;
        };
      };
    };
  };
}
