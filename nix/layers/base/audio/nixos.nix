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
        alsaTuning.enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "ALSA の出力の buffer を大きくするかどうか。";
        };

        jack.enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "PipeWire を JACK として使わせる `pw-jack` と、JACK の道具（jack2・jack-example-tools）を入れるかどうか。";
        };

        buffer.enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "PipeWire の clock rate と quantum を決めるかどうか。";
        };
      };

      config = lib.mkMerge [
        {
          services.pipewire = {
            enable = lib.mkDefault true;
            alsa.enable = lib.mkDefault true;
            pulse.enable = lib.mkDefault true;
          };

          security.rtkit.enable = lib.mkDefault true;
        }

        (lib.mkIf cfg.alsaTuning.enable {
          services.pipewire.wireplumber.extraConfig."50-alsa-config"."monitor.alsa.rules" = [
            {
              matches = [ { "node.name" = "~alsa_output.*"; } ];
              actions.update-props = {
                "api.alsa.period-size" = 2048;
                "api.alsa.headroom" = 8192;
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
            "default.clock.rate" = 48000;
            "default.clock.allowed-rates" = [
              44100
              48000
            ];
            "default.clock.quantum" = 512;
            "default.clock.min-quantum" = 256;
            "default.clock.max-quantum" = 1024;
          };
        })
      ];
    };
}
