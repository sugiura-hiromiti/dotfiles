# fastmcp のテストを 1 つ飛ばす。MCP server の mcp-nixos が、
# fastmcp に依存するため。
{
  exception.fastmcp-test = {
    reason = "One test of fastmcp 3.4.7, `test_storage_data_structure`, fails in nixpkgs 08188e72 (https://github.com/NixOS/nixpkgs/issues/607352): it does not expect the field `issuer`, which the stored client has now. The other 5787 pass. Without fastmcp, the MCP server mcp-nixos does not build, and with it no Home that has the Program mcp. Remove this exception when the package builds without it.";
    reviewBy = "20270131";
  };
}
