{
  exception.ipu6-linux-7-4 = {
    reason = "Intel IPU6 のカメラの driver（nixpkgs の `ipu6-drivers` unstable-2025-11-12）が、base の単位 `boot` が使う Linux 7.4 で compile できず、このカメラを持つ機器の system が build できない。driver を入れないので、その間、内蔵カメラは使えない。compile できるようになったら、この exception を消す。";
    reviewBy = "20270228";
  };
}
