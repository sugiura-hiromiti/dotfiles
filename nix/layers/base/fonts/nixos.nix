{
  layers.base.fonts.nixos =
    { pkgs, ... }:
    {
      fonts = {
        packages = with pkgs; [
          maple-mono.NF-CN
          noto-fonts-color-emoji
        ];

        fontDir.enable = true;

        fontconfig.defaultFonts = {
          serif = [ "Maple Mono NF CN" ];
          sansSerif = [ "Maple Mono NF CN" ];
          monospace = [ "Maple Mono NF CN" ];
          emoji = [ "Noto Color Emoji" ];
        };
      };
    };
}
