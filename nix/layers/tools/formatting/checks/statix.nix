# No Nix file has what statix warns of.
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
