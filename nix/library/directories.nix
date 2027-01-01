# home の中の、どの構成でも同じ場所。
{ lib, ... }:
rec {
  # home からの path。
  relative = rec {
    # このリポジトリ。
    repository = "dotfiles";
    downloads = "Downloads";
    # 画像や動画。
    media = "${downloads}/media";
    wallpapers = "${media}/wallpapers";
    screenshots = "${media}/screenshots";
    # 作業用の directory と、clone したリポジトリ。
    workspace = "${downloads}/awa";
    org = "${workspace}/org";
  };
  # home directory が `home` のときの、絶対 path。
  under = home: lib.mapAttrs (_: path: "${home}/${path}") relative;
}
