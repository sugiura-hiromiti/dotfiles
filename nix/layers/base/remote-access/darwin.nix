{
  layers.base.remote-access.darwin =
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
          tailscale.enable = lib.mkDefault true;
          openssh.enable = lib.mkDefault true;
        };
      };
    };
}
