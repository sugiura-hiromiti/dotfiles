{
  layers.base.security.darwin =
    { lib, ... }:
    {
      security.pam.services.sudo_local = {
        touchIdAuth = lib.mkDefault true;
        watchIdAuth = lib.mkDefault true;
      };
    };
}
