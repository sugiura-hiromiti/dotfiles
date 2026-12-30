# まだ機器の報告がない Host の ISO（`values/iso.nix`）で、その service が、
# terminal と network と Nix について必要とするもの。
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
    ) "ISO の volume label が、ISO9660 の上限（32 文字）を超えている";
    assert lib.assertMsg (
      service.serviceConfig.UMask == "0077"
    ) "installer が作る password などの file を、ほかの利用者が読める";
    assert lib.assertMsg (
      service.serviceConfig.StandardInput == "tty-force"
      && service.serviceConfig.StandardOutput == "tty"
      && service.serviceConfig.TTYPath == "/dev/tty1"
      && !installer.config.systemd.services."getty@tty1".enable
    ) "installer が tty1 を占有していない";
    assert lib.assertMsg (lib.elem "multi-user.target"
      installer.config.systemd.services."getty@tty2".wantedBy
    ) "復旧に使う tty2 がない";
    assert lib.assertMsg (
      installer.config.networking.networkmanager.enable
      && !installer.config.networking.useDHCP
      && !installer.config.networking.wireless.autoDetectInterfaces
      && installer.config.networking.wireless.dbusControlled
    ) "network の interface と Wi-Fi の認証を、NetworkManager のほかも扱っている";
    assert lib.assertMsg (
      lib.elem "NetworkManager.service" service.after
      && lib.elem "NetworkManager.service" service.wants
      && !(lib.elem "network-online.target" service.after)
      && !(lib.elem "network-online.target" service.wants)
      && !installer.config.systemd.services.NetworkManager-wait-online.enable
    ) "installer が Wi-Fi を尋ねるのが、NetworkManager の起動より前か、接続を待った後になっている";
    assert lib.assertMsg (
      builtins.match "-.*/bin/nm-online --wait-for-startup --quiet --timeout [1-9][0-9]*" service.serviceConfig.ExecStartPre
      != null
    ) "NetworkManager を待つ時間に上限がないか、時間切れで install が止まる";
    assert lib.assertMsg (lib.all
      (feature: lib.elem feature installer.config.nix.settings.experimental-features)
      [
        "nix-command"
        "flakes"
      ]
    ) "installer の Nix で、flake の command が使えない";
    pkgs.runCommandLocal "installer-iso-test" { } ''
      test -x ${service.serviceConfig.ExecStart}
      touch "$out"
    '';
}
