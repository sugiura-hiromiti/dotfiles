{ identity, layers, ... }:
{
  environment.etc = layers.programs.update.values.etc identity;
}
