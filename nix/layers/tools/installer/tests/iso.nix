# The ISO (`values/iso.nix`) of a Host whose machine has no report yet: what its
# service needs of the terminal, the network and Nix.
{
  lib,
  config,
  source,
}:
{
  layers.tools.installer.tests.iso =
    pkgs:
    let
      installer = config.layers.tools.installer.values.iso {
        inherit source;
        system = pkgs.stdenv.hostPlatform.system;
        host = "unprobed-host";
        target = "unprobed-host--deployment-qemu--theme-dark--session-tty";
        primaryAccount = "operator";
        facterRelativePath = "nix/layers/hosts/unprobed-host/deployments/qemu/facter.json";
      };
      service = installer.config.systemd.services.dotfiles-installer;
    in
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
    '';
}
