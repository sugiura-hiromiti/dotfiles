{
  layers.base.logging.nixos = {
    services = {
      journald = {
        settings = {
          Journal = {
            Storage = "volatile";
          };
        };
      };
    };
  };
}
