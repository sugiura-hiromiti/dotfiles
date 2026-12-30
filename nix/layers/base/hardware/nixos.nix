{
  layers.base.hardware.nixos =
    {
      config,
      lib,
      ...
    }:
    let
      cfg = config.dotfiles.base.hardware;
    in
    {
      options.dotfiles.base.hardware = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Bluetooth と電源の service を設定するかどうか。";
        };

        report = lib.mkOption {
          type = lib.types.nullOr lib.types.path;
          default = null;
          description = "nixos-facter が作った、機器の報告。NixOS は、機器に要る設定をここから決める。null なら使わない。";
        };

        qemuGuest.enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "QEMU の guest agent を動かすかどうか。QEMU の仮想機械である deployment で使う。";
        };

        state.directories = lib.mkOption {
          type = lib.types.listOf (lib.types.either lib.types.str (lib.types.attrsOf lib.types.anything));
          readOnly = true;
          description = "起動をまたいで残す、Bluetooth と power-profiles-daemon の directory。上流の `preservation.preserveAt.<path>.directories` の項目として、base の単位 `preservation` が読む。";
        };
      };

      config = lib.mkMerge [
        {
          # service から求めるので、誰が有効にしても、その state が残る。
          dotfiles.base.hardware.state.directories =
            lib.optionals config.hardware.bluetooth.enable [ "/var/lib/bluetooth" ]
            ++ lib.optionals config.services.power-profiles-daemon.enable [ "/var/lib/power-profiles-daemon" ];
        }

        {
          hardware.facter.reportPath = cfg.report;
        }

        (lib.mkIf cfg.enable {
          hardware.bluetooth.enable = lib.mkDefault true;

          services = {
            upower.enable = lib.mkDefault true;
            power-profiles-daemon.enable = lib.mkDefault true;
            xserver.enable = lib.mkDefault false;
          };
        })

        (lib.mkIf cfg.qemuGuest.enable {
          services.qemuGuest.enable = true;
        })
      ];
    };
}
