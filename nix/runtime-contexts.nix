{
  defaults = {
    theme = "light";
    session = "gui";
  };

  themes = {
    light = {
      theme = "light";
      profiles = [
        "theme-light"
      ];
    };

    dark = {
      theme = "dark";
      profiles = [
        "theme-dark"
      ];
    };
  };

  sessions = {
    gui = {
      session = "gui";
      profiles = [
        "desktop-integration"
        "session-gui"
      ];
    };

    tty = {
      session = "tty";
      profiles = [
        "session-tty"
      ];
    };
  };
}
