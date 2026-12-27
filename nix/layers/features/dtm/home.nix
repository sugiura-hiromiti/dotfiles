# dtm の Home の部分。DAW の REAPER と、Geonkick と、plugin を要求する。
# それぞれが 1 つの Program。Linux では、REAPER と利用者のために、
# PipeWire の JACK も使えるようにする。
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
      # plugin と、この platform で dtm がそれを要求するかどうか。
      # それぞれが 1 つの Program。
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
