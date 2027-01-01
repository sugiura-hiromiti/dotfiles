{ identity, ... }:
{
  # instance と account が入っている。
  preservation.preserveAt."/persist".users.${identity.account}.directories = [
    ".local/share/PrismLauncher"
  ];
}
