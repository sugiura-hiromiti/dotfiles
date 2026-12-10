{ config, lib, ... }:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) implementFeature;
  cfg = config.dotfiles.features.cli;
  cliPrograms = [
    # NOTE: こいつらはnoctaliaの依存だった気がする
    "translate-shell"
    "aria2"
    "bottom"
    "carapace"
    "cargo"
    "direnv"
    "emacs"
    # NOTE: nushellでは使ってないので消すか？
    "eza"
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
    "ssh"
    "starship"
    "yazi"
    "zoxide"
  ];
in
implementFeature {
  inherit config;
  name = "cli";
  imports = [ ../../shared/features/cli.nix ];

  options.dotfiles.features.cli.programs = lib.genAttrs cliPrograms (
    name:
    lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether cli requests ${name}.";
    }
  );

  implementation.dotfiles.programs = lib.genAttrs cliPrograms (name: {
    requestedBy.cli =
      lib.mkIf cfg.programs.${name}
        "set dotfiles.features.cli.programs.${name} = false to drop it from cli";
  });
}
