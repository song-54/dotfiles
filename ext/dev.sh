XDG_CONFIG_HOME="$HOME/.config"

dot_cargo() {
	default=true
	# https://rust-lang.org/tools/install/
	install() {
		curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
		ln -s $DOT_DIR_R/cargo.toml $HOME/.cargo/config.toml
		source $HOME/.cargo/env
	}
}

dot_bun() {
	default=true
	# https://bun.com/docs/installation
	install() {
		curl -fsSL https://bun.com/install | bash
		ln -s $DOT_DIR_R/bunfig.toml $XDG_CONFIG_HOME/.bunfig.toml
		export PATH="$HOME/.bun/bin:$PATH"
	}
}

dot_uv() {
	default=true
	# https://docs.astral.sh/uv/getting-started/installation/
	install() {
		curl -LsSf https://astral.sh/uv/install.sh | sh
		ln -s $DOT_DIR_R/uv.toml $XDG_CONFIG_HOME/uv.toml
	}
}

dot_config_gem() {
	default=true
	link $DOT_DIR_R/gemrc $HOME/.gemrc
}

dot_config_pip() {
	default=true
	link $DOT_DIR_R/pip.conf $XDG_CONFIG_HOME/pip/pip.conf
}

dot_config_npmrc() {
	default=true
	link $DOT_DIR_R/npmrc $XDG_CONFIG_HOME/.npmrc
}

dot_config_pnpm() {
	link $DOT_DIR_R/pnpm.yaml $XDG_CONFIG_HOME/pnpm/config.yaml
}
