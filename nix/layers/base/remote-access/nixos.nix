{
  layers.base.remote-access.nixos =
    {
      config,
      lib,
      ...
    }:
    let
      cfg = config.dotfiles.base.remote-access;
    in
    {
      options.dotfiles.base.remote-access = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "SSH と Tailscale を設定するかどうか。";
        };

        state = {
          directories = lib.mkOption {
            type = lib.types.listOf (lib.types.either lib.types.str (lib.types.attrsOf lib.types.anything));
            readOnly = true;
            description = "起動をまたいで残す、Tailscale の directory。上流の `preservation.preserveAt.<path>.directories` の項目として、base の単位 `preservation` が読む。";
          };

          files = lib.mkOption {
            type = lib.types.listOf (lib.types.either lib.types.str (lib.types.attrsOf lib.types.anything));
            readOnly = true;
            description = "起動をまたいで残す、SSH の host key。上流の `preservation.preserveAt.<path>.files` の項目として、base の単位 `preservation` が読む。";
          };
        };
      };

      config = {
        # service から求めるので、誰が有効にしても、その state が残る。
        dotfiles.base.remote-access.state = {
          directories = lib.optionals config.services.tailscale.enable [ "/var/lib/tailscale" ];
          files = lib.optionals config.services.openssh.enable (
            map (key: {
              file = key.path;
              how = "symlink";
              configureParent = true;
            }) config.services.openssh.hostKeys
          );
        };

        services = lib.mkIf cfg.enable {
          openssh = {
            enable = lib.mkDefault true;
            settings = {
              PasswordAuthentication = lib.mkDefault false;
              PermitRootLogin = lib.mkDefault "no";
              KbdInteractiveAuthentication = lib.mkDefault false;
            };
          };

          tailscale.enable = lib.mkDefault true;
        };
      };
    };
}
