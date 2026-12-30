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
      # plugin と、それをこの platform で要求するかどうか。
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
        description = "Geonkick を要求するかどうか。";
      };

      config.dotfiles = {
        features.dtm.requests =
          lib.mapAttrs (_: requested: lib.mkIf requested "dtm の plugin の 1 つ") plugins
          // {
            reaper = "dtm の DAW";
            geonkick = lib.mkIf cfg.geonkick.enable "dotfiles.features.dtm.geonkick.enable で選んでいる";
          };
        base.audio.jack.enable = lib.mkDefault (isLinux && cfg.jack.enable);
        programs.reaper.packages = lib.mkIf (isLinux && cfg.jack.enable) [ pkgs.pipewire.jack ];
      };
    };
}
