{
  layers.features.desktop-integration.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.features.desktop-integration;
    in
    {
      options.dotfiles.features.desktop-integration.orgProtocol.enable = lib.mkOption {
        type = lib.types.bool;
        default = pkgs.stdenv.hostPlatform.isLinux;
        defaultText = lib.literalExpression "pkgs.stdenv.hostPlatform.isLinux";
        description = ''
          `org-protocol` の URL を、emacsclient で開けるようにするかどうか。既定の app に
          するのは、Feature の file-associations。XDG の desktop entry を使うので、
          Darwin では使えない。
        '';
      };

      config = lib.mkMerge [
        {
          dotfiles.features.desktop-integration.requests.emacs =
            lib.mkIf cfg.orgProtocol.enable "dotfiles.features.desktop-integration.orgProtocol.enable が、org-protocol の URL を emacsclient で開く";
        }

        (lib.mkIf cfg.orgProtocol.enable {
          dotfiles.programs.emacs.orgProtocol.enable = lib.mkDefault true;
        })
      ];
    };
}
