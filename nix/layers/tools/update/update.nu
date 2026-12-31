def key [...path: string] {
	get -o ($path | into cell-path)
}
def read-identity [] {
	if not ($IDENTITY | path exists) { return null }
	let identity = try {
		open --raw $IDENTITY | from json
	} catch {
		error make $"機器の identity が正しくない：($IDENTITY)"
	}
	if not (($identity | describe) | str starts-with "record") {
		error make $"機器の identity が正しくない：($IDENTITY) に、host と deployment が要る"
	}
	for field in [host deployment] {
		let value = $identity | key $field
		if ($value | describe) != "string" {
			error make $"機器の identity が正しくない：($IDENTITY) の ($field) には、空でない文字列が要る"
		}
		if ($value | str trim) == "" {
			error make $"機器の identity が正しくない：($IDENTITY) の ($field) には、空でない文字列が要る"
		}
	}
	$identity
}
def main [
	--host: string
	--deployment: string
	--account: string
	--theme: string
	--session: string
	--system-session: string
] {
	let plan = open $PLAN
	let account = $account | default (whoami | str trim)
	let hostname = (sys host).hostname
	let explicit_host = $host != null
	let host_identity = if $explicit_host { null } else { read-identity }
	let candidates = if $host != null {
		[$host]
	} else {
		[
			$host_identity.host?
			$env.DOTFILES_HOST?
			($hostname | split row "." | first)
			$hostname
			($plan.defaultHosts | key $account)
		] | compact
	}
	let host = (
		$candidates
		| each {|name| $plan.aliases | key $name }
		| compact
		| get -o 0
  )
	if $host == null { error make "対象の Host を決められない" }
	let host_plan = $plan.hosts | key $host
	let hour = date now | into record | get hour
	let theme = $theme | default (if $hour in 6..17 { "light" } else { "dark" })
	let mode = if (
		 (($env.WAYLAND_DISPLAY? | default "") != "")
		 or (($env.DISPLAY? | default "") != "")
		 ) { "gui" } else { "tty" }
	let session = $session | default ($host_plan.autoSession | get $mode)
	let runtime_kind = if $nu.os-info.name == "macos" {
		"darwin"
	} else if $nu.os-info.name == "linux" and ("/etc/os-release" | path exists) and (open --raw /etc/os-release | str contains "ID=nixos") {
		"nixos"
	} else { null }
	if $runtime_kind == "nixos" and $system_session != null {
		error make "NixOS では、--system-session は使えない。--session を使う"
	}
	let system_session = $system_session | default $host_plan.defaultSession
	let effective_system_session = if $runtime_kind == "nixos" {
		$session
	} else {
		$system_session
	}
	let system = if $host_plan.system == null or $runtime_kind != $host_plan.system.kind {
		null
	} else {
		let identity = if $deployment != null {
			null
		} else if $explicit_host {
			read-identity
		} else {
			$host_identity
		}
		let identity_matches = $identity != null and (($plan.aliases | key $identity.host) == $host)
		let deployment = if $deployment != null {
			$deployment
		} else if $identity_matches {
			$identity.deployment
		} else {
			$host_plan.defaultDeployment
		}
		if $deployment == null {
			error make $"($host) の deployment を決められない。--deployment で名指す"
		}
		if $deployment not-in $host_plan.deployments {
			if $identity_matches {
				error make $"機器の identity にある deployment は、($host) に宣言されていない：($deployment)"
			}
			error make $"($host) に宣言されていない deployment：($deployment)"
		}
		let target = $host_plan.system.targets | key $deployment $theme $effective_system_session
		if $target == null {
			error make $"($host)/($deployment) に、この system の構成はない：kind=($host_plan.system.kind)、theme=($theme)、session=($effective_system_session)"
		}
		if $host_plan.system.kind == "nixos" and not $target.ready {
			error make $"まだ機器の報告がない deployment：($host)/($deployment)"
		}
		$target
	}
	let home = if $runtime_kind == "nixos" and $system != null {
		null
	} else {
		let target = $host_plan.home | key $account $theme $session
		if $target == null {
			error make $"($host) に、この Home の構成はない：account=($account)、theme=($theme)、session=($session)"
		}
		$target
	}
	let repository = pwd | path expand --strict
	let targets = if $runtime_kind == "nixos" and $system != null {
		[$system]
	} else {
		[$home $system] | compact
	}
	run-operation $repository $SOURCE $targets
}
