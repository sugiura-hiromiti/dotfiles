{
  config,
  lib,
  pkgs,
  systemTargetKind,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "nushell";
  description = "Nushell";

  options = {
  };

  implementation = {
    home = {
      shell.enableNushellIntegration = lib.mkDefault true;
      sessionVariables = {
        CLAP_PATH = lib.mkDefault "~/.nix-profile/lib/clap";
        # Keep long-lived sessions valid against /etc/shells after NixOS upgrades.
        SHELL = lib.mkDefault (
          if systemTargetKind == "nixos" then "/run/current-system/sw/bin/nu" else "${pkgs.nushell}/bin/nu"
        );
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
        # TODO: sessionVariablesに寄せる。nushellの責務だけではないので新たにfeatureが必要か？
        environmentVariables = {
          CLAP_PATH = lib.mkDefault "~/.nix-profile/lib/clap";
          DOTFILES_REPOSITORY = lib.mkDefault config.dotfiles.paths.repository;
          DOTFILES_WALLPAPER_DIR = lib.mkDefault config.dotfiles.paths.wallpaperDirectory;
          WALLPAPER_DIR = lib.mkDefault config.dotfiles.paths.wallpaperDirectory;
        }
        // lib.optionalAttrs (config.home.sessionVariables ? EDITOR) {
          EDITOR = lib.mkDefault config.home.sessionVariables.EDITOR;
        }
        // lib.optionalAttrs (config.home.sessionVariables ? VISUAL) {
          VISUAL = lib.mkDefault config.home.sessionVariables.VISUAL;
        };
        settings = {
          completions = {
            case_sensitive = false;
            quick = true;
            partial = true;
            algorithm = "fuzzy";
            external = {
              enable = true;
              max_results = 200;
            };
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
}
