{
  layers.base.networking.nixos =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.base.networking;
    in
    {
      options.dotfiles.base.networking = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Whether to configure baseline host networking.";
        };

        hostName = lib.mkOption {
          type = lib.types.str;
          default = "nixos";
          description = "The host name of the system on the network. Until the Hosts move, the old assembly writes the Host's.";
        };

        state.directories = lib.mkOption {
          type = lib.types.listOf (lib.types.either lib.types.str (lib.types.attrsOf lib.types.anything));
          readOnly = true;
          description = "The connections of NetworkManager, while it is on, to keep across boots, as items of the upstream `preservation.preserveAt.<path>.directories`. The base unit preservation reads it.";
        };
      };

      config = {
        # Computed from the service, so that its state is kept whoever turns it
        # on. A definition rather than the default, so that a second definition
        # stops the evaluation.
        dotfiles.base.networking.state.directories = lib.optionals config.networking.networkmanager.enable [
          "/etc/NetworkManager/system-connections"
        ];

        networking = lib.mkIf cfg.enable {
          hostName = lib.mkDefault cfg.hostName;

          networkmanager = {
            enable = lib.mkDefault true;
          };
          dhcpcd = {
            enable = lib.mkDefault false;
          };

          firewall.allowedTCPPorts = [ 22 ];
        };
      };
    };
}
