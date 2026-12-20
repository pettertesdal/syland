{ pkgs, ... }:

{
	programs = {
		zsh = {
			enable = true;
			enableCompletion = true;
			autosuggestion.enable = true;
			syntaxHighlighting.enable = true;
			shellAliases = {
				update = "sudo nixos-rebuild switch --flake $HOME/.syland#penguin-b";
			};
			history.size = 10000;
			history.ignoreAllDups = true;
			history.path = "$HOME/.zsh_history";
		};

		starship = {
			enable = true;

			settings = {
				add_newline = true;

				format = "$directory$git_branch$git_status$character";

				directory = {
					truncation_length = 3;
				};

				git_branch = {
					format = " [$branch]($style)";
				};

				character = {
					success_symbol = "[❯](bold green)";
					error_symbol = "[❯](bold red)";
				};
			};
		};

		direnv = {
			enable = true;
			nix-direnv.enable = true;
			enableZshIntegration = true;
		};

		fzf = {
			enable = true;
			enableZshIntegration = true;
		};

		zoxide = {
			enable = true;
			enableZshIntegration = true;
		};

		claude-code.enable = true;

		nix-search-tv.enable = true;
	};
# Companion helper for nix-search-tv: wraps its own nixpkgs.sh script
# under a short "ns" command.
	home.packages = [
		(pkgs.writeShellApplication {
		 name = "ns";
		 text = builtins.readFile "${pkgs.nix-search-tv.src}/nixpkgs.sh";
		 })
	];

	# direnv's own "lib" dir (direnv.lib above already deploys
	# nix-direnv's own snippet the same way, as direnv/lib/hm-nix-direnv.sh)
	# auto-sources every .sh file dropped in it for every .envrc, which is
	# how the `use_devenv` shell function a plain `use devenv` line needs
	# gets defined -- confirmed live this didn't exist before: a project
	# scaffolded by syland-context's `create` (home/syland-context.nix,
	# writes ".envrc" containing just "use devenv") failed with
	# "use_devenv: command not found" on `direnv allow`. devenv doesn't
	# ship this as a static file the way nix-direnv does (only a man
	# page) -- `devenv direnvrc` prints it dynamically, so this captures
	# that output at build time from the actual pinned devenv package,
	# rather than hand-copying a snippet that could drift from whatever
	# version is really installed.
	#
	# devenv's own snippet is itself "adapted from nix-direnv's own
	# direnvrc" (its own header comment says so) and keeps several of the
	# exact same internal helper names as nix-direnv's real direnvrc
	# (direnv/lib/hm-nix-direnv.sh, deployed separately above via
	# nix-direnv.enable) -- a real, confirmed-live collision: direnv loads
	# every direnv/lib/*.sh file for every .envrc regardless of which one
	# a given project's .envrc actually calls, and alphabetically
	# hm-nix-direnv.sh loads *after* hm-devenv.sh, so its same-named
	# functions silently overwrite devenv's own versions of them.
	# _nix_direnv_preflight was the first one found this way (never sets
	# DEVENV_BIN, so `use devenv` aborted with a cryptic "`: command not
	# found`"). _nix_import_env and _nix_export_or_unset are a second,
	# subtler case of the same collision: nix-direnv's _nix_import_env
	# treats its argument as a *file path* to eval (`[[ ! -e $profile_rc
	# ]] && return`), but devenv's use_devenv passes it the actual
	# env-script *content* as a string -- so once nix-direnv's version
	# wins the collision, that existence check is always false against a
	# multi-thousand-character string, and it silently no-ops instead of
	# applying the real environment. Net effect: direnv reports success
	# and exports a couple of devenv's own bookkeeping vars, but PATH,
	# DOTNET_ROOT, and everything else from the actual built shell never
	# gets applied -- confirmed live via a C# devenv project where dotnet
	# was simply missing from PATH despite no visible error. Renaming all
	# three of this file's own copies of these functions (definitions and
	# call sites) to something that can't collide fixes this without
	# touching the separately-owned nix-direnv file or depending on load
	# order at all.
	xdg.configFile."direnv/lib/hm-devenv.sh".source = pkgs.runCommand "hm-devenv-direnvrc" { } ''
		${pkgs.devenv}/bin/devenv direnvrc \
			| sed \
				-e 's/_nix_direnv_preflight/_devenv_nix_direnv_preflight/g' \
				-e 's/_nix_import_env/_devenv_nix_import_env/g' \
				-e 's/_nix_export_or_unset/_devenv_nix_export_or_unset/g' \
			> $out
	'';
}
