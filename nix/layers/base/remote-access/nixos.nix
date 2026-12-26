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
        # Computed from the services, so that their state is kept whoever turns
        # them on. A definition rather than the default, so that a second
        # definition stops the evaluation.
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
