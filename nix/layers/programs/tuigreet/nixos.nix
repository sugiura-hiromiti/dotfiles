# text の greeter の tuigreet。greetd が動かす。
{
  layers.programs.tuigreet.nixos =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.programs.tuigreet;
    in
    {
      options.dotfiles.programs.tuigreet.sessionCommand = lib.mkOption {
        type = lib.types.str;
        description = "login の後に、session を起動する command。";
      };

      config = {
        environment.systemPackages = [ pkgs.tuigreet ];
        services.greetd = {
          enable = true;
          useTextGreeter = true;
          settings.default_session.command = lib.escapeShellArgs [
            (lib.getExe pkgs.tuigreet)
            "--remember"
            "--cmd"
            cfg.sessionCommand
          ];
        };
      };
    };
}
