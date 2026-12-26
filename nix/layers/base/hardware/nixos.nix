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

        qemuGuest.enable = lib.mkEnableOption "the guest agent of QEMU, for a deployment that is a virtual machine of QEMU";

        state.directories = lib.mkOption {
          type = lib.types.listOf (lib.types.either lib.types.str (lib.types.attrsOf lib.types.anything));
          readOnly = true;
          description = "The state of Bluetooth and of power-profiles-daemon, while each is on, to keep across boots, as items of the upstream `preservation.preserveAt.<path>.directories`. The base unit preservation reads it.";
        };
      };

      config = lib.mkMerge [
        {
          # Computed from the services, so that their state is kept whoever turns
          # them on. A definition rather than the default, so that a second
          # definition stops the evaluation.
          dotfiles.base.hardware.state.directories =
            lib.optionals config.hardware.bluetooth.enable [ "/var/lib/bluetooth" ]
            ++ lib.optionals config.services.power-profiles-daemon.enable [ "/var/lib/power-profiles-daemon" ];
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
