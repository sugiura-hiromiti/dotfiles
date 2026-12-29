# fastmcp のテストのうち、偶然で落ちるものを 1 つ飛ばす。MCP server の
# mcp-nixos が、fastmcp に依存するため。
{
  exception.fastmcp-session-id = {
    reason = "One test of fastmcp 3.4.7, `test_stateless_proxy`, fails by chance, now and then in the CI: its server tells two sessions apart by `id()`, an address in memory, and Python may give the address of the first session to the second. Without fastmcp, the MCP server mcp-nixos does not build, and with it no Home that has the Program mcp. The test of fastmcp 4.0.10 uses the id of the session instead, that of 3.4.18 does not. Remove this exception when nixpkgs has a version that does.";
    reviewBy = "20270331";
  };
}
