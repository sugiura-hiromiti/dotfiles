{
  layers.base.security.darwin = {
    security.pam.services.sudo_local = {
      touchIdAuth = true;
      watchIdAuth = true;
    };
  };
}
