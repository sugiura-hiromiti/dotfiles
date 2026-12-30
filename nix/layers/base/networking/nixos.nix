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
          description = "network を設定するかどうか。";
        };

        hostName = lib.mkOption {
          type = lib.types.str;
          default = "nixos";
          description = "network での host name。";
        };

        state.directories = lib.mkOption {
          type = lib.types.listOf (lib.types.either lib.types.str (lib.types.attrsOf lib.types.anything));
          readOnly = true;
          description = "起動をまたいで残す、NetworkManager の接続の directory。上流の `preservation.preserveAt.<path>.directories` の項目として、base の単位 `preservation` が読む。";
        };
      };

      config = {
        # service から求めるので、誰が有効にしても、その state が残る。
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
