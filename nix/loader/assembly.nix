# The assembly of the configurations (nix/loader/default.nix 3). The mechanism
# makes every configuration that a Host declares (`hosts.nix`), out of the
# modules that the units give it (`modules.nix`), with the input of its class:
# Home Manager, nixpkgs or nix-darwin. It writes the values that tell the
# configuration apart in the entry of the base unit `identity`. A NixOS system
# embeds the Homes of its accounts, each the same as the Home that is a
# configuration of its own. On Darwin, a Home is only that.
#
# `configurations.<class>.<name>` holds them, for the tools, each as:
#
# - `identity`: the values that tell it apart, as `dotfiles.base.identity` of
#   the configuration has them.
# - `default`: which of these values are the default ones of its Host
#   (`hosts.nix`).
# - `system`: its platform.
# - `ready`: whether it can be evaluated. A NixOS system needs `report`, the
#   report that nixos-facter makes of the machine of its deployment, which the
#   installer writes to this path of the repository. The Host passes the
#   report to its system.
# - `configuration`: what the input makes of the modules.
# - `attrPath`: where the flake has the derivation that builds it.
# - `check`: the name of the check that builds it.
#
# The outputs of the flake (`outputs.nix`) hold those that are ready:
# `homeConfigurations`, `nixosConfigurations` and `darwinConfigurations`, and
# their checks, each on its platform.
#
# `reports` holds the paths of the reports that there are.
{ lib }:
{ inputs, reports }:
{ config, ... }:
let
  inherit (config) layers;
  inherit (import ./hosts.nix { inherit lib; }) declared;
  modulesOf = import ./modules.nix { inherit lib; } layers;

  # The modules of the configuration of `class` that `identity` tells apart.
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

  # Each class of a configuration: the output of the flake that holds its
  # configurations, where one has the derivation that builds it, and what makes
  # one of an item of `declared` on a platform.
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

  # The configuration of `class` that `one`, an item of `declared`, declares for
  # a Host on `system`.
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

  # The configurations of `class` that are ready.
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
