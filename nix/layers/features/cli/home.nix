# The Feature cli: the command-line Programs. It requests each of them, unless
# its switch in `programs` is false, as it is by default on a platform that
# the Program does not run on.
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
      # The Programs that run on some platforms only, each with whether this
      # is one of them.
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
