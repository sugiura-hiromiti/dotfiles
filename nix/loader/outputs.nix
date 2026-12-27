# The outputs of the flake (nix/loader/default.nix 3 and 4.1), in the option
# `outputs`, which `flake-parts.nix` gives to flake-parts:
#
# - `apps`, `checks` and `devShells`, by name, and `formatter`: each a function
#   that gives them for `pkgs`, the packages of a platform.
# - `flake`, the outputs of no platform, by name.
#
# Each option of a tool that holds an output, and each test, is a module here,
# since the names come from the paths of the files (`layers.nix`): an error in
# a file stops only its own output, and so do two files that write the same
# output (4.3). The files of a tool give:
#
# - `apps/<name>.nix`, `checks/<name>.nix`, `devShells/<name>.nix` and
#   `formatter.nix`, what the output of the flake holds, for each platform.
# - `outputs/<name>.nix`, the output `<name>`.
#
# The checks also hold the tests (4.5), on Linux only: a test that only
# evaluates gives the same result on every platform, and the others run Linux
# programs and VMs. A test of a tool that is to run on every platform is one of
# its `checks`.
#
# - `library/tests/<name>.nix` writes `library.tests.<name>`, a value that is
#   `true` when the test passes. It is the check `library-<name>`.
# - `tests/<name>.nix` of a unit writes a function that gives the derivation of
#   the test for `pkgs`. It is the check `<layer>-<unit>-<name>`, a VM test when
#   its name ends in `-vm`.
# - `loader` tests the mechanism (`tests/`).
#
# The check `non-vm` holds every check that needs no VM, for the CI. The name of
# one that needs a VM ends in `-vm`.
#
# `libraryTests` holds the names of the tests of the library, and `items` what
# the files of the units write (`layers.nix`).
{ lib }:
{ items, libraryTests }:
let
  onLinux = given: pkgs: lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux (given pkgs);

  # The module of the output that the option `option` of the unit `name` of
  # `layer` holds.
  itemModule =
    {
      layer,
      name,
      option,
    }:
    { config, ... }:
    let
      at = [
        "layers"
        layer
        name
      ]
      ++ option;
      value = lib.getAttrFromPath at config;
      output = lib.head option;
      item = lib.last option;
    in
    {
      _file = lib.showOption at;
      outputs =
        if output == "tests" then
          {
            checks = onLinux (pkgs: {
              "${layer}-${name}-${item}" = value pkgs;
            });
          }
        else if output == "outputs" then
          { flake.${item} = value; }
        else if output == "formatter" then
          { formatter = value; }
        else
          { ${output} = pkgs: { ${item} = value pkgs; }; };
    };

  # The option of the outputs `what` of a platform, each of the type `type`.
  ofPlatform =
    what: type:
    lib.mkOption {
      type = lib.types.functionTo (lib.types.lazyAttrsOf type);
      default = _: { };
      description = "The ${what} of the flake for `pkgs`, by name.";
    };
in
{
  imports = map itemModule items ++ [
    (
      { config, ... }:
      {
        _file = ./outputs.nix;
        options.outputs = {
          apps = ofPlatform "apps" lib.types.raw;
          checks = ofPlatform "checks" lib.types.package // {
            # `non-vm` is added to the merged checks, which it holds, and not
            # defined beside them: a definition would evaluate them again.
            apply =
              checksFor: pkgs:
              let
                checks = checksFor pkgs;
              in
              lib.attrsets.unionOfDisjoint checks {
                non-vm = pkgs.linkFarm "non-vm-checks" (
                  lib.filterAttrs (name: _: !lib.hasSuffix "-vm" name) checks
                );
              };
          };
          devShells = ofPlatform "devShells" lib.types.package;
          formatter = lib.mkOption {
            type = lib.types.functionTo lib.types.package;
            description = "The formatter of the flake for `pkgs`.";
          };
          flake = lib.mkOption {
            type = lib.types.lazyAttrsOf lib.types.raw;
            default = { };
            description = "The outputs of the flake that are of no platform, or that hold their platforms themselves, by name.";
          };
        };
        config.outputs.checks = onLinux (
          pkgs:
          {
            loader = import ./tests { inherit lib pkgs; };
          }
          // lib.listToAttrs (
            map (
              name:
              lib.nameValuePair "library-${name}" (
                pkgs.runCommandLocal "library-${name}" { } (
                  if config.library.tests.${name} == true then
                    ''touch "$out"''
                  else
                    throw "`library.tests.${name}` is not `true`, but a test of the library is `true` when it passes (nix/loader/outputs.nix)."
                )
              )
            ) libraryTests
          )
        );
      }
    )
  ];
}
