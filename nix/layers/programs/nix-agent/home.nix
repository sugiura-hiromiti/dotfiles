{ identity, lib, ... }:
{
  # server が動くのは、この flake の NixOS だけ。
  programs.mcp.servers = lib.mkIf (lib.elem "nixos" identity.targets) {
    nix-agent.command = "nix-agent";
  };
}
