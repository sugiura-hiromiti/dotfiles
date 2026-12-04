# The restriction on Host files (`nix/lib/host-file.nix`): a Host file writes
# only `dotfiles`. Fake Host modules are wrapped and evaluated against fake
# declarations. Each module that must stop also evaluates unwrapped, so only
# the wrapping stops it.
{ lib, pkgs }:
let
  hostFile = import ../../lib/host-file.nix { inherit lib; };
  file = "/fake/hosts/test/home.nix";
  wrap = hostFile file;

  # Upstream-like options that a Host file must not write.
  upstream = lib.mkOption {
    type = lib.types.attrsOf lib.types.anything;
    default = { };
  };
  declarations = {
    options = {
      dotfiles = lib.mkOption {
        type = lib.types.attrsOf lib.types.str;
        default = { };
      };
      programs = upstream;
      boot = upstream;
      home = upstream;
      services = upstream;
    };
    config._module.args.fixture = "from a module argument";
  };
  evaluate =
    module:
    lib.evalModules {
      modules = [
        declarations
        module
      ];
    };

  # Whether every declared option evaluates.
  evaluates =
    module:
    (builtins.tryEval (
      builtins.deepSeq (lib.attrVals [
        "dotfiles"
        "programs"
        "boot"
        "home"
        "services"
      ] (evaluate module).config) true
    )).success;

  expect = name: condition: lib.assertMsg condition "meta-host-files: ${name}";
  passes =
    name: module: dotfiles:
    let
      evaluated = evaluate (wrap module);
    in
    expect "${name} keeps its definitions" (evaluated.config.dotfiles == dotfiles)
    && expect "${name} keeps the Host file as the location of its definitions" (
      lib.unique evaluated.options.dotfiles.files == [ file ]
    );
  stops =
    name: module:
    expect "${name} evaluates unwrapped" (evaluates module)
    && expect "${name} stops evaluation when wrapped" (!evaluates (wrap module));
in
assert passes "an attribute set" { dotfiles.value = "plain"; } { value = "plain"; };
assert passes "a function of module arguments" (
  { fixture, ... }:
  {
    dotfiles.value = fixture;
  }
) { value = "from a module argument"; };
assert passes "a top-level mkMerge"
  (
    { lib, ... }:
    lib.mkMerge [
      { dotfiles.value = "merged"; }
      (lib.mkIf true { dotfiles.other = "conditional"; })
    ]
  )
  {
    value = "merged";
    other = "conditional";
  };
assert passes "a top-level mkIf" (
  { lib, ... }:
  lib.mkIf true {
    dotfiles.value = "conditional";
  }
) { value = "conditional"; };
assert passes "a top-level mkOverride" (
  { lib, ... }:
  lib.mkDefault {
    dotfiles.value = "default";
  }
) { value = "default"; };
assert stops "a top-level upstream option" {
  dotfiles.value = "plain";
  programs.value = "upstream";
};
assert stops "an upstream option from a function" (
  { fixture, ... }:
  {
    boot.value = fixture;
  }
);
assert stops "an upstream option under a false condition" (
  { lib, ... }:
  lib.mkIf false {
    home.value = "hidden";
  }
);
assert stops "an upstream option in a later mkMerge item" (
  { lib, ... }:
  lib.mkMerge [
    { dotfiles.value = "first"; }
    { services.value = "second"; }
  ]
);
assert stops "imports" {
  imports = [ { dotfiles.value = "imported"; } ];
};
assert stops "an explicit config" {
  config.dotfiles.value = "explicit";
};
pkgs.runCommandLocal "meta-host-files" { } ''touch "$out"''
