# Nushell, the login shell, with its configuration (`config/`) and the session
# variables of the shell.
{
  layers.programs.nushell.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.programs.nushell;
    in
    {
      options.dotfiles.programs.nushell.systemTargetKind = lib.mkOption {
        type = lib.types.nullOr (
          lib.types.enum [
            "nixos"
            "darwin"
          ]
        );
        description = ''
          The system configuration of the Host that holds the Home: "nixos",
          "darwin", or null for a Home on its own. Until the Hosts move, the
          Home assembly writes it.
        '';
      };

      config = lib.mkIf cfg.active {
        home = {
          shell.enableNushellIntegration = lib.mkDefault true;
          # TODO: nushellの責務だけではないので新たにfeatureが必要か？
          sessionVariables = {
            # Keep long-lived sessions valid against /etc/shells after NixOS upgrades.
            SHELL = lib.mkDefault (
              if cfg.systemTargetKind == "nixos" then
                "/run/current-system/sw/bin/nu"
              else
                "${pkgs.nushell}/bin/nu"
            );
            CLAP_PATH = lib.mkDefault "${config.home.homeDirectory}/.nix-profile/lib/clap";
            DOTFILES_REPOSITORY = lib.mkDefault config.dotfiles.base.paths.repository;
          };
          file = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
            "nushell_appsupport_config" = {
              target = "Library/Application Support/nushell/config.nu";
              source = ./config/config.nu;
            };
          };
        };

        programs = {
          nushell = {
            enable = lib.mkDefault true;
            loadSessionVariables = true;

            settings = {
              filesize = {
                unit = "binary";
              };
              error_style = "nested";
              # NOTE: エラーデータをパイプして扱いたい場合はcompleteコマンドも使える
              display_errors = {
                exit_code = true;
                termination_signal = true;
              };
              use_kitty_protocol = true;
              show_banner = false;
              history = {
                file_format = "sqlite";
              };
              completions = {
                algorithm = "fuzzy";
              };
              footer_mode = "always";
            };
            extraConfig = lib.mkMerge [
              # Home Managerのdirenv hook(mkAfter)より後ろに置く
              (lib.mkOrder 2000 ''
                # devshellの小文字`shell`(stdenvのbash)は、nushellでは`SHELL`と同じ変数として
                # 扱われ、direnv hookの後に子プロセスへSHELL=bashが渡る。毎プロンプト戻す
                $env.config.hooks.pre_prompt = (
                  $env.config.hooks.pre_prompt? | default [] | append {||
                    $env.SHELL = ${builtins.toJSON config.home.sessionVariables.SHELL}
                  }
                )
              '')
            ];
            configFile.source = ./config/config.nu;
          };
        };
      };
    };
}
