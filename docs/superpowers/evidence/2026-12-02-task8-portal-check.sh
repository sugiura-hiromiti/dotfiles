#!/usr/bin/env bash
# Real-session checks for Task 8 of the media / desktopIntegration Phase 1–2 plan.
#   files            Step 2 / Step 4: Home registration, selection key, wrapper, unit, closure
#   iso MODE OUTDIR  Step 3 on an isolated bus: p0 control, n1 no Home D-Bus definition,
#                    n2 Home selection key removed
#   p1 OUTDIR        Step 3 on the live bus: a GTK app (zenity) calls OpenFile; pick
#                    "space name test.txt" in Yazi. ZENITY=/path/to/zenity skips the build.
#   std OUTDIR       Step 4 on the live bus with provider null: record which backend serves
#                    zenity's OpenFile, then cancel the dialog. Recorded only, not gated.
set -u

die() {
  echo "error: $*" >&2
  exit 2
}
SELF=$(readlink -f "$0")
REPO=$(cd "$(dirname "$SELF")/../../.." && pwd)
sysenv() { systemctl --user show-environment | sed -n "s/^$1=//p"; }
XDP=$(systemctl --user show -p ExecStart --value xdg-desktop-portal.service | sed -n 's/.*path=\([^ ;]*\).*/\1/p' | head -1)
TFC_UNIT=xdg-desktop-portal-termfilechooser.service
TFC_NAME=org.freedesktop.impl.portal.desktop.termfilechooser
GTK_NAME=org.freedesktop.impl.portal.desktop.gtk

files() {
  local f pid
  for f in \
    "$HOME/.local/share/xdg-desktop-portal/portals/termfilechooser.portal" \
    "$HOME/.local/share/dbus-1/services/$TFC_NAME.service" \
    "$HOME/.config/systemd/user/$TFC_UNIT" \
    "$HOME/.config/xdg-desktop-portal/niri-portals.conf" \
    "$HOME/.config/xdg-desktop-portal/portals.conf" \
    "$HOME/.config/xdg-desktop-portal-termfilechooser/config"; do
    if [ -e "$f" ] || [ -L "$f" ]; then echo "present: $f -> $(readlink -f "$f")"; else echo "absent:  $f"; fi
  done
  echo "--- Home selection key"
  cat "$HOME/.config/xdg-desktop-portal/niri-portals.conf" 2> /dev/null || echo "(none)"
  echo "--- unit"
  systemctl --user show "$TFC_UNIT" -p LoadState -p ActiveState -p FragmentPath -p UnitFileState \
    -p WantedBy -p RequiredBy -p ExecStart -p MainPID
  pid=$(systemctl --user show -p MainPID --value "$TFC_UNIT")
  [ "${pid:-0}" != 0 ] && echo "process exe: $(readlink "/proc/$pid/exe")"
  echo "--- termfilechooser in the running system closure"
  nix-store -qR /run/current-system | grep termfilechooser || echo "(none)"
  echo "--- system portal backends"
  ls /run/current-system/sw/share/xdg-desktop-portal/portals/
  echo "--- system policy"
  cat /etc/xdg/xdg-desktop-portal/niri-portals.conf
}

iso() {
  local mode=$1 out=$2/$1 gtkdir dirs homedbus=$HOME/.local/share/dbus-1/services xdpconf=$HOME/.config
  [ -n "$XDP" ] || die "xdg-desktop-portal.service has no ExecStart"
  rm -rf "$out"
  mkdir -p "$out/empty-config"
  gtkdir=$(dirname "$(readlink -f "/run/current-system/sw/share/dbus-1/services/$GTK_NAME.service")")
  dirs="<servicedir>$gtkdir</servicedir>"
  case $mode in
    p0) dirs="$dirs<servicedir>$homedbus</servicedir>" ;;
    n1) ;;
    n2)
      dirs="$dirs<servicedir>$homedbus</servicedir>"
      xdpconf=$out/empty-config
      ;;
    *) die "mode must be p0, n1 or n2" ;;
  esac
  # Only the gtk backend and (p0/n2) the Home D-Bus directory are known to this bus, so no
  # second document portal or permission store starts next to the live session.
  cat > "$out/bus.conf" << EOF
<!DOCTYPE busconfig PUBLIC "-//freedesktop//DTD D-Bus Bus Configuration 1.0//EN"
 "http://www.freedesktop.org/standards/dbus/1.0/busconfig.dtd">
<busconfig>
  <type>session</type>
  <keep_umask/>
  <listen>unix:tmpdir=/tmp</listen>
  <auth>EXTERNAL</auth>
  <policy context="default">
    <allow send_destination="*" eavesdrop="true"/>
    <allow eavesdrop="true"/>
    <allow own="*"/>
  </policy>
  $dirs
</busconfig>
EOF
  XDG_DATA_DIRS=$(sysenv XDG_DATA_DIRS) XDG_CONFIG_DIRS=$(sysenv XDG_CONFIG_DIRS) \
    XDG_DATA_HOME=$HOME/.local/share XDG_CONFIG_HOME=$HOME/.config XDG_CURRENT_DESKTOP=niri \
    MODE=$mode OUT=$out XDP=$XDP XDPCONF=$xdpconf \
    dbus-run-session --config-file="$out/bus.conf" -- bash "$SELF" __iso_inner
  cat "$out/summary.txt"
  echo "--- OpenFile"
  cat "$out/openfile.txt"
  echo "--- portal selection and backend errors"
  grep -E "loading .*\.portal|Preferred portals for interface 'org.freedesktop.impl.portal.FileChooser'|Using portal configuration file|Backend call failed" "$out/xdp.log"
}

iso_inner() {
  local s=$OUT/summary.txt mon xdp n p d
  local -a b=(busctl --address="$DBUS_SESSION_BUS_ADDRESS")
  dbus() { "${b[@]}" call org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus "$@"; }
  pid_of() { dbus GetConnectionUnixProcessID s "$1" 2> /dev/null | awk '{print $2}'; }
  descendants() {
    local c
    for c in $(pgrep -P "$1"); do
      echo "$c"
      descendants "$c"
    done
  }
  echo "mode=$MODE portal XDG_CONFIG_HOME=$XDPCONF" > "$s"
  dbus ListActivatableNames | grep -o '"[^"]*portal[^"]*"' | sed 's/^/activatable: /' >> "$s"
  "${b[@]}" monitor > "$OUT/monitor.log" 2>&1 &
  mon=$!
  XDG_CONFIG_HOME=$XDPCONF "$XDP" --verbose > "$OUT/xdp.log" 2>&1 &
  xdp=$!
  for _ in $(seq 50); do
    dbus NameHasOwner s org.freedesktop.portal.Desktop 2> /dev/null | grep -q true && break
    sleep 0.2
  done
  sleep 2
  timeout 10 "${b[@]}" call org.freedesktop.portal.Desktop /org/freedesktop/portal/desktop \
    org.freedesktop.portal.FileChooser OpenFile 'ssa{sv}' '' "Task 8 $MODE" 0 > "$OUT/openfile.txt" 2>&1
  echo "exit=$?" >> "$OUT/openfile.txt"
  sleep 4
  for n in "$TFC_NAME" "$GTK_NAME"; do
    p=$(pid_of "$n")
    if [ -n "$p" ]; then
      echo "owner: $n pid=$p exe=$(readlink "/proc/$p/exe")" >> "$s"
      for d in $(descendants "$p"); do echo "  child: $(ps -o args= -p "$d" | cut -c1-200)" >> "$s"; done
    else
      echo "owner: $n none" >> "$s"
    fi
  done
  # Close dialogs and Kitty/Yazi started from this bus before it goes away.
  for n in "$TFC_NAME" "$GTK_NAME"; do
    p=$(pid_of "$n")
    # shellcheck disable=SC2046
    [ -n "$p" ] && kill $(descendants "$p") "$p" 2> /dev/null
  done
  kill "$xdp" "$mon" 2> /dev/null
  wait 2> /dev/null
}

p1() {
  local out=$1 zenity mon zen tfc
  rm -rf "$out"
  mkdir -p "$out/files"
  : > "$out/files/space name test.txt"
  : > "$out/files/decoy.txt"
  zenity=${ZENITY:-$(nix build --no-link --print-out-paths --inputs-from "path:$REPO" nixpkgs#zenity)/bin/zenity}
  # Response is a unicast signal to the caller, so a match rule alone does not see it.
  busctl --user monitor --match "type='signal',interface='org.freedesktop.portal.Request',member='Response'" \
    > "$out/monitor.log" 2>&1 &
  mon=$!
  sleep 1
  GDK_DEBUG=portals "$zenity" --file-selection --title="Task 8 P1" --filename="$out/files/" \
    > "$out/zenity.out" 2> "$out/zenity.err" &
  zen=$!
  for _ in $(seq 120); do
    if pgrep -f yazi-wrapper.sh > /dev/null; then
      sleep 2
      tfc=$(systemctl --user show -p MainPID --value "$TFC_UNIT")
      {
        echo "termfilechooser MainPID=$tfc exe=$(readlink "/proc/$tfc/exe")"
        ps -eo pid,ppid,args --forest | grep -E "termfilechooser|yazi|kitty" | grep -v grep | cut -c1-220
      } > "$out/ps.log"
      break
    fi
    kill -0 "$zen" 2> /dev/null || break
    sleep 1
  done
  wait "$zen"
  echo "zenity exit=$?" >> "$out/zenity.out"
  sleep 1
  kill "$mon" 2> /dev/null
  echo "=== zenity"
  cat "$out/zenity.out"
  echo "=== process chain"
  cat "$out/ps.log" 2> /dev/null || echo "(Yazi never appeared)"
  echo "=== Response"
  grep -E "Member=Response|UINT32|file://" "$out/monitor.log" || echo "(no Response captured)"
}

std() {
  local out=$1 zenity mon zen pid win title="Task 8 std chooser"
  local -a dbus=(busctl --user call org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus)
  window() { niri msg --json windows | jq -c --arg t "$title" '.[] | select(.title == $t) | {title, app_id, pid}'; }
  rm -rf "$out"
  mkdir -p "$out"
  zenity=${ZENITY:-$(nix build --no-link --print-out-paths --inputs-from "path:$REPO" nixpkgs#zenity)/bin/zenity}
  busctl --user monitor --match "type='method_call',interface='org.freedesktop.impl.portal.FileChooser'" \
    > "$out/monitor.log" 2>&1 &
  mon=$!
  sleep 1
  GDK_DEBUG=portals "$zenity" --file-selection --title="$title" > "$out/zenity.out" 2> "$out/zenity.err" &
  zen=$!
  win=
  for _ in $(seq 30); do
    win=$(window)
    [ -n "$win" ] && break
    kill -0 "$zen" 2> /dev/null || break
    sleep 0.5
  done
  pid=$("${dbus[@]}" GetConnectionUnixProcessID s "$GTK_NAME" 2> /dev/null | awk '{print $2}')
  {
    echo "dialog window: ${win:-(none)}"
    if [ -n "$pid" ]; then
      echo "owner: $GTK_NAME pid=$pid exe=$(readlink "/proc/$pid/exe")"
    else
      echo "owner: $GTK_NAME none"
    fi
    echo "owner: $TFC_NAME $("${dbus[@]}" NameHasOwner s "$TFC_NAME" | awk '{print $2}')"
    "${dbus[@]}" ListActivatableNames | grep -q termfilechooser &&
      echo "activatable: $TFC_NAME" || echo "activatable: no termfilechooser name"
  } > "$out/summary.txt"
  # Cancel: the portal closes the backend request when the caller leaves the bus.
  kill "$zen" 2> /dev/null
  wait "$zen" 2> /dev/null
  sleep 2
  echo "dialog after cancel: $(window | grep -q . && echo open || echo closed)" >> "$out/summary.txt"
  kill "$mon" 2> /dev/null
  wait 2> /dev/null
  cat "$out/summary.txt"
  echo "--- FileChooser call on the impl interface"
  grep -E "Member=OpenFile" "$out/monitor.log" || echo "(no OpenFile captured)"
}

case ${1:-} in
  files) files ;;
  iso) iso "${2:?mode}" "${3:?outdir}" ;;
  __iso_inner) iso_inner ;;
  p1) p1 "${2:?outdir}" ;;
  std) std "${2:?outdir}" ;;
  *)
    sed -n '2,9p' "$SELF"
    exit 2
    ;;
esac
