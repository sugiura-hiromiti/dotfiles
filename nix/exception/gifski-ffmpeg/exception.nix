# Program の gifski を、まだ release されていない版にする。
# 1.34.0 は、ffmpeg の binding が古く、nixpkgs の今の compiler で
# compile できないため。
{
  exception.gifski-ffmpeg = {
    reason = "gifski 1.34.0 of nixpkgs does not compile with the compilers of nixpkgs 08188e72 (clang 23, Rust 1.100), because its bindings of ffmpeg are old, and with it no Home that has gifski would build. The exception takes the revision of https://github.com/NixOS/nixpkgs/pull/607770, which is not merged. Remove it when nixpkgs has a gifski that builds.";
    reviewBy = "20270131";
  };
}
