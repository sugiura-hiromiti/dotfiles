# 音の server の PipeWire。
{
  config,
  lib,
  pkgs,
  ...
}:
lib.mkMerge [
  {
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      pulse.enable = true;
    };
    security.rtkit.enable = true;
  }
  (lib.mkIf config.dotfiles.programs.pipewire.proAudio.enable {
    environment.systemPackages = [ pkgs.pipewire.jack ];
    services.pipewire = {
      wireplumber.extraConfig."50-alsa-config"."monitor.alsa.rules" = [
        {
          matches = [ { "node.name" = "~alsa_output.*"; } ];
          actions.update-props = {
            "api.alsa.period-size" = 2048;
            "api.alsa.headroom" = 8192;
          };
        }
      ];
      extraConfig.pipewire."10-buffer"."context.properties" = {
        "default.clock.rate" = 48000;
        "default.clock.allowed-rates" = [
          44100
          48000
        ];
        "default.clock.quantum" = 512;
        "default.clock.min-quantum" = 256;
        "default.clock.max-quantum" = 1024;
      };
    };
  })
]
