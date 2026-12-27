def fail [message: string] {
	error make {msg: $message}
}
def require [condition: bool, message: string] {
	if not $condition {
		fail $message
	}
}
def validate-facter-relative-path [] {
	require (not ($FACTER_RELATIVE_PATH | str starts-with "/")) "facter path must be relative"
	let pieces = $FACTER_RELATIVE_PATH | split row "/"
	require (
		($pieces | is-not-empty) and ($pieces | all {|piece| $piece != "" and $piece != "." and $piece != ".." })
	) "facter path must be canonical and contain no traversal"
}
# What only the running installer can check: that the configuration is for the
# account and the firmware of this ISO, and that it can use the Wi-Fi
# connection that was made here. The evaluation has checked the rest
# (`metadata.nix`).
def validate-metadata [metadata: record] {
	require ($metadata.primaryUser.name == $PRIMARY_ACCOUNT) $"primary user must be ($PRIMARY_ACCOUNT)"
	if ($WIFI_PROFILE | path exists) {
		require $metadata.networkManagerEnabled "NetworkManager must be enabled to preserve the Wi-Fi connection"
	}
	require ($metadata.boot.efiArch == $EFI_ARCH) $"boot EFI architecture must be ($EFI_ARCH)"
}
def configure-wifi [] {
	let devices = (^$NMCLI --get-values TYPE device status | lines)
	if "wifi" not-in $devices {
		return
	}
	loop {
		let ssid = (input "Wi-Fi SSID (leave empty to skip): ")
		if ($ssid | is-empty) {
			return
		}
		let connection_name = $"dotfiles-installer-(random uuid)"
		try {
			^$NMCLI radio wifi on
			# nmcli owns password input; show typed characters as requested.
			# Keep its interactive output on the terminal even when our caller
			# captures the post-facter source path from stdout.
			^$NMCLI --ask --show-secrets --wait 120 device wifi connect $ssid name $connection_name out> /dev/tty
		} catch {
			do { ^$NMCLI connection delete id $connection_name } | complete | ignore
			print "Wi-Fi connection failed. Enter the SSID to retry, or leave it empty to skip."
			continue
		}
		let uuid = (
			^$NMCLI --get-values connection.uuid connection show id $connection_name
			| str trim
		)
		require ($uuid | is-not-empty) "NetworkManager did not return the Wi-Fi connection UUID"
		# Interface names can differ between the live ISO and installed OS.
		^$NMCLI connection modify uuid $uuid connection.interface-name "" connection.autoconnect yes
		let profiles = (
			^$NMCLI --terse --escape no --fields UUID,FILENAME connection show
			| lines
			| parse --regex '^(?<uuid>[^:]+):(?<filename>.*)$'
			| where uuid == $uuid
		)
		require (($profiles | length) == 1) "NetworkManager did not return exactly one Wi-Fi profile"
		let profile = $profiles.0.filename
		require ($profile | path exists) "NetworkManager did not save the Wi-Fi profile"
		^$INSTALL --mode 0600 $profile $WIFI_PROFILE
		return
	}
}
def collect-password [] {
	let password = (input --suppress-output "Administrator password: ")
	print ""
	let confirmation = (input --suppress-output "Confirm administrator password: ")
	print ""
	require ($password | is-not-empty) "administrator password must not be empty"
	require ($password == $confirmation) "administrator passwords do not match"
	let hash = $password + "\n" | ^$MKPASSWD --method=yescrypt --stdin | str trim
	require ($hash | str starts-with '$y$') "mkpasswd did not return a yescrypt hash"
	($hash + "\n") | save --force $PASSWORD_HASH
	^$CHMOD 0600 $PASSWORD_HASH
}
def prepare-post-facter-source [] {
	validate-facter-relative-path
	^$RM --recursive --force $RUNTIME_ROOT
	^$MKDIR --parents $WORK_SOURCE
	^$CP --archive $"($BASE_SOURCE)/." $WORK_SOURCE
	^$CHMOD --recursive u+w $WORK_SOURCE
	configure-wifi
	collect-password
	let facter_path = [$WORK_SOURCE $FACTER_RELATIVE_PATH] | path join
	^$MKDIR --parents ($facter_path | path dirname)
	^$FACTER -o $facter_path
	let post_source = (^$NIX store add-path $WORK_SOURCE | str trim)
	require ($post_source | is-not-empty) "Nix did not return a post-facter store path"
	let root_result = (
		do { ^$NIX_STORE --realise $post_source --add-root $POST_SOURCE_ROOT }
		| complete
	)
	require ($root_result.exit_code == 0) $"failed to root post-facter source: ($root_result.stderr | str trim)"
	$post_source
}
def evaluate-metadata [post_source: string] {
	let selector = $"path:($post_source)#installerMetadata.($TARGET)"
	let metadata = (^$NIX eval --json --no-update-lock-file $selector | from json)
	validate-metadata $metadata
	$metadata
}
def realize-disko [post_source: string] {
	let selector = $"path:($post_source)#nixosConfigurations.($TARGET).config.system.build.diskoScript"
	let paths = (
		^$NIX build --no-link --print-out-paths --no-update-lock-file $selector
		| lines
		| where {|line| $line | is-not-empty }
	)
	require (($paths | length) == 1) "Disko realization must return exactly one path"
	$paths.0
}
def eligible-disk [] {
	let report = (^$LSBLK --json --output PATH,TYPE,RM,HOTPLUG | from json)
	let eligible = ($report.blockdevices | where {|device|
    $device.type == "disk" and $device.rm == false and $device.hotplug == false
  })
	require (($eligible | length) == 1) $"expected exactly one eligible disk, found ($eligible | length)"
	$eligible.0.path
}
def create-target-alias [disk: string] {
	^$MKDIR --parents ($TARGET_ALIAS | path dirname)
	let readlink_result = do { ^$READLINK $TARGET_ALIAS } | complete
	if $readlink_result.exit_code == 0 {
		^$RM --force $TARGET_ALIAS
	} else if ($TARGET_ALIAS | path exists) {
		fail $"refusing to replace non-symlink target alias ($TARGET_ALIAS)"
	}
	^$LN --symbolic $disk $TARGET_ALIAS
}
def validate-mounts [] {
	for suffix in ["" "/nix" "/persist" "/boot"] {
		^$MOUNTPOINT --quiet $"($MOUNT_ROOT)($suffix)"
	}
}
def install-password [metadata: record] {
	let destination = $"($MOUNT_ROOT)($metadata.primaryUser.hashedPasswordFile)"
	let directory = $destination | path dirname
	^$MKDIR --parents $directory
	^$CHMOD 0755 ($directory | path dirname)
	^$CHOWN root:root $directory
	^$CHMOD 0700 $directory
	let temporary = $"($directory)/.password-hash-(random uuid).tmp"
	^$INSTALL --mode 0600 $PASSWORD_HASH $temporary
	^$CHOWN root:root $temporary
	^$CHMOD 0600 $temporary
	^$MV $temporary $destination
}
def install-wifi [] {
	if not ($WIFI_PROFILE | path exists) {
		return
	}
	let directory = $"($MOUNT_ROOT)/persist/etc/NetworkManager/system-connections"
	^$MKDIR --parents $directory
	^$CHOWN root:root $directory
	^$CHMOD 0700 $directory
	let destination = $"($directory)/dotfiles-wifi.nmconnection"
	^$INSTALL --mode 0600 $WIFI_PROFILE $destination
	^$CHOWN root:root $destination
}
def install-dotfiles [post_source: string, metadata: record] {
	let destination = $"($MOUNT_ROOT)($metadata.preservation.backingPath)"
	^$MKDIR --parents $destination
	^$CP --archive $"($post_source)/." $destination
	^$CHMOD --recursive u+w $destination
	^$CHOWN --recursive $"($metadata.primaryUser.uid):($metadata.primaryUser.gid)" $destination
}
def run-installer [] {
	print $"Installing host ($HOST) as target ($TARGET)."
	let post_source = (prepare-post-facter-source)
	let metadata = (evaluate-metadata $post_source)
	let disko_script = (realize-disko $post_source)
	let disk = (eligible-disk)
	create-target-alias $disk
	^$disko_script
	validate-mounts
	# Disko inherits the private service umask. System mount roots must be
	# traversable by installed users; secret directories keep their own modes.
	^$CHMOD 0755 $MOUNT_ROOT $"($MOUNT_ROOT)/nix" $"($MOUNT_ROOT)/persist"
	install-password $metadata
	install-wifi
	# nixos-install invokes nix and nix-env through PATH.
	with-env {PATH: ($env.PATH? | default [] | prepend ($NIX | path dirname))} {
		^$NIXOS_INSTALL --root $MOUNT_ROOT --flake $"path:($post_source)#($TARGET)" --no-update-lock-file --no-channel-copy --no-root-password
	}
	let fallback_loader = $"($MOUNT_ROOT)/boot/EFI/BOOT/BOOT($EFI_ARCH).EFI"
	require ($fallback_loader | path exists) $"fallback EFI loader is missing: ($fallback_loader)"
	install-dotfiles $post_source $metadata
	^$SYNC
	^$UMOUNT --recursive $MOUNT_ROOT
	^$POWEROFF
}
def main [] {
	try {
		run-installer
	} catch {|failure|
		print --stderr $failure.rendered
		print --stderr $"Installer failed: ($failure.msg)"
		print --stderr "Switch to tty2 with Ctrl+Alt+F2 for diagnostics."
		print --stderr "After correcting the problem, return to tty1 or run: systemctl restart dotfiles-installer.service"
		exit 1
	}
}
