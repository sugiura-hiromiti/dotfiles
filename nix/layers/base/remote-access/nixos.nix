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
      options.dotfiles.base.remote-access.enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether to configure baseline SSH and Tailscale services.";
      };

      config = lib.mkIf cfg.enable {
        services = {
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
