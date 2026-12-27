# 構成の組み立て（`default.nix` の 3）。Host が宣言する構成
# （`hosts.nix`）のすべてを、単位が渡す module（`modules.nix`）から、
# class の input（Home Manager・nixpkgs・nix-darwin）で作る。構成を見分ける
# 値は、base の単位 `identity` の entry に書く。NixOS の system には、
# その account の Home を埋め込む。中身は、単独の構成になる Home と同じ。
# Darwin では、Home は単独の構成だけ。
#
# `configurations.<class>.<名前>` は、道具のために、構成を次の形で持つ。
#
# - `identity`：構成を見分ける値。構成の `dotfiles.base.identity` と同じ形。
# - `default`：そのうちのどれが、Host の既定の値か（`hosts.nix`）。
# - `system`：構成の platform。
# - `ready`：評価できるかどうか。NixOS の system には、`report` が要る。
#   deployment の機器について nixos-facter が作る報告で、installer が、
#   リポジトリのこの path に書く。報告を system に渡すのは Host。
# - `configuration`：input が module から作ったもの。
# - `attrPath`：構成を build する derivation が、flake のどこにあるか。
# - `check`：構成を build する check の名前。
#
# flake の出力（`outputs.nix`）には、評価できるものだけを入れる。
# `homeConfigurations`・`nixosConfigurations`・`darwinConfigurations` と、
# それぞれの platform の check。
#
# `reports` は、今ある報告の path。
{ lib }:
{ inputs, reports }:
{ config, ... }:
let
  inherit (config) layers;
  inherit (import ./hosts.nix { inherit lib; }) declared;
  modulesOf = import ./modules.nix { inherit lib; } layers;

  # `identity` が見分ける、`class` の構成の module。
  modules =
    class: identity:
    [
      {
        _file = "the identity of `${identity.name}`, which the mechanism writes (nix/loader/assembly.nix)";
        dotfiles.base.identity = identity;
      }
    ]
    ++ modulesOf {
      inherit class;
      inherit (identity) host;
    };

  # 構成の class ごとの、構成を入れる flake の出力（`output`）と、
  # 構成を build する derivation が構成のどこにあるか（`derivation`）と、
  # platform と `declared` の項目から構成を作る関数（`make`）。
  classes = {
    home = {
      output = "homeConfigurations";
      derivation = [ "activationPackage" ];
      make =
        system:
        { identity, ... }:
        inputs.home-manager.lib.homeManagerConfiguration {
          pkgs = import inputs.nixpkgs { inherit system; };
          modules = modules "home" identity;
        };
    };
    nixos = {
      output = "nixosConfigurations";
      derivation = [
        "config"
        "system"
        "build"
        "toplevel"
      ];
      make =
        system:
        { identity, homes, ... }:
        inputs.nixpkgs.lib.nixosSystem {
          inherit system;
          modules = [
            inputs.home-manager.nixosModules.home-manager
            { home-manager.users = lib.mapAttrs (_: home: { imports = modules "home" home; }) homes; }
          ]
          ++ modules "nixos" identity;
        };
    };
    darwin = {
      output = "darwinConfigurations";
      derivation = [ "system" ];
      make =
        system:
        { identity, ... }:
        inputs.nix-darwin.lib.darwinSystem {
          inherit system;
          modules = modules "darwin" identity;
        };
    };
  };

  # platform が `system` の Host について、`one`（`declared` の項目）が
  # 宣言する、`class` の構成。
  entry =
    class: system: one:
    let
      inherit (one) identity;
      inherit (classes.${class}) output derivation make;
      report = "nix/layers/hosts/${identity.host}/deployments/${identity.deployment}/facter.json";
    in
    lib.nameValuePair identity.name (
      {
        inherit identity system;
        inherit (one) default;
        ready = true;
        configuration = make system one;
        attrPath = [
          output
          identity.name
        ]
        ++ derivation;
        check = "build-${class}-${identity.name}";
      }
      // lib.optionalAttrs (class == "nixos") {
        inherit report;
        ready = lib.elem report reports;
      }
    );

  # `class` の構成のうち、評価できるもの。
  ready = class: lib.filterAttrs (_: one: one.ready) config.configurations.${class};
in
{
  _file = ./assembly.nix;
  options.configurations = lib.mkOption {
    type = lib.types.lazyAttrsOf (lib.types.lazyAttrsOf lib.types.raw);
    readOnly = true;
    description = "The configurations that the Hosts declare, by class and name (nix/loader/default.nix 3).";
  };
  config = {
    configurations = lib.genAttrs (lib.attrNames classes) (
      class:
      lib.listToAttrs (
        lib.concatLists (
          lib.mapAttrsToList (
            host:
            { interface, ... }:
            map (entry class interface.system) (
              (declared layers.base.identity.values.runtime.defaults host interface).${class} or [ ]
            )
          ) layers.hosts
        )
      )
    );
    outputs = {
      flake = lib.mapAttrs' (
        class:
        { output, ... }:
        lib.nameValuePair output (lib.mapAttrs (_: one: one.configuration) (ready class))
      ) classes;
      checks =
        pkgs:
        lib.concatMapAttrs (
          class:
          { derivation, ... }:
          lib.mapAttrs' (
            _: one: lib.nameValuePair one.check (lib.getAttrFromPath derivation one.configuration)
          ) (lib.filterAttrs (_: one: one.system == pkgs.stdenv.hostPlatform.system) (ready class))
        ) classes;
    };
  };
}
