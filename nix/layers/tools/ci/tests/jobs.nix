# The jobs of the platforms of a fake flake, whose values are never read.
{ lib, config }:
let
  inherit (config.layers.tools.ci.values) jobs;
  jobsFor = system: outputs: jobs { inherit outputs system; };
  flake = {
    checks = {
      aarch64-linux = {
        non-vm.entries = {
          lint = null;
          "a.b" = null;
        };
        lint = null;
        "a.b" = null;
        boot-vm = null;
      };
      aarch64-darwin = {
        non-vm.entries.lint = null;
        lint = null;
      };
      x86_64-linux.non-vm.entries = { };
    };
    installers.aarch64-linux.machine = null;
    devShells.aarch64-darwin.default = null;
    apps.aarch64-linux.run = null;
    formatter.aarch64-darwin = null;
    nixosConfigurations.machine = null;
  };
  machine = "nixosConfigurations.machine.config.system.build.toplevel.drvPath";
in
{
  layers.tools.ci.tests.jobs =
    # The CI builds the checks that `non-vm` collects, and evaluates the other
    # checks and outputs. The jobs of a Linux system evaluate the NixOS
    # configurations. A name that an attribute path cannot hold as it is gets
    # quotes.
    assert
      jobsFor "aarch64-linux" flake == {
        build = [
          ''checks.aarch64-linux."a.b"''
          "checks.aarch64-linux.lint"
        ];
        evaluate = [
          "checks.aarch64-linux.boot-vm.drvPath"
          "apps.aarch64-linux.run.program"
          "installers.aarch64-linux.machine.drvPath"
          machine
        ];
      };
    assert
      jobsFor "aarch64-darwin" flake == {
        build = [ "checks.aarch64-darwin.lint" ];
        evaluate = [
          "devShells.aarch64-darwin.default.drvPath"
          "formatter.aarch64-darwin.drvPath"
        ];
      };
    assert
      jobsFor "x86_64-linux" flake == {
        build = [ ];
        evaluate = [ machine ];
      };
    # Checks without `non-vm` stop the jobs, which would build none of them.
    assert
      !(builtins.tryEval (
        lib.deepSeq (jobsFor "aarch64-linux" { checks.aarch64-linux.lint = null; }) true
      )).success;
    pkgs: pkgs.runCommandLocal "ci-jobs-test" { } ''touch "$out"'';
}
