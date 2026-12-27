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
          description = "The host name of the system on the network.";
        };

        state.directories = lib.mkOption {
          type = lib.types.listOf (lib.types.either lib.types.str (lib.types.attrsOf lib.types.anything));
          readOnly = true;
          description = "The connections of NetworkManager, while it is on, to keep across boots, as items of the upstream `preservation.preserveAt.<path>.directories`. The base unit preservation reads it.";
        };
      };

      config = {
        # service から求めるので、誰が有効にしても、その state が残る。
        # 既定値ではなく定義にして、2 つ目の定義があれば評価が
        # 止まるようにする。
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
