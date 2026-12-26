# What a NixOS Host keeps across boots, in `/persist`, with the upstream
# preservation module: the state of the system and of its services, the
# directories of the primary account that the base unit `paths` names, and
# the directories that the owners of other modules ask for in the entry: the
# system's here, and the home's in the Home part (`home.nix`), which this
# part reads from the Home of the primary account. The base unit
# `impermanence` empties the root at every boot.
{ preservation, ... }:
{
  layers.base.preservation.nixos =
    {
      lib,
      config,
      ...
    }:
    let
      cfg = config.dotfiles.base.preservation;
      inherit (config.dotfiles.base) paths;
      home = config.users.users.${cfg.account}.home;
      # The directories that the Home of the primary account asks for. The
      # installer's fixtures embed no Home, and the impermanence test one
      # without the units; they ask for none.
      homeDirectories =
        config.home-manager.users.${cfg.account}.dotfiles.base.preservation.directories or [ ];
    in
    {
      imports = [ preservation.nixosModules.default ];

      options.dotfiles.base.preservation = {
        account = lib.mkOption {
          type = lib.types.str;
          description = "The primary account, whose directories are kept.";
        };

        directories = lib.mkOption {
          type = lib.types.listOf (lib.types.either lib.types.str (lib.types.attrsOf lib.types.anything));
          default = [ ];
          description = "System directories to keep, as items of the upstream `preservation.preserveAt.<path>.directories`.";
        };

        userDirectories = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Directories of the primary account to keep, as absolute paths in its home directory, such as the ones below the XDG base directories of the base unit `paths`.";
        };
      };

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
                ${cfg.account} = {
                  # Upstream joins these to the home directory.
                  directories = map (lib.removePrefix "${home}/") (
                    homeDirectories
                    ++ cfg.userDirectories
                    ++ [
                      paths.repository
                      paths.workspaceRoot
                      paths.mediaDirectory
                    ]
                  );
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
    };
}
