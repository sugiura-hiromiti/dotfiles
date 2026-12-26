# The Home part of dtm: REAPER, the DAW, Geonkick and the plugins, each a
# Program, and, on Linux, PipeWire's JACK for REAPER and the user.
{
  layers.features.dtm.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.features.dtm;
      inherit (pkgs.stdenv.hostPlatform) isLinux isx86_64;
      # The plugins, each a Program, and whether dtm requests it on this platform.
      plugins = {
        dexed = true;
        synthv1 = isLinux;
        lsp-plugins = isLinux;
        calf = isLinux;
        helm = isLinux;
        cardinal = isLinux;
        surge-xt = isLinux && isx86_64;
        vital = isLinux && isx86_64;
        bristol = isLinux && isx86_64;
      };
    in
    {
      options.dotfiles.features.dtm.geonkick.enable = lib.mkOption {
        type = lib.types.bool;
        default = pkgs.stdenv.hostPlatform.isLinux;
        defaultText = lib.literalExpression "pkgs.stdenv.hostPlatform.isLinux";
        description = "Whether to install Geonkick with the repository-managed configuration.";
      };

      config = lib.mkMerge [
        {
          dotfiles.features.dtm.requests =
            lib.mapAttrs (_: requested: lib.mkIf requested "it is one of the plugins of dtm") plugins
            // {
              reaper = "REAPER is the DAW of dtm";
              geonkick = lib.mkIf cfg.geonkick.enable "dotfiles.features.dtm.geonkick.enable selects it";
            };
        }

        (lib.mkIf cfg.active {
          dotfiles = {
            base.audio.jack.enable = lib.mkDefault (isLinux && cfg.jack.enable);
            programs.reaper.packages = lib.mkIf (isLinux && cfg.jack.enable) [ pkgs.pipewire.jack ];
          };
        })
      ];
    };
}
