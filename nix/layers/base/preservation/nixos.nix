# NixOS の Host が、起動をまたいで残すもの。上流の preservation の module で、
# `/persist` に置く。NixOS 自身の state（`/var/lib/nixos` と machine ID）、
# 同じ層の base の単位が自分の entry で挙げる state（`state`）、
# base の単位 `paths` が挙げる primary account の directory、
# ほかの所有者がこの単位の entry で頼む directory の 4 つ。
# system の directory はこの file の option で、home の directory は Home の
# 部分（`home.nix`）で頼む。後者は、この file が primary account の Home から
# 読む。起動のたびに root を空にするのは、base の単位 `impermanence`。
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
      # directory を残す相手の、primary account。
      inherit (config.dotfiles.base.identity) account;
      inherit (config.dotfiles.base)
        hardware
        networking
        paths
        remote-access
        ;
      home = config.users.users.${account}.home;
      # primary account の Home が頼む directory。installer の fixture は
      # Home を埋め込まず、impermanence のテストが埋め込む Home には
      # 単位がないので、どちらも何も頼まない。
      homeDirectories =
        config.home-manager.users.${account}.dotfiles.base.preservation.directories or [ ];
    in
    {
      imports = [ preservation.nixosModules.default ];

      options.dotfiles.base.preservation.directories = lib.mkOption {
        type = lib.types.listOf (lib.types.either lib.types.str (lib.types.attrsOf lib.types.anything));
        default = [ ];
        description = "System directories to keep, as items of the upstream `preservation.preserveAt.<path>.directories`.";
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
