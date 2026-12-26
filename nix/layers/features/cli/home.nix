# The Feature cli: the command-line Programs. It requests each of them, unless
# its switch in `programs` is false.
{
  layers.features.cli.home =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.features.cli;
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
        "yazi"
        "zoxide"
      ];
    in
    {
      options.dotfiles.features.cli.programs = lib.genAttrs programs (
        name:
        lib.mkOption {
          type = lib.types.bool;
          default = true;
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
