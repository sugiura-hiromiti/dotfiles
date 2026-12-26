if (sys host | get name) == "Darwin" {
	$env.PATH = (
		($env.PATH? | default [] | if ($in | describe) == "string" { $in | split row (char esep) } else { $in })
		| prepend ([
			"/run/current-system/sw/bin"
			"/nix/var/nix/profiles/default/bin"
			$"($env.HOME)/.nix-profile/bin"
			$env.XDG_BIN_HOME?
		] | compact)
	)
}
$env.path = ($env.path | prepend $'($env.HOME)/.cargo/bin')
$env.config.hooks.env_change.PWD = ( $env.config.hooks.env_change.PWD? | default [] | append { code: { |_,_|
	let rslt = s
	print $rslt
}} )
$env.config.max_last_result_size = 10MB
alias n = nvim
alias e = emacsclient -n -r
alias wh = which -a
def hour [] {
	date now | format date '%H' | into int
}
def auto_theme [] {
	hour | if 5 < $in and 18 > $in { set_theme light } else { set_theme dark }
}
def "set_theme dark" [] { noctalia msg theme-mode-set dark }
def "set_theme light" [] { noctalia msg theme-mode-set light }
def --wrapped u [...args: string] {
	use std/dirs
	let flake_roots = (
		[
			$env.DOTFILES_REPOSITORY?
			($env.XDG_CONFIG_HOME? | if $in != null { $in | path join nix })
		]
		| compact
		| where {|candidate| (($'($candidate)/flake.nix' | path type) == "file") }
	)
	if ($flake_roots | is-empty) {
		error make {msg: "could not find dotfiles flake"}
	}
	let flake_root = $flake_roots | first
	# TODO: 本当に今も必要か
	let current_nix_config = $env.NIX_CONFIG? | default ""
	let update_nix_config = (
		[$current_nix_config "access-tokens ="]
		| where {|line| $line != "" }
		| str join (char nl)
	)
	dirs add $flake_root
	try {
		with-env { NIX_CONFIG: $update_nix_config } {
			sudo -v
			nix run --no-write-lock-file .#update -- ...$args
		}
	} catch {|err|
		dirs drop
		error make $err
	}
	dirs drop
}
def s [glob?] {
	let glob = $glob | default "."
	ls -al $glob | select type name mode size num_links modified
}
