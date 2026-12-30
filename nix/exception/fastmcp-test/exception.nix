{
  exception.fastmcp-test = {
    reason = "nixpkgs 08188e72 では、fastmcp 3.4.7 のテスト `test_storage_data_structure` が落ちる（https://github.com/NixOS/nixpkgs/issues/607352）。保存した client に今はある欄 `issuer` を、見込んでいないため。ほかの 5787 個は通る。fastmcp がないと、MCP server の mcp-nixos も、Program の mcp を使う Home も build できない。この exception がなくても build できるようになったら消す。";
    reviewBy = "20270131";
  };
}
