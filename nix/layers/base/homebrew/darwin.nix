# Homebrew で入れるもの。app が Homebrew にある Program が、その cask と
# tap を足す。何か 1 つでも挙がっている間は、nix-darwin が Homebrew を
# 管理する。
{
  layers.base.homebrew.darwin =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.base.homebrew;
    in
    {
      options.dotfiles.base.homebrew = {
        brews = lib.mkOption {
          type = lib.types.listOf lib.types.anything;
          default = [ ];
          description = "Homebrew formulae to install.";
        };

        casks = lib.mkOption {
          type = lib.types.listOf lib.types.anything;
          default = [ ];
          description = "Homebrew casks to install.";
        };

        taps = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Homebrew taps to configure.";
        };

        masApps = lib.mkOption {
          type = lib.types.attrsOf lib.types.int;
          default = { };
          description = "Mac App Store applications to install.";
        };
      };

      config = lib.mkIf (cfg.brews != [ ] || cfg.casks != [ ] || cfg.taps != [ ] || cfg.masApps != { }) {
        homebrew = {
          enable = lib.mkDefault true;

          onActivation = {
            autoUpdate = lib.mkDefault true;
            upgrade = lib.mkDefault true;
            cleanup = lib.mkDefault "zap";
          };

          inherit (cfg)
            brews
            casks
            taps
            masApps
            ;
        };
      };
    };
}
