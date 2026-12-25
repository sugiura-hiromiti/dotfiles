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
          description = "Whether to configure the baseline PipeWire audio stack.";
        };

        alsaTuning = {
          enable = lib.mkEnableOption "the period size and headroom below for ALSA outputs";
          periodSize = lib.mkOption {
            type = lib.types.int;
            default = 2048;
            description = "ALSA period size applied to ALSA output nodes.";
          };
          headroom = lib.mkOption {
            type = lib.types.int;
            default = 8192;
            description = "ALSA headroom applied to ALSA output nodes.";
          };
        };

        jack.enable = lib.mkEnableOption "PipeWire's JACK compatibility, pw-jack, with the JACK tools of jack2 and jack-example-tools";

        buffer = {
          enable = lib.mkEnableOption "the PipeWire clock rates and buffer sizes below";
          defaultRate = lib.mkOption {
            type = lib.types.int;
            default = 48000;
            description = "Default PipeWire clock rate.";
          };
          allowedRates = lib.mkOption {
            type = lib.types.listOf lib.types.int;
            default = [
              44100
              48000
            ];
            description = "Allowed PipeWire clock rates.";
          };
          quantum = lib.mkOption {
            type = lib.types.int;
            default = 512;
            description = "Default PipeWire quantum.";
          };
          minQuantum = lib.mkOption {
            type = lib.types.int;
            default = 256;
            description = "Minimum PipeWire quantum.";
          };
          maxQuantum = lib.mkOption {
            type = lib.types.int;
            default = 1024;
            description = "Maximum PipeWire quantum.";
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
