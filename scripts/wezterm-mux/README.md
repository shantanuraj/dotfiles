# Persistent WezTerm mux servers

Keep server and client versions aligned. These services run the mux server in
foreground mode so the supervisor owns its lifecycle and restarts it on exit.
They use `--skip-config` to avoid GUI-only settings and startup hooks in
`~/.wezterm.lua`; the default login shell and default private Unix socket are
used. No TCP listener or firewall change is needed: connect over SSH.

Restarting a mux server loses its panes. Before replacing an unmanaged daemon,
check both commands and only stop it when there are no active sessions:

```sh
wezterm -n cli --prefer-mux --no-auto-start list
wezterm -n cli --prefer-mux --no-auto-start list-clients
```

## Automatic Mac routing

On both Macs, add this at the top of `~/.ssh/config`, replacing any old
`Host mba-2` and `Host mbp-5` blocks:

```sshconfig
Include ../.dotfiles/scripts/wezterm-mux/ssh-config

Host *
# Existing SSH configuration follows.
```

The include path is relative to `~/.ssh`; unlike `~` expansion in an Include,
this works with both OpenSSH and the installed WezTerm parser.

From `mbp-5`, connect with `ssh mba-2` or `wezterm connect SSHMUX:mba-2`.
From `mba-2`, use `ssh mbp-5` or `wezterm connect SSHMUX:mbp-5`.
The shared proxy tries the same routes for either short name:

1. `<name>.local` (local-network mDNS)
2. `<name>.cuscus-vibe.ts.net` (one Tailscale account)
3. `<name>.auxois-tet.ts.net` (the other Tailscale account)

Both tailnet names for a given host refer to the same Mac; which resolves depends on the active
Tailscale account. Each attempt has a two-second deadline covering DNS and TCP
connection. The first successful socket is passed directly to SSH, without a
second connection or a long-running relay. This requires Python 3 at
`/usr/bin/python3`, Unix file-descriptor passing, and `ProxyUseFDpass` support
(present in OpenSSH and WezTerm `20260117-154428-05343b38`). All three full names
remain direct SSH routes, bypassing fallback.

The SSH identity stays `mba-2` or `mbp-5` regardless of the route. Add each short
name to that Mac's **already verified** entry in `~/.ssh/known_hosts`; do not
disable host-key checking or blindly trust a key from a new network. The setup
reused each Mac's existing ED25519 key, verified against its host public key
and matching across its three full names. A wrong host
key fails authentication rather than silently trying a different route.

Selection happens per connection, not during an existing session. Reconnect
after switching networks; mux panes remain on the Mac. To inspect the route
without authenticating, or run the routing tests:

```sh
/usr/bin/python3 ~/.dotfiles/scripts/wezterm-mux/mac-ssh-proxy.py mba-2 --print-route
/usr/bin/python3 ~/.dotfiles/scripts/wezterm-mux/mac-ssh-proxy.py mbp-5 --print-route
/usr/bin/python3 -B -m unittest discover -s ~/.dotfiles/scripts/wezterm-mux -p test_mac_ssh_proxy.py -v
```

## Linux (systemd user service)

Install matching `wezterm` and `wezterm-mux-server` binaries in `~/.cargo/bin`.
From this directory:

```sh
install -Dm644 wezterm-mux-server.service ~/.config/systemd/user/wezterm-mux-server.service
sudo loginctl enable-linger "$USER"
systemctl --user daemon-reload
systemctl --user enable --now wezterm-mux-server.service
systemctl --user status wezterm-mux-server.service
journalctl --user -u wezterm-mux-server.service -n 50
```

Lingering starts the user manager at boot and keeps it alive after SSH logout.
The default socket is `$XDG_RUNTIME_DIR/wezterm/sock` (normally
`/run/user/$(id -u)/wezterm/sock`).

## macOS (launchd daemon, running as shantanu)

Install WezTerm at `/Applications/WezTerm.app`. This plist is intentionally
specific to the `shantanu` account. It runs without a GUI login, as an
unprivileged user even though the service definition is installed by root.
From this directory:

```sh
mkdir -p ~/.local/state/wezterm
chmod 700 ~/.local/state/wezterm
touch ~/.local/state/wezterm/mux.stdout.log ~/.local/state/wezterm/mux.stderr.log
chmod 600 ~/.local/state/wezterm/mux.*.log
plutil -lint local.wezterm-mux-server.shantanu.plist
sudo install -o root -g wheel -m 644 local.wezterm-mux-server.shantanu.plist /Library/LaunchDaemons/
sudo launchctl enable system/local.wezterm-mux-server.shantanu
sudo launchctl bootstrap system /Library/LaunchDaemons/local.wezterm-mux-server.shantanu.plist
sudo launchctl print system/local.wezterm-mux-server.shantanu
```

The socket is `~/.local/share/wezterm/sock`. A FileVault-protected Mac still
requires disk unlock after a reboot. Logs are in `~/.local/state/wezterm/`.

## Build the matching Linux CLI and mux server

For the installed `20260117-154428-05343b38` macOS client, use the same source
revision rather than today's moving nightly. Requires Rust, a C/C++ toolchain,
CMake, pkg-config and OpenSSL development headers.

```sh
git init wezterm-build
cd wezterm-build
git remote add origin https://github.com/wezterm/wezterm.git
git fetch --depth 1 origin 05343b387085842b434d267f91b6b0ec157e4331
git checkout --detach FETCH_HEAD
git submodule update --init --recursive --depth 1
cargo build --release --locked -j 6 -p wezterm -p wezterm-mux-server
install -Dm755 target/release/wezterm ~/.cargo/bin/wezterm
install -Dm755 target/release/wezterm-mux-server ~/.cargo/bin/wezterm-mux-server
```

## Verify

From a fresh SSH connection, use `--prefer-mux` so a running GUI cannot mask a
broken background server, and `--no-auto-start` so the test cannot start it:

```sh
wezterm -n cli --prefer-mux --no-auto-start list --format json
```

To remove autostart on Linux: `systemctl --user disable --now wezterm-mux-server`.
On macOS: `sudo launchctl bootout system/local.wezterm-mux-server.shantanu`, then
remove only `/Library/LaunchDaemons/local.wezterm-mux-server.shantanu.plist`.
Both operations stop any panes hosted by the service.
