# 構成を見分ける値（`nix/loader/default.nix` の 3）。`runtime` は、
# 構成が取れる theme と session と、Host が何も挙げないときの theme と
# session を持つ。
{
  layers.base.identity.values.runtime = {
    themes = [
      "light"
      "dark"
    ];
    sessions = [
      "gui"
      "tty"
    ];
    defaults = {
      theme = "light";
      session = "gui";
    };
  };
}
