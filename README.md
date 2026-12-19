# dotfiles

### Setup

```sh
# Just sets up the symlinks
./symlink.sh
```

To setup symlinks, and install tmux plugins

```sh
./setup.sh
```

In neovim run

```
Copilot setup
```

### Folio

WezTerm follows the system appearance. Local Neovim, tmux and Pi follow the
terminal background: **Linen** for light terminals and **Walnut** for dark ones.

| Role | Linen | Walnut |
| --- | --- | --- |
| Background / text | `#F3EFE5` / `#393632` | `#140F08` / `#D6CEC0` |
| Comments / emphasis | `#676157` / `#282723` | `#A3988D` / `#EAE0D0` |
| Cursor / selection | `#984423` / `#C6D8D5` | `#EC9E73` / `#384C4B` |

- **WezTerm:** `.wezterm.lua` sets the ANSI palette, cursor, tabs and workspace
  status. Reload Configuration if the window hasn't picked up the change.
- **Neovim:** restart to load `folio`. Zenbones supplies the syntax styles,
  including italic comments and strings, bold keywords and colored diagnostic
  undercurls. Lualine follows `:set background=light` or `:set background=dark`
  if you want to override detection. `nvim-remote` still uses Nordbones.
  Keep the terminal colors in `.config/nvim/lua/user/folio.lua` and WezTerm in sync.
- **tmux:** `Ctrl-a r` reloads the config. `.config/tmux/themes/folio.tmux` uses
  tmux 3.8's per-client theme colors. Unknown backgrounds default to Walnut.

### Pi

`./symlink.sh` links both theme files under `~/.pi/agent/themes/`. Restart Pi
or run `/reload` to pick up the `folio-linen/folio-walnut` pair. You can also
choose either theme in `/settings`. Unpainted areas use the terminal background.
The previous `zenbones` theme remains available.

Check both themes against the installed Pi schema and runtime, including automatic
selection, truecolor and 256-color output, thinking borders and HTML exports:

```sh
node scripts/check-pi-folio.mjs
# Optional argument: path to an installed @earendil-works/pi-coding-agent package.
```

Install forked `pi` from [here](https://github.com/shantanuraj/pi),
run `scripts/install-local-pi.sh`.
Run `pi update --extensions` to install the packages listed in
`settings.json`.
