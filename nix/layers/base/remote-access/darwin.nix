{
  layers.base.remote-access.darwin =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.base.remote-access;
    in
    {
      options.dotfiles.base.remote-access.enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "SSH と Tailscale を有効にするかどうか。";
      };

      config.services = {
        tailscale.enable = cfg.enable;
        # 書かないと null になり、SSH の入り切りは macOS の設定のままになる。
        openssh.enable = cfg.enable;
      };
    };
}
