# The assembly of the configurations (docs/flake-modules.md 3). The mechanism
# makes every configuration that a Host declares (`hosts.nix`), out of the
# modules that the units give it (`modules.nix`), with the input of its class:
# Home Manager, nixpkgs or nix-darwin. It writes the values that tell the
# configuration apart in the entry of the base unit `identity`. A NixOS system
# embeds the Homes of its accounts, each the same as the Home that is a
# configuration of its own. On Darwin, a Home is only that.
#
# `configurations.<class>.<name>` holds them, for the outputs of the flake and
# for the tools, each as:
#
# - `identity`: the values that tell it apart, as `dotfiles.base.identity` of
#   the configuration has them.
# - `system`: its platform.
# - `ready`: whether it can be evaluated. A NixOS system needs `report`, the
#   report that nixos-facter makes of the machine of its deployment, which the
#   installer writes to this path of the repository. The Host passes the
#   report to its system.
# - `configuration`: what the input makes of the modules.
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

  make = {
    home =
      system:
      { identity }:
      inputs.home-manager.lib.homeManagerConfiguration {
        pkgs = import inputs.nixpkgs { inherit system; };
        modules = modules "home" identity;
      };
    nixos =
      system:
      { identity, homes }:
      inputs.nixpkgs.lib.nixosSystem {
        inherit system;
        modules = [
          inputs.home-manager.nixosModules.home-manager
          { home-manager.users = lib.mapAttrs (_: home: { imports = modules "home" home; }) homes; }
        ]
        ++ modules "nixos" identity;
      };
    darwin =
      system:
      { identity, ... }:
      inputs.nix-darwin.lib.darwinSystem {
        inherit system;
        modules = modules "darwin" identity;
      };
  };

  # The configuration of `class` that `one`, an item of `declared`, declares for
  # a Host on `system`.
  entry =
    class: system: one:
    let
      inherit (one) identity;
      report = "nix/layers/hosts/${identity.host}/deployments/${identity.deployment}/facter.json";
    in
    lib.nameValuePair identity.name (
      {
        inherit identity system;
        ready = true;
        configuration = make.${class} system one;
      }
      // lib.optionalAttrs (class == "nixos") {
        inherit report;
        ready = lib.elem report reports;
      }
    );
in
{
  _file = ./assembly.nix;
  options.configurations = lib.mkOption {
    type = lib.types.lazyAttrsOf (lib.types.lazyAttrsOf lib.types.raw);
    readOnly = true;
    description = "The configurations that the Hosts declare, by class and name (docs/flake-modules.md 3).";
  };
  config.configurations = lib.genAttrs (lib.attrNames make) (
    class:
    lib.listToAttrs (
      lib.concatLists (
        lib.mapAttrsToList (
          host:
          { interface, ... }:
          map (entry class interface.system) ((declared host interface).${class} or [ ])
        ) layers.hosts
      )
    )
  );
}
