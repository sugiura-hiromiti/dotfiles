args@{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.dotfiles.features.desktopIntegration;
  providers = config.dotfiles.portalProviders;
  session = config.dotfiles.features.sessionGui;
  # The portal interface each selection option chooses a backend for.
  interfaces = {
    fileChooser = "org.freedesktop.impl.portal.FileChooser";
  };
  # Selection options with a provider while desktop integration is enabled.
  choices = lib.optionalAttrs cfg.enable (
    lib.filterAttrs (option: _: cfg.${option}.provider != null) interfaces
  );
  selected = cfg.portal.selectedProviders;
  listed = lib.concatStringsSep ", " selected;
  # A Home embedded in NixOS can compare with the system portal configuration.
  system = if (args.osClass or null) == "nixos" then args.osConfig else null;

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
      register ${lib.escapeShellArg name} ${providers.${name}.package}
    '') selected}
  '';
in
{
  options = {
    dotfiles = {
      portalProviders = lib.mkOption {
        type = lib.types.attrsOf (
          lib.types.submodule {
            options = {
              package = lib.mkOption {
                type = lib.types.package;
                description = ''
                  Package providing share/xdg-desktop-portal/portals/<name>.portal,
                  the D-Bus service named by its DBusName, and the systemd user
                  unit named by that service's SystemdService.
                '';
              };
            };
          }
        );
        default = { };
        description = ''
          Portal Providers: user portal backends that this Home can register,
          named after their .portal file. Each Provider registers itself here
          and adds its name to the selection options it implements, such as
          dotfiles.features.desktopIntegration.fileChooser.provider.
        '';
      };
      features = {
        desktopIntegration = {
          fileChooser = {
            provider = lib.mkOption {
              # Each Portal Provider adds its name by re-declaring only the type.
              type = lib.types.nullOr (lib.types.enum [ ]);
              default = null;
              description = ''
                FileChooser Portal Provider that this Home registers and selects.
                null leaves the FileChooser to the OS or session and adds no
                chooser registration, wrapper or selection key. A Provider is
                Linux-only and needs dotfiles.features.sessionGui.enable, whose
                session names the selection file
                $XDG_CONFIG_HOME/xdg-desktop-portal/<session>-portals.conf.

                A Home embedded in NixOS uses the system portal service. A
                standalone Home relies on the host for the xdg-desktop-portal
                service, the systemd user and D-Bus startup, the standard
                backends, and an xdg-desktop-portal that searches the user data
                directory for .portal files (1.22.1 does). If XDG_DATA_HOME is
                not the default, give the systemd user environment the same value.
              '';
            };
          };
          portal = {
            selectedProviders = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              readOnly = true;
              description = ''
                Portal Providers that the selection options select while desktop
                integration is enabled; empty otherwise.
              '';
            };
          };
        };
      };
    };
  };

  config = lib.mkMerge [
    {
      dotfiles.features.desktopIntegration.portal.selectedProviders = lib.unique (
        lib.mapAttrsToList (option: _: cfg.${option}.provider) choices
      );
    }
    (lib.mkIf (selected != [ ]) {
      assertions =
        lib.mapAttrsToList (option: _: {
          assertion = pkgs.stdenv.hostPlatform.isLinux;
          message = ''dotfiles.features.desktopIntegration.${option}.provider = "${cfg.${option}.provider}" selects a Portal Provider, which is Linux-only; set it to null to keep the OS default.'';
        }) choices
        ++ [
          {
            assertion = session.enable;
            message = "dotfiles.features.desktopIntegration Portal Providers (${listed}) are selected in the session's portal configuration and require dotfiles.features.sessionGui.enable; set the provider to null without a managed session.";
          }
          {
            assertion = !config.xdg.portal.enable;
            message = "dotfiles.features.desktopIntegration Portal Providers (${listed}) require xdg.portal.enable = false; Home Manager's portal module would add a second portal service and portals.conf.";
          }
          {
            assertion = config.xdg.portal.config == { };
            message = "dotfiles.features.desktopIntegration Portal Providers (${listed}) require an empty xdg.portal.config, which Home Manager writes only with its portal enabled; set the portal policy on the Host.";
          }
        ]
        ++ lib.optionals (system != null) (
          map (name: {
            assertion =
              !lib.elem (toString providers.${name}.package) (map toString system.xdg.portal.extraPortals);
            message = "dotfiles.features.desktopIntegration Portal Provider ${name} is registered by this Home and also listed in osConfig.xdg.portal.extraPortals; provide it from one layer only.";
          }) selected
        );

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
          # Only the selection keys: a default line here would outrank the
          # session's per-interface choices.
          "xdg-desktop-portal/${session.session}-portals.conf" = lib.mkIf session.enable {
            text = lib.generators.toINI { } {
              preferred = lib.mapAttrs' (
                option: interface: lib.nameValuePair interface cfg.${option}.provider
              ) choices;
            };
          };
        };
      };
    })
  ];
}
