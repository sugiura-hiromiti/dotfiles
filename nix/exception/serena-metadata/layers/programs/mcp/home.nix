{ mcp-servers-nix, ... }:
{
  layers.programs.mcp.home =
    { pkgs, ... }:
    {
      mcp-servers.programs.serena.package =
        (import mcp-servers-nix { inherit pkgs; }).serena.overridePythonAttrs
          { pname = "serena-agent"; };
    };
}
