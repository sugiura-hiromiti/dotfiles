{
  exception.fastmcp-session-id = {
    reason = "fastmcp 3.4.7 のテスト `test_stateless_proxy` が、CI で時々落ちる。2 つの session を `id()`（memory の address）で見分けるので、Python が、2 つ目に 1 つ目の address を使い回すと落ちる。fastmcp がないと、MCP server の mcp-nixos も、Program の mcp を使う Home も build できない。4.0.10 のテストは、session の ID で見分ける（3.4.18 は、まだ `id()`）。nixpkgs がそういう版になったら、この exception を消す。";
    reviewBy = "20270331";
  };
}
