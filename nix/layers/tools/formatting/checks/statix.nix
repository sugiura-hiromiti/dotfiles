# どの Nix の file にも、statix が警告するものがないこと。
{ source }:
{
  layers.tools.formatting.checks.statix =
    pkgs:
    pkgs.runCommandLocal "statix-check"
      {
        nativeBuildInputs = [ pkgs.statix ];
        src = source;
      }
      ''
        cd "$src"
        statix check .
        touch "$out"
      '';
}
