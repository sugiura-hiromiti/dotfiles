# `nix run .#build-installer` builds the ISO of one NixOS configuration, from
# the files that the checkout it runs in has under version control.
{ lib, config }:
{
  layers.tools.installer.apps.build-installer = pkgs: {
    type = "app";
    meta.description = "Build installation media from the current versioned dotfiles";
    program = toString (
      config.layers.tools.installer.values.buildInstaller pkgs {
        # Those of the output `installers` (`outputs/installers.nix`).
        installers = lib.mapAttrsToList (name: one: {
          inherit name;
          inherit (one) system default;
          inherit (one.identity) host deployment;
        }) config.configurations.nixos;
      }
    );
  };
}
