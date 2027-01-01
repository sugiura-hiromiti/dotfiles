{ identity, layers, ... }:
{
  preservation.preserveAt."/persist".users.${identity.account}.directories = [
    layers.programs.glide.values.profiles
  ];
}
