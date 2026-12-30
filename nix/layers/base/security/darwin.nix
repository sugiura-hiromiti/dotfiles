{
  layers.base.security.darwin =
    {
      config,
      lib,
      ...
    }:
    let
      cfg = config.dotfiles.base.security;
    in
    {
      options.dotfiles.base.security.enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "sudo の認証に、Touch ID と Apple Watch も使うかどうか。";
      };

      config = lib.mkIf cfg.enable {
        security.pam.services.sudo_local = {
          enable = lib.mkDefault true;
          touchIdAuth = lib.mkDefault true;
          watchIdAuth = lib.mkDefault true;
        };
      };
    };
}
