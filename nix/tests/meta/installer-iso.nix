{
  lib,
  pkgs,
  nixpkgs,
  self,
}:
let
  source = self.outPath;
  system = pkgs.stdenv.hostPlatform.system;
  mkEntry = host: deployment: theme: {
    name = "${host}--deployment-${deployment}--theme-${theme}--session-tty";
    config = {
      inherit host system;
      deploymentName = deployment;
      facterRelativePath = "nix/profiles/hosts/${host}/deployments/${deployment}/facter.json";
      facterReady = false;
      accounts.primary = "operator";
    };
  };
  inherit
    (
      (import ../../flake/installer.nix {
        inherit lib nixpkgs;
        self.outPath = source;
        declaredNixosTargetEntries = [
          (mkEntry "test-host" "qemu" "dark")
          (mkEntry "test-host" "qemu" "light")
          (mkEntry "test-host" "parallels" "dark")
          (mkEntry "no-default" "qemu" "dark")
          {
            name = "foreign-system";
            config.system = "foreign-system";
          }
        ];
        declaredNixosHostsForSystem = _: [
          {
            host = "test-host";
            deploymentNames = [
              "parallels"
              "qemu"
            ];
            defaultDeploymentName = "parallels";
          }
          {
            host = "no-default";
            deploymentNames = [ "qemu" ];
            defaultDeploymentName = null;
          }
        ];
        defaultTarget =
          {
            target,
            hostName,
            deploymentName ? "parallels",
          }:
          assert target == "nixos";
          "${hostName}--deployment-${deploymentName}--theme-dark--session-tty";
      }).perSystem
        { inherit system; }
    )
    packages
    ;
  installer = import ../../installer/iso.nix {
    inherit nixpkgs source;
    system = pkgs.stdenv.hostPlatform.system;
    host = "unprobed-host";
    target = "unprobed-host--deployment-qemu--theme-dark--session-tty";
    primaryAccount = "operator";
    facterRelativePath = "nix/profiles/hosts/unprobed-host/deployments/qemu/facter.json";
  };
  service = installer.config.systemd.services.dotfiles-installer;
  collidingPackages =
    (
      (import ../../flake/installer.nix {
        inherit lib nixpkgs;
        self.outPath = source;
        declaredNixosTargetEntries =
          map
            (
              host:
              (mkEntry host "qemu" "dark")
              // {
                name = "${host}--deployment-qemu";
              }
            )
            [
              "test-host"
              "selection-test-host"
            ];
        declaredNixosHostsForSystem = _: [
          {
            host = "test-host";
            deploymentNames = [ "qemu" ];
            defaultDeploymentName = null;
          }
        ];
        defaultTarget = _: "test-host--deployment-qemu";
      }).perSystem
        { inherit system; }
    ).packages;
in
assert lib.assertMsg (
  !(builtins.tryEval (builtins.attrNames collidingPackages)).success
) "Installer selection aliases must not silently overwrite declared target packages";
assert
  builtins.attrNames packages == [
    "installer-no-default--deployment-qemu--theme-dark--session-tty"
    "installer-selection-no-default--deployment-qemu"
    "installer-selection-test-host"
    "installer-selection-test-host--deployment-parallels"
    "installer-selection-test-host--deployment-qemu"
    "installer-test-host--deployment-parallels--theme-dark--session-tty"
    "installer-test-host--deployment-qemu--theme-dark--session-tty"
    "installer-test-host--deployment-qemu--theme-light--session-tty"
  ];
assert
  packages.installer-selection-test-host--deployment-qemu.drvPath
  == packages.installer-test-host--deployment-qemu--theme-dark--session-tty.drvPath;
assert
  packages.installer-selection-test-host.drvPath
  == packages.installer-test-host--deployment-parallels--theme-dark--session-tty.drvPath;
assert
  packages.installer-test-host--deployment-qemu--theme-dark--session-tty.installerIdentity == {
    host = "test-host";
    deployment = "qemu";
    target = "test-host--deployment-qemu--theme-dark--session-tty";
  };
assert
  packages.installer-selection-test-host.installerIdentity == {
    host = "test-host";
    deployment = "parallels";
    target = "test-host--deployment-parallels--theme-dark--session-tty";
  };
assert
  packages.installer-selection-test-host--deployment-qemu.installerIdentity == {
    host = "test-host";
    deployment = "qemu";
    target = "test-host--deployment-qemu--theme-dark--session-tty";
  };
assert lib.assertMsg (
  builtins.stringLength installer.config.isoImage.volumeID <= 32
) "Installer volume labels must fit the ISO9660 limit for long host keys";
assert lib.assertMsg (
  service.serviceConfig.UMask == "0077"
) "The installer must create private password and runtime files";
assert lib.assertMsg (
  service.serviceConfig.StandardInput == "tty-force"
  && service.serviceConfig.StandardOutput == "tty"
  && service.serviceConfig.TTYPath == "/dev/tty1"
  && !installer.config.systemd.services."getty@tty1".enable
) "The installer must own tty1";
assert lib.assertMsg (lib.elem "multi-user.target"
  installer.config.systemd.services."getty@tty2".wantedBy
) "tty2 must remain available for recovery";
assert lib.assertMsg (
  installer.config.networking.networkmanager.enable
  && !installer.config.networking.useDHCP
  && !installer.config.networking.wireless.autoDetectInterfaces
  && installer.config.networking.wireless.dbusControlled
) "NetworkManager must own installer network interfaces and Wi-Fi authentication";
assert lib.assertMsg
  (
    lib.elem "NetworkManager.service" service.after
    && lib.elem "NetworkManager.service" service.wants
    && !(lib.elem "network-online.target" service.after)
    && !(lib.elem "network-online.target" service.wants)
    && !installer.config.systemd.services.NetworkManager-wait-online.enable
  )
  "The installer must prompt for Wi-Fi after NetworkManager starts, without waiting for a connection";
assert lib.assertMsg
  (
    builtins.match "-.*/bin/nm-online --wait-for-startup --quiet --timeout [1-9][0-9]*" service.serviceConfig.ExecStartPre
    != null
  )
  "NetworkManager device discovery must have a bounded startup wait whose timeout permits offline installation";
assert lib.assertMsg (lib.all
  (feature: lib.elem feature installer.config.nix.settings.experimental-features)
  [
    "nix-command"
    "flakes"
  ]
) "Installer flake commands need the Nix CLI features";
pkgs.runCommandLocal "installer-iso-test" { } ''
  test -x ${service.serviceConfig.ExecStart}
  touch "$out"
''
