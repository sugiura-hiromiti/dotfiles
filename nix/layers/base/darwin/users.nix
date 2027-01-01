# uid は、Host が足す。
{ identity, ... }:
{
  knownUsers = [ identity.account ];
  users.${identity.account}.home = "/Users/${identity.account}";
}
