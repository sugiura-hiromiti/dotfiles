# text の greeter の tuigreet。greetd が動かす。
{
  config,
  lib,
  pkgs,
  ...
}:
{
  environment.systemPackages = [ pkgs.tuigreet ];
  services.greetd = {
    enable = true;
    useTextGreeter = true;
    settings.default_session.command = lib.escapeShellArgs [
      (lib.getExe pkgs.tuigreet)
      "--remember"
      "--cmd"
      (lib.getExe' config.programs.niri.package "niri-session")
    ];
  };
}
