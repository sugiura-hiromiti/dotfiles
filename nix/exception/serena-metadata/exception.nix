# serena の package の `pname` を、Python の配布物の名前に合わせる。
# nixpkgs が、application でも、この 2 つを比べるようになったため。
{
  exception.serena-metadata = {
    reason = "nixpkgs 08188e72 checks the metadata of Python applications too (`pythonMetadataCheckPhase`), and the package of serena, from the input mcp-servers-nix, fails it: its `pname` is `serena`, and its distribution is `serena-agent`. Without it, no Home on Linux that has the Program mcp would build. Remove this exception when the package builds without it.";
    reviewBy = "20270131";
  };
}
