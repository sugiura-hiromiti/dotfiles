{ pkgs, mcp-servers-nix, ... }:
{
  mcp-servers.programs.serena.package =
    (import mcp-servers-nix { inherit pkgs; }).serena.overridePythonAttrs
      { pname = "serena-agent"; };
}
