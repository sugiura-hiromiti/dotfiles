# どの Host にも要るもの。自分の class の file を持たない Program は、何もしない。
{
  features = [
    "ai-tools"
    "cli"
    "media"
  ];
  programs = [
    "bootvine"
    "catppuccin"
    "impermanence"
    "kmscon"
    "nix-ld"
    "nixos-upgrade"
    "openssh"
    "pipewire"
    "power-profiles-daemon"
    "tailscale"
    "update"
    "upower"
    "xdg-env"
  ];
}
