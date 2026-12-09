{
  lib,
  config,
  accounts,
  ...
}:
let
  cfg = config.dotfiles.nixos.preservation;
  home = config.users.users.${accounts.primary}.home;
in
{
  imports = [
    ../preservation.nix
    ../../../shared/base/paths.nix
  ];

  config = {
    boot.initrd.systemd.services = {
      initrd-switch-root.unitConfig.RequiresMountsFor = [ "/sysroot/var/lib/nixos" ];
      initrd-nixos-activation = lib.mkIf (!config.system.nixos-init.enable) {
        unitConfig.RequiresMountsFor = [ "/sysroot/var/lib/nixos" ];
      };
    };
    preservation = {
      enable = true;
      preserveAt = {
        "/persist" = {
          users = {
            ${accounts.primary} = {
              directories = cfg.userDirectories ++ [
                # Upstream joins these to the home directory.
                (lib.removePrefix "${home}/" config.dotfiles.paths.repository)
                "Downloads/awa"
                "Downloads/media"
              ];
            };
          };
          directories = [
            {
              directory = "/var/lib/nixos";
              inInitrd = true;
            }
            "/var/lib/nixos"
          ]
          ++ lib.optionals config.services.accounts-daemon.enable [ "/var/lib/AccountsService" ]
          ++ lib.optionals config.services.tailscale.enable [ "/var/lib/tailscale" ]
          ++ lib.optionals config.hardware.bluetooth.enable [ "/var/lib/bluetooth" ]
          ++ lib.optionals config.networking.networkmanager.enable [
            "/etc/NetworkManager/system-connections"
          ]
          ++ lib.optionals config.services.power-profiles-daemon.enable [ "/var/lib/power-profiles-daemon" ]
          ++ lib.optionals config.services.displayManager.noctalia-greeter.enable [
            {
              directory = "/var/lib/noctalia-greeter";
              # Appearance sync rejects a root-owned state directory.
              user = config.services.greetd.settings.default_session.user;
              group = config.users.users.${config.services.greetd.settings.default_session.user}.group;
              mode = "0750";
            }
          ]
          ++ cfg.directories;
          files = [
            {
              file = "/etc/machine-id";
              inInitrd = true;
              how = "symlink";
              createLinkTarget = true;
              configureParent = true;
            }
          ]
          ++ lib.optionals config.services.openssh.enable (
            map (key: {
              file = key.path;
              how = "symlink";
              configureParent = true;
            }) config.services.openssh.hostKeys
          );
        };
      };
    };
    # systemd places a transient machine ID over the symlink target on first
    # boot. Commit it to persistent storage before that transient mount goes away.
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
  };
}
