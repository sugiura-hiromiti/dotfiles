# Program の mcp が持つ MCP server のうち、serena は、
# Darwin では有効にしない。
{
  exception.serena-darwin = {
    reason = "The package of serena, from the input mcp-servers-nix, does not build on Darwin, and with it no Home there would build. Remove this exception when the package builds there.";
    reviewBy = "20270331";
  };
}
