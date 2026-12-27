# No Nix file has unused code.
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
