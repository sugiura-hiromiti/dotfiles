{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
  cfg = config.dotfiles.programs.nvim;
in
mkProgram {
  inherit config;
  name = "nvim";
  description = "the repository-managed Neovim configuration";

  options.package = lib.mkOption {
    type = lib.types.package;
    default = pkgs.neovim;
    defaultText = lib.literalExpression "pkgs.neovim";
    description = "The Neovim package to install.";
  };

  implementation = {
    home.packages = [ cfg.package ];

    xdg.configFile = {
      "nvim/init.lua".source = ./config/init.lua;
      "nvim/lua" = {
        source = ./config/lua;
        recursive = true;
      };
      "nvim/after" = {
        source = ./config/after;
        recursive = true;
      };
    };
  };
}
