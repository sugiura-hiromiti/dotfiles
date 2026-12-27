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
          description = "Whether to configure baseline hardware and power services.";
        };

        report = lib.mkOption {
          type = lib.types.nullOr lib.types.path;
          default = null;
          description = "The report that nixos-facter made of the machine, from which NixOS takes what its hardware needs. Null leaves NixOS without one.";
        };

        qemuGuest.enable = lib.mkEnableOption "the guest agent of QEMU, for a deployment that is a virtual machine of QEMU";

        state.directories = lib.mkOption {
          type = lib.types.listOf (lib.types.either lib.types.str (lib.types.attrsOf lib.types.anything));
          readOnly = true;
          description = "The state of Bluetooth and of power-profiles-daemon, while each is on, to keep across boots, as items of the upstream `preservation.preserveAt.<path>.directories`. The base unit preservation reads it.";
        };
      };

      config = lib.mkMerge [
        {
          # service から求めるので、誰が有効にしても、その state が残る。
          # 既定値ではなく定義にして、2 つ目の定義があれば評価が
          # 止まるようにする。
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
