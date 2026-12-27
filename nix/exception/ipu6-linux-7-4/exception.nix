# Intel の IPU6 のカメラの driver を入れない。Linux 7.4 で
# compile できないため。その間、内蔵カメラは使えない。
{
  exception.ipu6-linux-7-4 = {
    reason = "The driver of the Intel IPU6 cameras, `ipu6-drivers` of nixpkgs (unstable-2025-11-12), does not compile with Linux 7.4, the kernel that the base unit boot takes, and with it no system of a machine with such a camera would build. Remove this exception when the driver compiles with the kernel.";
    reviewBy = "20270228";
  };
}
