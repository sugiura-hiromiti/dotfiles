# 起動画面の bootvine。
{
  services.bootvine = {
    enable = true;
    # 既定では、login の console に合わせて、起動画面も kmscon に
    # なる。initrd が 22 MB 増え、512 MB の `/boot` を圧迫する。
    kmscon.enable = false;
  };
}
