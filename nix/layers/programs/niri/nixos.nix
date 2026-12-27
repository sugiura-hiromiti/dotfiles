# greeter が起動する、niri の session。
{
  layers.programs.niri.nixos =
    { config, lib, ... }:
    {
      # greeter が session を起動するのに要るもの。
      options.dotfiles.programs.niri.session = {
        desktopName = lib.mkOption {
          type = lib.types.str;
          default = "niri";
          readOnly = true;
          description = "Name of the session's entry in the display manager.";
        };
        command = lib.mkOption {
          type = lib.types.str;
          default = lib.getExe' config.programs.niri.package "niri-session";
          defaultText = lib.literalExpression ''lib.getExe' config.programs.niri.package "niri-session"'';
          readOnly = true;
          description = "Command that starts the session.";
        };
      };

      config = lib.mkIf config.dotfiles.programs.niri.active {
        programs.niri = {
          enable = true;
          useNautilus = false;
        };
      };
    };
}
