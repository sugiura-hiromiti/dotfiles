# NixOS の Host が、起動をまたいで `/persist` に残すもの。base の単位は、
# 自分の entry の `state` で挙げる。上の層は、system の directory をこの file の
# option で、home の directory を `home.nix` の option で頼む。
# 起動のたびに root を空にするのは、base の単位 `impermanence`。
{ preservation, ... }:
{
  layers.base.preservation.nixos =
    {
      lib,
      config,
      ...
    }:
    let
      cfg = config.dotfiles.base.preservation;
      # primary account。
      inherit (config.dotfiles.base.identity) account;
      inherit (config.dotfiles.base)
        hardware
        networking
        paths
        remote-access
        ;
      home = config.users.users.${account}.home;
      # installer の fixture と impermanence のテストの system には、
      # この単位を持つ Home がない。
      homeDirectories =
        config.home-manager.users.${account}.dotfiles.base.preservation.directories or [ ];
    in
    {
      imports = [ preservation.nixosModules.default ];

      options.dotfiles.base.preservation.directories = lib.mkOption {
        type = lib.types.listOf (lib.types.either lib.types.str (lib.types.attrsOf lib.types.anything));
        default = [ ];
        description = "残す system の directory。上流の `preservation.preserveAt.<path>.directories` の項目。";
      };

      config = {
        boot.initrd.systemd.services = {
          initrd-switch-root.unitConfig.RequiresMountsFor = [ "/sysroot/var/lib/nixos" ];
          initrd-nixos-activation = lib.mkIf (!config.system.nixos-init.enable) {
            unitConfig.RequiresMountsFor = [ "/sysroot/var/lib/nixos" ];
          };
        };
        preservation = {
          enable = true;
          preserveAt = {
            "/persist" = {
              users = {
                ${account} = {
                  # 上流は、これらを home directory につなげる。
                  directories = map (lib.removePrefix "${home}/") (
                    homeDirectories
                    ++ [
                      paths.repository
                      paths.workspaceRoot
                      paths.mediaDirectory
                    ]
                  );
                };
              };
              directories = [
                {
                  directory = "/var/lib/nixos";
                  inInitrd = true;
                }
                "/var/lib/nixos"
              ]
              ++ hardware.state.directories
              ++ networking.state.directories
              ++ remote-access.state.directories
              ++ cfg.directories;
              files = [
                {
                  file = "/etc/machine-id";
                  inInitrd = true;
                  how = "symlink";
                  createLinkTarget = true;
                  configureParent = true;
                }
              ]
              ++ remote-access.state.files;
            };
          };
        };
        # 最初の起動では、systemd が、symlink の先に一時的な machine ID を
        # mount する。その mount がなくなる前に、残る storage に書き込む。
        systemd.services.systemd-machine-id-commit = {
          unitConfig.ConditionPathIsMountPoint = [
            ""
            "/persist/etc/machine-id"
          ];
          serviceConfig.ExecStart = [
            ""
            "systemd-machine-id-setup --commit --root /persist"
          ];
        };
      };
    };
}
