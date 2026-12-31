{
  layers.base.boot.nixos =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.base.boot;
    in
    {
      options.dotfiles.base.boot = {
        noGuiSpecialisation.enable = lib.mkOption {
          type = lib.types.bool;
          default = config.dotfiles.base.identity.runtime.session == "gui";
          defaultText = lib.literalExpression ''config.dotfiles.base.identity.runtime.session == "gui"'';
          description = "GUI を自動で起動しない、復旧用の boot entry を作るかどうか。";
        };

        performanceTuning.enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "kernel と CPU と NVMe を、性能を優先して設定するかどうか。";
        };
      };

      config = lib.mkMerge [
        {
          fileSystems."/".options = [ "noatime" ];

          boot = {
            # installer が当てにする設定。installer は systemd-boot の
            # fallback の loader を入れ、機器の EFI variable には触れない。
            loader = {
              systemd-boot.enable = true;
              efi.canTouchEfiVariables = false;
            };

            kernelPackages = lib.mkDefault pkgs.linuxPackages_latest;
            tmp.cleanOnBoot = lib.mkDefault true;
          };

          zramSwap.enable = lib.mkDefault true;
          services.bootvine = {
            enable = true;
            # 既定では、login の console に合わせて、起動画面も kmscon に
            # なる。initrd が 22 MB 増え、512 MB の `/boot` を圧迫する。
            kmscon.enable = false;
          };
        }

        (lib.mkIf (config.dotfiles.base.identity.runtime.session == "tty") {
          systemd.defaultUnit = lib.mkDefault "multi-user.target";
        })

        (lib.mkIf cfg.noGuiSpecialisation.enable {
          specialisation.no-gui.configuration = {
            system.nixos.tags = [ "no-gui" ];
            # GUI の自動起動だけを止める。ほかは、同じ世代のまま使える。
            systemd.defaultUnit = lib.mkForce "multi-user.target";
            # greetd は autovt@tty1 を mask し、既定の tty1 の want を消す。
            # 復旧用の prompt のために、本来の template の instance を
            # 要求する。
            systemd.targets.getty.wants = [ "${config.dotfiles.base.console.loginTemplate}@tty1.service" ];
          };
        })

        (lib.mkIf cfg.performanceTuning.enable {
          boot = {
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
          };
          powerManagement.cpuFreqGovernor = lib.mkDefault "performance";
          services.udev.extraRules = ''
            ACTION=="add|change", KERNEL=="nvme*", ATTR{queue/scheduler}="none"
          '';
        })
      ];
    };
}
