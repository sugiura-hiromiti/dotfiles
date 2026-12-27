# Feature の cli。command line の Program の集まり。`programs` にある
# スイッチが false でない限り、それぞれを要求する。その Program が動かない
# platform では、スイッチの既定は false。
{
  layers.features.cli.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.features.cli;
      # 一部の platform でしか動かない Program と、それがこの platform で
      # 動くかどうか。
      available = {
        wl-clipboard-rs = pkgs.stdenv.hostPlatform.isLinux;
      };
      programs = [
        "bat"
        "bottom"
        "cargo"
        "direnv"
        "emacs"
        "fd"
        "fzf"
        "gh"
        "git"
        "jujutsu"
        "nh"
        "nix-index-database"
        "nushell"
        "nvim"
        "ripgrep"
        "rm-improved"
        "sd"
        "ssh"
        "starship"
        "tokei"
        "wl-clipboard-rs"
        "yazi"
        "zoxide"
      ];
    in
    {
      options.dotfiles.features.cli.programs = lib.genAttrs programs (
        name:
        lib.mkOption {
          type = lib.types.bool;
          default = available.${name} or true;
          description = "Whether cli requests ${name}.";
        }
      );

      config.dotfiles.features.cli.requests = lib.genAttrs programs (
        name:
        lib.mkIf cfg.programs.${name}
          "set dotfiles.features.cli.programs.${name} = false to drop it from cli"
      );
    };
}
