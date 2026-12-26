# The values that tell the configurations apart (docs/flake-modules.md 3).
# `runtime` holds the themes and the sessions that a configuration may have,
# and the ones that a Host has when it names none.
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
