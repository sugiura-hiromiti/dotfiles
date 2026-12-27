# Host に account を持つ人。Host がその人の account に渡すもののうち、
# どの Host でも同じものを書く。名前とメールアドレス（base の単位 `users` の、
# account の `person`）と、Program の ssh が受け取るもの（`ssh`）がある。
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
