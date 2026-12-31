def main [--target: string, --host: string, --deployment: string] {
	if $target != null and ($host != null or $deployment != null) {
		error make "--target は、--host や --deployment と一緒には使えない"
	}
	if $deployment != null and $host == null {
		error make "--deployment には --host が要る"
	}
	if $target == null and $host == null {
		error make "--target か --host が要る"
	}
	for argument in [
		{name: "--target", value: $target}
		{name: "--host", value: $host}
		{name: "--deployment", value: $deployment}
	] {
		if $argument.value != null and ($argument.value | is-empty) {
			error make $"($argument.name) の値が空"
		}
	}
	# 構成 `target` の installer。Host か、Host と deployment だけを名指した
	# ときは、残りの値がその Host の既定のもの。
	let found = open $INSTALLERS | where {|installer|
		if $target != null {
			$installer.name == $target
		} else {
			let deployed = if $deployment == null {
				$installer.default.deployment
			} else {
				$installer.deployment == $deployment
			}
			$installer.host == $host and $deployed and $installer.default.session and $installer.default.theme
		}
	}
	if ($found | is-empty) {
		error make (
			if $target != null {
				$"宣言されていない NixOS の構成：($target)"
			} else {
				$"宣言されていない installer：host ($host)、deployment ($deployment | default "<既定>")"
			}
		)
	}
	let installer = $found | first
	# 新しい file は、jj が取り込むまで、Nix から見えない。
	^$JJ util snapshot
	(
		^$NIX build $".#installers.($installer.system).($installer.name)"
			--no-link
			--print-out-paths
			--no-update-lock-file
	)
}
