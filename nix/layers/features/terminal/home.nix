# Feature の terminal。選ばれた terminal emulator を要求する。
# session は、起動時と Mod+T でそれを開き、floating の役割の window を
# 浮かせる。Linux では、Terminal=true の desktop entry も、terminal-exec を
# 通して、その中で開く。
{
  layers.features.terminal.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.features.terminal;
      # 選ばれた terminal の、Provider の表にある項目。読まれるのは、
      # この Feature が効いている間だけで、その間、`selected` は Provider を
      # 名指す。
      provider = config.dotfiles.base.providers.terminal.${cfg.selected};
      role = lib.mkOption {
        type = lib.types.submodule {
          options.appId = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
          };
        };
        readOnly = true;
      };
    in
    {
      options.dotfiles.features.terminal = {
        selected = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          readOnly = true;
          description = "Effective Terminal: provider while the Feature is active, otherwise null.";
        };
        role = {
          tiled = role;
          floating = role;
        };
      };

      config = lib.mkMerge [
        {
          dotfiles.features.terminal = {
            # この Feature が効いていない間は、未定義ではなく null にする。
            selected = if cfg.active then cfg.provider else null;
            requests = {
              ${cfg.provider} = "dotfiles.features.terminal.provider selects it";
              # GIO は、Yazi のもののような、Terminal=true の
              # desktop entry を、選ばれた terminal の中で開く。
              # text console には、そういう desktop entry がなく、
              # この Program も効かない。
              terminal-exec = lib.mkIf pkgs.stdenv.hostPlatform.isLinux "desktop entries with Terminal=true open in dotfiles.features.terminal.provider";
            };
          };
        }

        (lib.mkIf cfg.active {
          dotfiles = {
            programs.terminal-exec.desktopIds = lib.mkIf pkgs.stdenv.hostPlatform.isLinux [
              provider.desktopId
            ];
            features.terminal.role = {
              tiled.appId = "dotfiles.terminal.tiled";
              floating = { inherit (provider) appId; };
            };
            # session は、起動時と Mod+T で、tile した terminal を開き、
            # floating の役割の window を浮かせる。どの欄も既定値なので、
            # Host は、ほかを残したまま、1 つの欄を置き換えたり、
            # 1 つの項目を止めたりできる。
            base.session =
              let
                command = lib.mkDefault [
                  "sh"
                  "-lc"
                  (provider.mkCommand { inherit (cfg.role.tiled) appId; })
                ];
              in
              {
                startup.terminal = { inherit command; };
                binds.terminal = {
                  key = lib.mkDefault "Mod+T";
                  title = lib.mkDefault "Open a Terminal";
                  inherit command;
                };
                windowRules.terminal-floating = {
                  appId = lib.mkDefault cfg.role.floating.appId;
                  floating = lib.mkDefault true;
                  width = lib.mkDefault 0.8;
                  height = lib.mkDefault 0.6;
                };
              };
          };
        })
      ];
    };
}
