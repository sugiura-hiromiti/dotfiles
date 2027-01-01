# 起動をまたいで `/persist` に残すもの。ここに書くのは、OS のものと、利用者の
# password と、作業の directory。Program は、自分の state を、自分の file から
# `preservation.preserveAt` に足す。
{
  config,
  identity,
  lib,
  library,
  preservation,
  ...
}:
let
  # 上流は、これらを home directory につなげる。
  inherit (library.directories) relative;
in
{
  imports = [ preservation.nixosModules.default ];

  boot.initrd.systemd.services = {
    initrd-switch-root.unitConfig.RequiresMountsFor = [ "/sysroot/var/lib/nixos" ];
    initrd-nixos-activation = lib.mkIf (!config.system.nixos-init.enable) {
      unitConfig.RequiresMountsFor = [ "/sysroot/var/lib/nixos" ];
    };
  };
  preservation = {
    enable = true;
    preserveAt."/persist" = {
      users.${identity.account}.directories = [
        relative.repository
        relative.workspace
        relative.media
      ];
      directories = [
        # initrd で動く activation と、起動した後の system の、両方が使う。
        # 上流は、`inInitrd` の項目を、initrd でしか mount しない。
        {
          directory = "/var/lib/nixos";
          inInitrd = true;
        }
        "/var/lib/nixos"
      ]
      ++ lib.optional config.hardware.bluetooth.enable "/var/lib/bluetooth"
      ++ lib.optional config.networking.networkmanager.enable "/etc/NetworkManager/system-connections";
      files = [
        {
          file = "/etc/machine-id";
          inInitrd = true;
          how = "symlink";
          createLinkTarget = true;
          configureParent = true;
        }
      ];
    };
  };
  # installer が、尋ねた password を書く file。
  users.users.${identity.account}.hashedPasswordFile =
    "/persist/etc/dotfiles/password-${identity.account}.hash";
  # 最初の起動では、systemd が、symlink の先に一時的な machine ID を
  # mount する。その mount がなくなる前に、残る storage に書き込む。
  systemd.services.systemd-machine-id-commit = {
    unitConfig.ConditionPathIsMountPoint = [
      ""
      "/persist/etc/machine-id"
    ];
    serviceConfig.ExecStart = [
      ""
      "systemd-machine-id-setup --commit --root /persist"
    ];
  };
}
