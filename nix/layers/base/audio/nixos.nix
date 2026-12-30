{
  layers.base.audio.nixos =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.base.audio;
    in
    {
      options.dotfiles.base.audio = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "PipeWire を設定するかどうか。";
        };

        alsaTuning = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default = false;
            description = "ALSA の出力に、下の値を使うかどうか。";
          };
          periodSize = lib.mkOption {
            type = lib.types.int;
            default = 2048;
            description = "period size。";
          };
          headroom = lib.mkOption {
            type = lib.types.int;
            default = 8192;
            description = "headroom。";
          };
        };

        jack.enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "PipeWire を JACK として使わせる `pw-jack` と、JACK の道具（jack2・jack-example-tools）を入れるかどうか。";
        };

        buffer = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default = false;
            description = "PipeWire の clock に、下の値を使うかどうか。";
          };
          defaultRate = lib.mkOption {
            type = lib.types.int;
            default = 48000;
            description = "既定の clock rate。";
          };
          allowedRates = lib.mkOption {
            type = lib.types.listOf lib.types.int;
            default = [
              44100
              48000
            ];
            description = "許す clock rate。";
          };
          quantum = lib.mkOption {
            type = lib.types.int;
            default = 512;
            description = "既定の quantum。";
          };
          minQuantum = lib.mkOption {
            type = lib.types.int;
            default = 256;
            description = "quantum の下限。";
          };
          maxQuantum = lib.mkOption {
            type = lib.types.int;
            default = 1024;
            description = "quantum の上限。";
          };
        };
      };

      config = lib.mkIf cfg.enable (
        lib.mkMerge [
          {
            services.pipewire = {
              enable = lib.mkDefault true;
              alsa = {
                enable = lib.mkDefault true;
                support32Bit = lib.mkDefault false;
              };
              pulse.enable = lib.mkDefault true;
            };

            security.rtkit.enable = lib.mkDefault true;
          }

          (lib.mkIf cfg.alsaTuning.enable {
            services.pipewire.wireplumber.extraConfig."50-alsa-config"."monitor.alsa.rules" = [
              {
                matches = [ { "node.name" = "~alsa_output.*"; } ];
                actions.update-props = {
                  "api.alsa.period-size" = cfg.alsaTuning.periodSize;
                  "api.alsa.headroom" = cfg.alsaTuning.headroom;
                };
              }
            ];
          })

          (lib.mkIf cfg.jack.enable {
            environment.systemPackages = [
              pkgs.jack2
              pkgs.jack-example-tools
              pkgs.pipewire.jack
            ];
          })

          (lib.mkIf cfg.buffer.enable {
            services.pipewire.extraConfig.pipewire."10-buffer"."context.properties" = {
              "default.clock.rate" = cfg.buffer.defaultRate;
              "default.clock.allowed-rates" = cfg.buffer.allowedRates;
              "default.clock.quantum" = cfg.buffer.quantum;
              "default.clock.min-quantum" = cfg.buffer.minQuantum;
              "default.clock.max-quantum" = cfg.buffer.maxQuantum;
            };
          })
        ]
      );
    };
}
