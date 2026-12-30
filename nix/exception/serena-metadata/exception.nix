{
  exception.serena-metadata = {
    reason = "nixpkgs 08188e72 は、Python の application でも metadata を確かめる（`pythonMetadataCheckPhase`）。serena の package（input の mcp-servers-nix のもの）は、`pname` が `serena` で、配布物の名前が `serena-agent` なので落ち、Program の mcp を使う Linux の Home が build できない。この exception がなくても build できるようになったら消す。";
    reviewBy = "20270131";
  };
}
