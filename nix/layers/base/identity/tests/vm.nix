# Switches a VM from one deployment to another, and checks that the file with
# the Host and the deployment is the one of the running system, after a
# rollback too.
{ config, ... }:
let
  inherit (config.layers.base) identity;
  system = deployment: {
    imports = identity.common ++ identity.nixos;
    dotfiles.base.identity = {
      host = "test-host";
      inherit deployment;
    };
  };
in
{
  layers.base.identity.tests.vm =
    pkgs:
    pkgs.testers.runNixOSTest {
      name = "dotfiles.identity-vm";
      requiredFeatures.kvm = false;
      defaults = { lib, modulesPath, ... }: {
        imports = [ (modulesPath + "/profiles/minimal.nix") ];
        nix.enable = true;
        system.switch.enable = true;
        system.tools.nixos-rebuild.enable = true;
        boot = {
          loader = {
            grub = {
              device = lib.mkOverride 5 "nodev";
            };
          };
        };
      };
      nodes = {
        generationA = { nodes, ... }: {
          imports = [ (system "a") ];
          virtualisation.additionalPaths = [ nodes.generationB.system.build.toplevel ];
        };
        generationB = system "b";
      };
      testScript = { nodes, ... }: ''
        import json

        generationA.start()
        generationA.wait_for_console_text("connecting to host...", timeout=900)
        generationA.wait_for_unit("multi-user.target")

        def assert_identity(deployment):
            identity = json.loads(generationA.succeed("cat /etc/dotfiles/identity.json"))
            assert identity == {"host": "test-host", "deployment": deployment}, identity

        with subtest("activate generation A through the system profile"):
            generationA.succeed(
                "nix-env --profile /nix/var/nix/profiles/system "
                "--set ${nodes.generationA.system.build.toplevel}"
            )
            generationA.succeed("/nix/var/nix/profiles/system/bin/switch-to-configuration switch")
            assert_identity("a")

        with subtest("activate generation B"):
            generationA.succeed(
                "nix-env --profile /nix/var/nix/profiles/system "
                "--set ${nodes.generationB.system.build.toplevel}"
            )
            generationA.succeed("/nix/var/nix/profiles/system/bin/switch-to-configuration switch")
            assert_identity("b")

        with subtest("rollback restores generation A identity"):
            # The offline VM has no nixpkgs source for rebuilding nixos-rebuild itself.
            generationA.succeed("nixos-rebuild switch --rollback --no-reexec")
            assert_identity("a")
            generationA.succeed(
                "test $(readlink -f /nix/var/nix/profiles/system) "
                "= ${nodes.generationA.system.build.toplevel}"
            )
      '';
    };
}
