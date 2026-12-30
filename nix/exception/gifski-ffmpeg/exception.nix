{
  exception.gifski-ffmpeg = {
    reason = "nixpkgs 08188e72 の gifski 1.34.0 は、ffmpeg の binding が古く、同じ nixpkgs の compiler（clang 23・Rust 1.100）で compile できないので、gifski を使う Home が build できない。代わりに、まだ merge されていない https://github.com/NixOS/nixpkgs/pull/607770 の revision を使う。nixpkgs の gifski が build できるようになったら、この exception を消す。";
    reviewBy = "20270131";
  };
}
