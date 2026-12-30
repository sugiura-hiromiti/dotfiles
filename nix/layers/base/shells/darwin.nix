{
  layers.base.shells.darwin =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.base.shells;
    in
    {
      options.dotfiles.base.shells.enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "login shell を入れるかどうか。";
      };

      config = lib.mkIf cfg.enable {
        environment = {
          shells = [
            pkgs.nushell
          ];

          systemPackages = [
            pkgs.nushell
          ];
        };
      };
    };
}
