# GUI の session で使う browser。session の始めに起動する。
{ config, lib, ... }:
{
  programs.niri.settings._children = [
    {
      spawn-at-startup = [
        "sh"
        "-lc"
        (lib.escapeShellArg (lib.getExe config.programs.glide.package))
      ];
    }
  ];
}
