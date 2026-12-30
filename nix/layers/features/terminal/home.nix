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
      # 読まれるのは、Feature が効き、`selected` が null でない間だけ。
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
          description = "この Feature が効いている間は `provider`、そうでなければ null。";
        };
        role = {
          tiled = role;
          floating = role;
        };
      };

      config.dotfiles = {
        features.terminal = {
          selected = if cfg.active then cfg.provider else null;
          role = {
            tiled.appId = "dotfiles.terminal.tiled";
            floating = { inherit (provider) appId; };
          };
          requests = {
            ${cfg.provider} = "dotfiles.features.terminal.provider で選んでいる";
            terminal-exec = lib.mkIf pkgs.stdenv.hostPlatform.isLinux "Terminal=true の desktop entry を、dotfiles.features.terminal.provider の中で開く";
          };
        };

        programs.terminal-exec.desktopIds = lib.mkIf pkgs.stdenv.hostPlatform.isLinux [
          provider.desktopId
        ];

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
    };
}
