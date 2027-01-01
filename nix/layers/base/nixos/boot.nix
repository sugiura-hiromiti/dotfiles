{ pkgs, ... }:
{
  # installer が当てにする設定。installer は systemd-boot の fallback の
  # loader を入れ、機器の EFI variable には触れない。
  loader = {
    systemd-boot.enable = true;
    efi.canTouchEfiVariables = false;
  };
  kernelPackages = pkgs.linuxPackages_latest;
  kernel.sysctl = {
    "vm.swappiness" = 10;
    "vm.vfs_cache_pressure" = 50;
    "vm.dirty_background_ratio" = 5;
    "vm.dirty_ratio" = 20;
    "kernel.sched_autogroup_enabled" = 0;
    "fs.inotify.max_user_watches" = 524288;
    "fs.inotify.max_user_instances" = 8192;
  };
  kernelParams = [
    "numa_balancing=disable"
    "transparent_hugepage=never"
  ];
  tmp.cleanOnBoot = true;
}
