{
  exception.anthropic-test = {
    reason = "nixpkgs 08188e72 の Darwin では、Python の package anthropic 2.10.0 のテスト `test_aiohttp_refused_connection_is_not_a_timeout` が落ちる（接続が、拒否されずに時間切れになる）。anthropic がないと、fastmcp も、MCP server の mcp-nixos も build できず、Program の mcp を使う Darwin の Home が build できない。nixpkgs は https://github.com/NixOS/nixpkgs/pull/607860 でこのテストを外したが、nixos-unstable にはまだない。入ったら、この exception を消す。";
    reviewBy = "20270131";
  };
}
