# session が優先する portal の Provider を登録する。
{
  layers.programs.niri.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (config.dotfiles.base.session) portals;
      selected = lib.unique (lib.attrValues portals);

      # Home Manager は、link の先がなくても何も言わないので、登録に使う
      # file があることを、build のときに確かめる。
      registration = pkgs.runCommandLocal "portal-providers" { } ''
        fail() {
          echo "portal の Provider の $1：$2" >&2
          exit 1
        }
        # 同じ package の Provider は、D-Bus service と unit も同じ。
        link() {
          if [ "$(readlink "$2" || true)" != "$1" ]; then
            ln -s "$1" "$2"
          fi
        }
        register() {
          local name=$1 package=$2 bus service file unit
          local portal=$package/share/xdg-desktop-portal/portals/$name.portal
          [ -f "$portal" ] || fail "$name" ".portal の file がない"
          bus=$(sed -n 's/^DBusName=//p' "$portal")
          service=
          for file in "$package"/share/dbus-1/services/*.service; do
            if [ -f "$file" ] && [ "$(sed -n 's/^Name=//p' "$file")" = "$bus" ]; then
              service=$file
            fi
          done
          [ -n "$service" ] || fail "$name" "D-Bus service がない"
          unit=$(sed -n 's/^SystemdService=//p' "$service")
          [ -n "$unit" ] && [ -f "$package/share/systemd/user/$unit" ] ||
            fail "$name" "systemd の unit がない"
          link "$portal" "$out/share/xdg-desktop-portal/portals/$name.portal"
          link "$service" "$out/share/dbus-1/services/''${service##*/}"
          link "$package/share/systemd/user/$unit" "$out/share/systemd/user/$unit"
        }
        mkdir -p "$out/share/xdg-desktop-portal/portals" "$out/share/dbus-1/services" \
          "$out/share/systemd/user"
        ${lib.concatMapStrings (name: ''
          register ${lib.escapeShellArg name} ${config.dotfiles.base.providers.portal.${name}.package}
        '') selected}
      '';
    in
    {
      config = lib.mkIf (selected != [ ]) {
        dbus.packages = [ registration ];
        xdg = {
          dataFile = lib.listToAttrs (
            map (
              name:
              lib.nameValuePair "xdg-desktop-portal/portals/${name}.portal" {
                source = "${registration}/share/xdg-desktop-portal/portals/${name}.portal";
              }
            ) selected
          );
          configFile = {
            # unit の名前は package が決めるので、directory をまるごと
            # link する。Home Manager の systemd.user.packages を使わないのは、
            # それが置く ~/.local/share/systemd/user より先に、systemd が
            # NixOS の /etc/systemd/user を探すから。
            "systemd/user" = {
              source = "${registration}/share/systemd/user";
              recursive = true;
            };
            # default の行は書かない。書くと、session が interface ごとに
            # 選んだものに勝ってしまう。
            "xdg-desktop-portal/niri-portals.conf".text = lib.generators.toINI { } { preferred = portals; };
          };
        };
      };
    };
}
