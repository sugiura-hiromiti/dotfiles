# The NixOS part of ai-tools: nix-agent, through which the agents manage
# NixOS.
{
  layers.features.ai-tools.nixos = {
    dotfiles.features.ai-tools.requests.nix-agent = "the agents manage NixOS through nix-agent";
  };
}
