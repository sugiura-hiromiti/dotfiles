# The Org Protocol of desktop-integration: emacsclient opens org-protocol URLs.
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
          Whether to open org-protocol URLs with emacsclient. This requests Emacs,
          and dotfiles.features.file-associations makes the entry the default for
          org-protocol URLs. Darwin does not support it, because the entry is an
          XDG desktop entry.
        '';
      };

      config = lib.mkMerge [
        {
          dotfiles.features.desktop-integration.requests.emacs =
            lib.mkIf cfg.orgProtocol.enable "dotfiles.features.desktop-integration.orgProtocol.enable opens org-protocol URLs with emacsclient";
        }

        (lib.mkIf (cfg.active && cfg.orgProtocol.enable) {
          dotfiles.programs.emacs.orgProtocol.enable = lib.mkDefault true;
        })
      ];
    };
}
