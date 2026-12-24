# The values that tell the configurations apart (docs/flake-modules.md 3).
# `runtime` holds the runtime contexts: each theme and each session that a
# configuration may have, with what it adds to the configuration, and the
# ones that a Host has when it names none.
{
  layers.base.identity.values.runtime = {
    defaults = {
      theme = "light";
      session = "gui";
    };

    themes = {
      light = {
        theme = "light";
      };

      dark = {
        theme = "dark";
      };
    };

    sessions = {
      gui = {
        session = "gui";
      };

      tty = {
        session = "tty";
      };
    };
  };
}
