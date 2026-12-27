# `nix run .#build-installer` は、NixOS の構成 1 つの ISO を build する。
# 材料は、実行した場所の checkout で version 管理されている file。
{ lib, config }:
{
  layers.tools.installer.apps.build-installer = pkgs: {
    type = "app";
    meta.description = "Build installation media from the current versioned dotfiles";
    program = toString (
      config.layers.tools.installer.values.buildInstaller pkgs {
        # 出力の `installers` にあるもの（`outputs/installers.nix`）。
        installers = lib.mapAttrsToList (name: one: {
          inherit name;
          inherit (one) system default;
          inherit (one.identity) host deployment;
        }) config.configurations.nixos;
      }
    );
  };
}
