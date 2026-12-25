# Registers the Portal Providers that the session prefers, and writes the
# session's portal policy.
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

      # Home Manager links missing targets without complaint, so the registration
      # files are checked here at build time and linked into one tree.
      registration = pkgs.runCommandLocal "portal-providers" { } ''
        fail() {
          echo "portal provider $1: $2" >&2
          exit 1
        }
        # Providers that share a package share its D-Bus service and unit.
        link() {
          if [ "$(readlink "$2" || true)" != "$1" ]; then
            ln -s "$1" "$2"
          fi
        }
        register() {
          local name=$1 package=$2 bus service file unit
          local portal=$package/share/xdg-desktop-portal/portals/$name.portal
          [ -f "$portal" ] || fail "$name" "missing .portal"
          bus=$(sed -n 's/^DBusName=//p' "$portal")
          service=
          for file in "$package"/share/dbus-1/services/*.service; do
            if [ -f "$file" ] && [ "$(sed -n 's/^Name=//p' "$file")" = "$bus" ]; then
              service=$file
            fi
          done
          [ -n "$service" ] || fail "$name" "missing D-Bus service"
          unit=$(sed -n 's/^SystemdService=//p' "$service")
          [ -n "$unit" ] && [ -f "$package/share/systemd/user/$unit" ] ||
            fail "$name" "missing systemd unit"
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
      config = lib.mkIf config.dotfiles.programs.niri.active (
        lib.mkIf (selected != [ ]) {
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
              # Unit names come from the package, so the checked directory is linked
              # as a whole. systemd searches ~/.config/systemd/user before
              # /etc/systemd/user (NixOS systemd.packages); Home Manager's
              # systemd.user.packages uses ~/.local/share/systemd/user, searched after it.
              "systemd/user" = {
                source = "${registration}/share/systemd/user";
                recursive = true;
              };
              # Only the selected interfaces: a default line here would outrank the
              # session's per-interface choices.
              "xdg-desktop-portal/niri-portals.conf".text = lib.generators.toINI { } { preferred = portals; };
            };
          };
        }
      );
    };
}
