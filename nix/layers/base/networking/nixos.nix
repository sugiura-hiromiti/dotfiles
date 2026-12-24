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
      };

      config = lib.mkIf cfg.enable {
        networking = {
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
