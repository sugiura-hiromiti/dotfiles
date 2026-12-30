# Rust の package manager の Cargo。入れるのは、設定だけ。
{
  layers.programs.cargo.home = {
    programs.cargo = {
      enable = true;
      package = null;
      settings.net.git-fetch-with-cli = true;
    };
  };
}
