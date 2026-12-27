# どの Nix の file にも、使われていないコードがないこと。
{ source }:
{
  layers.tools.formatting.checks.deadnix =
    pkgs:
    pkgs.runCommandLocal "deadnix-check"
      {
        nativeBuildInputs = [ pkgs.deadnix ];
        src = source;
      }
      ''
        cd "$src"
        deadnix --fail .
        touch "$out"
      '';
}
