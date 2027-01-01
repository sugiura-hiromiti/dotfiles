# uid と group と鍵は、Host が足す。
{ identity, ... }:
{
  mutableUsers = false;
  users.${identity.account} = {
    isNormalUser = true;
    description = identity.account;
  };
}
