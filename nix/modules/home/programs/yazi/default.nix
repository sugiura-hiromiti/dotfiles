{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "yazi";
  description = "Yazi";
  options.package = lib.mkOption {
    type = lib.types.package;
    default = config.programs.yazi.package;
    defaultText = lib.literalExpression "config.programs.yazi.package";
    readOnly = true;
    description = "The installed Yazi package.";
  };
  implementation.programs.yazi = {
    enable = true;
    enableNushellIntegration = true;
    plugins = with pkgs.yaziPlugins; {
      inherit git;
      inherit chmod;
      inherit yatline;
    };
    settings = builtins.fromTOML (builtins.readFile ./config/yazi.toml);
    keymap = builtins.fromTOML (builtins.readFile ./config/keymap.toml);
    initLua = ./config/init.lua;
  };
}
