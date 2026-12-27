# The jobs that CI runs for `system`: one for each flake attribute that
# `nix flake check` examines there, and one for each installer, which it does
# not know. CI builds the checks that `non-vm` collects, which need no VM. It
# evaluates the other checks, which run a VM, and the other outputs. `non-vm`
# itself gets no job, since the checks it collects have their own. NixOS
# configurations are not per-system outputs: the jobs of a Linux system
# evaluate all of them.
{
  lib,
  outputs,
  system,
}:
let
  # The attribute path of `name` in the per-system `output`, then `rest`.
  attr =
    output: rest: name:
    "${output}.${system}.${lib.strings.escapeNixIdentifier name}${rest}";
  namesOf = output: lib.attrNames (outputs.${output}.${system} or { });
  checks = outputs.checks.${system};
  # Without `non-vm`, CI would build none of the checks.
  nonVm =
    checks.non-vm
      or (throw "CI builds the checks that `checks.${system}.non-vm` collects, but there is no such check.");
  built = lib.attrNames nonVm.entries;
  vmChecks = lib.attrNames (lib.removeAttrs checks ([ "non-vm" ] ++ built));
  nixosConfigurations = lib.optionals (lib.systems.elaborate system).isLinux (
    lib.attrNames (outputs.nixosConfigurations or { })
  );
in
{
  build = map (attr "checks" "") built;
  evaluate =
    map (attr "checks" ".drvPath") vmChecks
    ++ map (attr "packages" ".drvPath") (namesOf "packages")
    ++ map (attr "devShells" ".drvPath") (namesOf "devShells")
    ++ map (attr "apps" ".program") (namesOf "apps")
    ++ map (attr "installers" ".drvPath") (namesOf "installers")
    ++ lib.optional (outputs ? formatter.${system}) "formatter.${system}.drvPath"
    ++ map (
      name:
      "nixosConfigurations.${lib.strings.escapeNixIdentifier name}.config.system.build.toplevel.drvPath"
    ) nixosConfigurations;
}
