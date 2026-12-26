# Installs a NixOS system with the disk of the base unit `storage` on a VM,
# boots it twice, and checks what a boot keeps: the base unit `impermanence`
# empties the root, and the base unit `preservation` keeps the state of the
# system and the directories of the base unit `paths`.
{
  config,
  lib,
  home-manager,
  ...
}:
let
  # The units that the test runs, with the units that turn on the services
  # whose state the test checks, as the configurations do.
  units = lib.attrVals [
    "identity"
    "storage"
    "impermanence"
    "paths"
    "preservation"
    "hardware"
    "networking"
    "remote-access"
  ] config.layers.base;
in
{
  layers.base.impermanence.tests.vm =
    pkgs:
    let
      targetSystem = lib.nixosSystem {
        system = pkgs.stdenv.hostPlatform.system;
        modules = lib.concatMap (unit: unit.common ++ unit.nixos) units ++ [
          # Home Manager writes the home directory again after a boot empties it.
          home-manager.nixosModules.home-manager

          ({ modulesPath, ... }: {
            imports = [
              (modulesPath + "/profiles/minimal.nix")
              (modulesPath + "/profiles/qemu-guest.nix")
              (modulesPath + "/testing/test-instrumentation.nix")
            ];
          })

          {
            disko.devices.disk.main.content.partitions.system.content.subvolumes."@swap".swap.swapfile.size =
              lib.mkForce "256M";
          }

          {
            system.activationScripts.impermanenceActivationProbe = ''
              mkdir -p /var/lib/nixos
              previous=$(cat /var/lib/nixos/impermanence-activation-count 2>/dev/null || echo 0)
              printf '%s\n' "$((previous + 1))" > /var/lib/nixos/impermanence-activation-count
            '';
            services.tailscale.disableUpstreamLogging = true;
            home-manager = {
              users = {
                a = {
                  home = {
                    stateVersion = "26.05";
                    file = {
                      ".config/impermanence-reconstruction-probe" = {
                        text = "reconstructed\n";
                      };
                    };
                  };
                };
              };
            };
            users = {
              users = {
                a = {
                  isNormalUser = true;
                  uid = 1000;
                };
              };
            };
            boot = {
              loader = {
                systemd-boot = {
                  enable = true;
                };
                efi.canTouchEfiVariables = false;
                grub = {
                  enable = false;
                };
              };
            };
            dotfiles.base = {
              identity = {
                host = "impermanence";
                deployment = "vm";
                account = "a";
              };
              paths = {
                repository = "/home/a/dotfiles";
                downloads = "/home/a/Downloads";
              };
            };
          }
        ];
      };
      diskoScript = targetSystem.config.system.build.diskoScript;
      targetTopLevel = targetSystem.config.system.build.toplevel;
    in
    pkgs.testers.runNixOSTest {
      name = "dotfiles.impermanence-vm";
      requiredFeatures.kvm = false;
      nodes = {
        target = {
          virtualisation = {
            fileSystems = {
              "/" = {
                device = "/dev/disk/by-partlabel/unused-test-root";
                fsType = "ext4";
              };
            };
            diskImage = "./target.qcow2";
            useBootLoader = true;
            useEFIBoot = true;
            useDefaultFilesystems = false;
            efi = {
              keepVariables = false;
            };
          };
        };
        installer = {
          virtualisation = {
            diskImage = "./target.qcow2";
            diskSize = 4096;
            additionalPaths = [ targetTopLevel ];
            rootDevice = "/dev/vdb";
            emptyDiskImages = [ 1024 ];
            fileSystems = {
              "/" = {
                autoFormat = true;
              };
            };
          };
        };
      };
      testScript = ''
        with subtest("provision and install impermanent system"):
            installer.start()
            # The driver shell handshake has a fixed 300s limit. Wait for the
            # instrumentation readiness marker first so TCG can finish booting.
            installer.wait_for_console_text("connecting to host...", timeout=900)
            installer.wait_for_unit("multi-user.target")
            installer.succeed("test -b /dev/vda")
            installer.succeed("ln -s /dev/vda /dev/dotfiles-install-target")
            installer.succeed("${diskoScript}")

            installer.succeed("test -b /dev/disk/by-partlabel/dotfiles-system")

            installer.succeed("mountpoint -q /mnt")
            installer.succeed("mountpoint -q /mnt/nix")
            installer.succeed("mountpoint -q /mnt/persist")
            installer.succeed("mountpoint -q /mnt/boot")
            installer.succeed("mountpoint -q /mnt/swap")

            installer.succeed(
                "${pkgs.nixos-install-tools}/bin/nixos-install "
                "--root /mnt "
                "--system ${targetTopLevel} "
                "--no-channel-copy "
                "--no-root-password "
            )

            installer.succeed("test -L /mnt/nix/var/nix/profiles/system")
            installer.succeed("test -e /mnt/etc/NIXOS")
            installer.succeed("test -e /mnt/boot/loader/loader.conf")
            installer.succeed(
                "test -e /mnt/boot/EFI/BOOT/"
                "BOOT${lib.toUpper pkgs.stdenv.hostPlatform.efiArch}.EFI"
            )

            installer.succeed("umount -R /mnt")
            installer.succeed("sync")
            installer.shutdown()

        with subtest("boot installed impermanent system"):
            target.state_dir = installer.state_dir
            target.start(allow_reboot=True)
            target.wait_for_console_text("connecting to host...|Kernel panic", timeout=900)
            assert "Kernel panic" not in target.get_console_log(), target.get_console_log()[-20000:]
            target.wait_for_unit("multi-user.target")
            target.wait_for_unit("home-manager-a.service")
            target.succeed("grep -qx reconstructed " "/home/a/.config/impermanence-reconstruction-probe")

            target.succeed("mountpoint -q /var/lib/nixos")
            target.succeed('test "$(findmnt -n -o FSROOT /swap)" = /@swap')
            target.succeed("swapon --show=NAME --noheadings | grep -Fx /swap/swapfile")
            activation_count = int(target.succeed("cat /var/lib/nixos/impermanence-activation-count").strip())
            assert activation_count >= 1
            assert int(target.succeed("cat /persist/var/lib/nixos/impermanence-activation-count").strip()) == activation_count
            target.succeed('test "$(findmnt -n -o FSTYPE /)" = btrfs')
            target.succeed('test "$(findmnt -n -o FSROOT /)" = /@root')
            target.succeed('test "$(findmnt -n -o FSROOT /nix)" = /@nix')
            target.succeed('test "$(findmnt -n -o FSROOT /persist)" = /@persist')

        with subtest("persistent services before reboot"):
            target.wait_for_unit("sshd.service")
            target.wait_for_unit("tailscaled.service")
            target.wait_for_unit("NetworkManager.service")
            machine_id = target.succeed("cat /etc/machine-id").strip()
            assert len(machine_id) == 32 and all(c in "0123456789abcdef" for c in machine_id)
            target.succeed("su - a -c 'test -r /etc/machine-id'")
            ssh_key = target.succeed("ssh-keygen -y -f /etc/ssh/ssh_host_ed25519_key").strip()
            target.succeed("nmcli connection add type dummy ifname ptest0 con-name ptest0")
            nm_uuid = target.succeed("nmcli -g connection.uuid connection show ptest0").strip()
            target.succeed("tailscale status --json --peers=false >/dev/null")
            target.succeed("echo tailscale-preserved > /var/lib/tailscale/preservation-test")

        with subtest("create disposable and persistent state"):
            target.succeed("mountpoint -q /home/a/dotfiles")
            target.succeed("su - a -c 'echo repository > ~/dotfiles/probe'")
            target.succeed("echo nix-persistent > /nix/impermanence-nix-marker")
            target.succeed("echo disposable > /impermanence-root-marker")
            target.succeed(
                "echo persistent > /persist/impermanence-persist-marker"
            )
            target.succeed(
                "echo disposable > "
                "/home/a/.config/impermanence-disposable-marker"
            )

            target.succeed(
                "echo preserved > /var/lib/nixos/impermanence-preservation-marker"
            )
            target.succeed(
                "grep -qx preserved "
                "/persist/var/lib/nixos/impermanence-preservation-marker"
            )

        with subtest("reboot impermanent system"):
            target.succeed("sync")
            target.reboot()
            target.wait_for_console_text("connecting to host...|Kernel panic", timeout=900)
            assert "Kernel panic" not in target.get_console_log(), target.get_console_log()[-20000:]
            target.wait_for_unit("multi-user.target")
            target.wait_for_unit("home-manager-a.service")
            assert int(target.succeed("cat /persist/var/lib/nixos/impermanence-activation-count").strip()) > activation_count

        with subtest("persistent services after reboot"):
            target.wait_for_unit("sshd.service")
            target.wait_for_unit("tailscaled.service")
            target.wait_for_unit("NetworkManager.service")
            assert target.succeed("cat /etc/machine-id").strip() == machine_id
            assert target.succeed("ssh-keygen -y -f /etc/ssh/ssh_host_ed25519_key").strip() == ssh_key
            assert target.succeed("nmcli -g connection.uuid connection show ptest0").strip() == nm_uuid
            target.succeed("tailscale status --json --peers=false >/dev/null")
            target.succeed("grep -qx tailscale-preserved /var/lib/tailscale/preservation-test")
            target.succeed("grep -qx tailscale-preserved /persist/var/lib/tailscale/preservation-test")

        with subtest("verify impermanence contract"):
            target.succeed("grep -qx repository /home/a/dotfiles/probe")
            target.succeed("grep -qx repository /persist/home/a/dotfiles/probe")
            target.succeed("grep -qx nix-persistent /nix/impermanence-nix-marker")
            target.succeed("su - a -c 'echo writable >> ~/dotfiles/probe'")
            target.succeed("test ! -e /impermanence-root-marker")

            target.succeed(
                'test "$(cat /persist/impermanence-persist-marker)" = persistent'
            )

            target.succeed(
                "grep -qx preserved "
                "/var/lib/nixos/impermanence-preservation-marker"
            )
            target.succeed(
                "grep -qx preserved "
                "/persist/var/lib/nixos/impermanence-preservation-marker"
            )

            target.succeed(
                "test ! -e /home/a/.config/impermanence-disposable-marker"
            )
            target.succeed(
                "grep -qx reconstructed "
                "/home/a/.config/impermanence-reconstruction-probe"
            )
      '';
    };
}
