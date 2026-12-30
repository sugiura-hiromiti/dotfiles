# 構成が取れる theme と session。`defaults` は、Host が挙げないときのもの。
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
