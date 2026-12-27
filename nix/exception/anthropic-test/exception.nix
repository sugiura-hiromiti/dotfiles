# macOS で、Python の package anthropic のテストを 1 つ飛ばす。MCP server の
# mcp-nixos が、fastmcp を通して anthropic に依存するため。
{
  exception.anthropic-test = {
    reason = "On Darwin, one test of the Python package anthropic 2.10.0, `test_aiohttp_refused_connection_is_not_a_timeout`, fails in nixpkgs 08188e72: there, the connection times out instead of being refused. Without anthropic, fastmcp and the MCP server mcp-nixos do not build, and with them no Home on Darwin that has the Program mcp. nixpkgs leaves the test out since https://github.com/NixOS/nixpkgs/pull/607860, which nixos-unstable does not have yet. Remove this exception when it does.";
    reviewBy = "20270131";
  };
}
