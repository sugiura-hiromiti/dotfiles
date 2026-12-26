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
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Whether to configure baseline boot, kernel, and storage behavior.";
        };

        noGuiSpecialisation.enable =
          lib.mkEnableOption "a recovery boot entry without graphical autostart"
          // {
            default = config.dotfiles.base.identity.runtime.session == "gui";
            defaultText = lib.literalExpression ''config.dotfiles.base.identity.runtime.session == "gui"'';
          };

        performanceTuning = {
          enable = lib.mkEnableOption "performance-oriented boot and kernel tuning";

          sysctl = lib.mkOption {
            type = lib.types.attrsOf lib.types.anything;
            default = {
              "vm.swappiness" = 10;
              "vm.vfs_cache_pressure" = 50;
              "vm.dirty_background_ratio" = 5;
              "vm.dirty_ratio" = 20;
              "kernel.sched_autogroup_enabled" = 0;
              "fs.inotify.max_user_watches" = 524288;
              "fs.inotify.max_user_instances" = 8192;
            };
            description = "Kernel sysctl values used when performance tuning is enabled.";
          };

          kernelParams = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [
              "numa_balancing=disable"
              "transparent_hugepage=never"
            ];
            description = "Kernel parameters used when performance tuning is enabled.";
          };

          cpuFreqGovernor = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = "performance";
            description = "CPU frequency governor used when performance tuning is enabled. Null leaves it unset.";
          };

          nvmeScheduler = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = "none";
            description = "NVMe scheduler used when performance tuning is enabled. Null leaves udev rules unset.";
          };
        };
      };

      config = lib.mkIf cfg.enable (
        lib.mkMerge [
          {
            fileSystems."/" = {
              options = [ "noatime" ];
            };

            boot = {
              # What the installer relies on: it installs the fallback loader of
              # systemd-boot, and the machine keeps its EFI variables.
              loader = {
                systemd-boot.enable = true;
                efi.canTouchEfiVariables = false;
              };

              kernelPackages = lib.mkDefault pkgs.linuxPackages_latest;
              tmp = {
                cleanOnBoot = lib.mkDefault true;
              };
            };

            zramSwap.enable = lib.mkDefault true;
            services = {
              bootvine = {
                enable = true;
              };
            };
          }

          # A text-console session boots to the console.
          (lib.mkIf (config.dotfiles.base.identity.runtime.session == "tty") {
            systemd.defaultUnit = lib.mkDefault "multi-user.target";
          })

          (lib.mkIf cfg.noGuiSpecialisation.enable {
            specialisation.no-gui.configuration = {
              system.nixos.tags = [ "no-gui" ];
              # Suppress graphical autostart while keeping the same generation's
              # services, shared Programs and session contracts available.
              systemd.defaultUnit = lib.mkForce "multi-user.target";
              # greetd masks autovt@tty1 and suppresses the default tty1 want.
              # Request the canonical template instance for the recovery prompt.
              systemd.targets.getty.wants = [ "getty@tty1.service" ];
            };
          })

          (lib.mkIf cfg.performanceTuning.enable (
            lib.mkMerge [
              {
                boot = {
                  kernel.sysctl = cfg.performanceTuning.sysctl;
                  kernelParams = cfg.performanceTuning.kernelParams;
                };
              }

              (lib.mkIf (cfg.performanceTuning.cpuFreqGovernor != null) {
                powerManagement.cpuFreqGovernor = lib.mkDefault cfg.performanceTuning.cpuFreqGovernor;
              })

              (lib.mkIf (cfg.performanceTuning.nvmeScheduler != null) {
                services.udev.extraRules = ''
                  ACTION=="add|change", KERNEL=="nvme*", ATTR{queue/scheduler}="${cfg.performanceTuning.nvmeScheduler}"
                '';
              })
            ]
          ))
        ]
      );
    };
}
