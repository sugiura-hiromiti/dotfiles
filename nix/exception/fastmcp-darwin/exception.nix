{
  reason = "fastmcp 3.4.18 のテストが、Mac で落ちる。`test_rejects_unlisted_host_or_origin_for_open_session` は、いつも落ちる（https://github.com/PrefectHQ/fastmcp/issues/8154）。`test_stateless_proxy` は、2 つの session を `id()`（memory の address）で見分けるので、Python が address を使い回すと落ちる。Linux では、nixpkgs が build したものをそのまま使うので、外さなくてよい。fastmcp がないと、MCP server の mcp-nixos も、Program の mcp を使う Home も build できない。nixpkgs の fastmcp が 4 になったら、この exception を消す。";
  reviewBy = 20270131;
}
