# The people whose accounts the Hosts have. Each holds what a Host passes for
# an account of the person, the same on every Host: the name and the e-mail
# address (`person` of the account in the base unit `users`), and what the
# Program ssh takes (`ssh`).
{
  library.people.sugiura-hiromiti = {
    name = "sugiura-hiromiti";
    email = "pishadon57@gmail.com";

    ssh = {
      includes = [ "~/.ssh/config.local" ];
      settings."github.personal" = {
        AddKeysToAgent = "yes";
        HostName = "ssh.github.com";
        IdentityFile = "~/.ssh/id_ed25519";
        IdentitiesOnly = true;
        TCPKeepAlive = "yes";
        User = "git";
      };
    };
  };
}
