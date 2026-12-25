# The OpenSSH client, configured by the repository, with the includes and the
# hosts of the Home's account.
{
  layers.programs.ssh.home =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.programs.ssh;
      sshAccount = cfg.account.ssh or { };
    in
    {
      options.dotfiles.programs.ssh.account = lib.mkOption {
        type = lib.types.attrs;
        default = { };
        description = ''
          The account of the Home, from its Host, whose `ssh` gives the
          `includes` and the `settings` of the client. Until the Hosts move,
          the Home assembly writes it.
        '';
      };

      config = lib.mkIf cfg.active {
        programs.ssh = {
          enable = true;
          enableDefaultConfig = false;
          includes = sshAccount.includes or [ ];
          settings = sshAccount.settings or { };
        };
      };
    };
}
