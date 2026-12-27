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
          description = "Whether to configure baseline SSH and Tailscale services.";
        };

        state = {
          directories = lib.mkOption {
            type = lib.types.listOf (lib.types.either lib.types.str (lib.types.attrsOf lib.types.anything));
            readOnly = true;
            description = "The state of Tailscale, while it is on, to keep across boots, as items of the upstream `preservation.preserveAt.<path>.directories`. The base unit preservation reads it.";
          };

          files = lib.mkOption {
            type = lib.types.listOf (lib.types.either lib.types.str (lib.types.attrsOf lib.types.anything));
            readOnly = true;
            description = "The host keys of SSH, while it is on, to keep across boots, as items of the upstream `preservation.preserveAt.<path>.files`. The base unit preservation reads it.";
          };
        };
      };

      config = {
        # service から求めるので、誰が有効にしても、その state が残る。
        # 既定値ではなく定義にして、2 つ目の定義があれば評価が
        # 止まるようにする。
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
