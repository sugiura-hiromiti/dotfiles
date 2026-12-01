# Test-only Portal Provider named "stub". Each variant breaks one registration
# file. The package is a runCommand, which skips the stdenv fixup that moves
# lib/systemd/user into share/systemd/user, so the unit starts in
# share/systemd/user.
{ lib, pkgs }:
variant:
let
  busName = "org.freedesktop.impl.portal.desktop.stub";
  portalName = if variant == "wrong-portal-name" then "other" else "stub";
  serviceName =
    if variant == "dbus-name-mismatch" then "org.freedesktop.impl.portal.desktop.other" else busName;
  package = pkgs.runCommandLocal "stub-portal-provider-${variant}" { } ''
    mkdir -p "$out/share/xdg-desktop-portal/portals" "$out/share/dbus-1/services" \
      "$out/share/systemd/user"
    cat > "$out/share/xdg-desktop-portal/portals/${portalName}.portal" <<'PORTAL'
    [portal]
    DBusName=${busName}
    Interfaces=org.freedesktop.impl.portal.FileChooser;
    PORTAL
    ${lib.optionalString (variant != "no-dbus") ''
      cat > "$out/share/dbus-1/services/${busName}.service" <<'SERVICE'
      [D-BUS Service]
      Name=${serviceName}
      Exec=/bin/false
      SystemdService=stub-portal.service
      SERVICE
    ''}
    ${lib.optionalString (variant != "no-unit") ''
      cat > "$out/share/systemd/user/stub-portal.service" <<'UNIT'
      [Service]
      Type=dbus
      BusName=${busName}
      ExecStart=/bin/false
      UNIT
    ''}
  '';
in
{
  inherit package;
  module = {
    # Adds the stub to the FileChooser choices declared by desktopIntegration.
    options.dotfiles.features.desktopIntegration.fileChooser.provider = lib.mkOption {
      type = lib.types.nullOr (lib.types.enum [ "stub" ]);
    };
    config.dotfiles.portalProviders.stub.package = package;
  };
}
