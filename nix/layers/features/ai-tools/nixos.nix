# ai-tools の NixOS の部分。agent が NixOS を管理するのに使う nix-agent を
# 要求する。
{
  layers.features.ai-tools.nixos = {
    dotfiles.features.ai-tools.requests.nix-agent = "the agents manage NixOS through nix-agent";
  };
}
