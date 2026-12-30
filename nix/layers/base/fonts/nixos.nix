{
  layers.base.fonts.nixos =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.base.fonts;
    in
    {
      options.dotfiles.base.fonts.enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "font を入れ、既定の font を決めるかどうか。";
      };

      config = lib.mkIf cfg.enable {
        fonts = {
          packages = with pkgs; [
            maple-mono.NF-CN
            noto-fonts-color-emoji
          ];

          fontDir.enable = lib.mkDefault true;

          fontconfig.defaultFonts = {
            serif = [ "Maple Mono NF CN" ];
            sansSerif = [ "Maple Mono NF CN" ];
            monospace = [ "Maple Mono NF CN" ];
            emoji = [ "Noto Color Emoji" ];
          };
        };
      };
    };
}
