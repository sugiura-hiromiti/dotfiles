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
          description = "display manager に出る、session の名前。";
        };
        command = lib.mkOption {
          type = lib.types.str;
          default = lib.getExe' config.programs.niri.package "niri-session";
          defaultText = lib.literalExpression ''lib.getExe' config.programs.niri.package "niri-session"'';
          readOnly = true;
          description = "session を起動する command。";
        };
      };

      config = {
        programs.niri = {
          enable = true;
          useNautilus = false;
        };
      };
    };
}
