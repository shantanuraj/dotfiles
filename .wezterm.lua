-- Pull in the wezterm API
local wezterm = require("wezterm")

local act = wezterm.action
local mux = wezterm.mux

--- @param path string
--- @return string
local function basename(path)
	if path == nil or path == "" then
		return ""
	end

	path = tostring(path):gsub("^%a[%w+.-]*://[^/]*", ""):gsub("/$", "")

	if path == "" then
		return "/"
	end

	return path:match("([^/]+)$") or path
end

local startup_windows = {
	{
		workspace = "dev",
		fullscreen = true,
		tabs = {
			{ cwd = wezterm.home_dir .. "/.dotfiles", send_text = "nvim\n", activate = true },
			{ cwd = wezterm.home_dir .. "/dev/watercooler-labs/toggl-cli" },
			{ cwd = wezterm.home_dir .. "/dev/shantanuraj/podcst-web" },
			{ cwd = wezterm.home_dir .. "/dev/shantanuraj/sraj.me" },
		},
	},
	{
		workspace = "REKKI",
		tabs = {
			{
				cwd = wezterm.home_dir .. "/dev/rekki/buyer-app",
				send_text = "nvim\n",
				splits = { {} },
				activate = true,
			},
			{
				cwd = wezterm.home_dir .. "/dev/rekki/go",
				send_text = "nvim\n",
				splits = {
					{ cwd = wezterm.home_dir .. "/dev/rekki/go" },
				},
			},
		},
	},
}

local function spawn_startup_window(spec)
	local first_tab = spec.tabs[1]
	local tab, pane, window = mux.spawn_window({
		workspace = spec.workspace,
		cwd = first_tab.cwd,
	})
	local active_tab = first_tab.activate and tab or nil

	local function configure_tab(tab_spec, current_tab, current_pane)
		if tab_spec.send_text then
			current_pane:send_text(tab_spec.send_text)
		end

		for _, split in ipairs(tab_spec.splits or {}) do
			current_pane:split(split)
		end

		if tab_spec.activate then
			active_tab = current_tab
		end
	end

	configure_tab(first_tab, tab, pane)

	if spec.fullscreen then
		window:gui_window():toggle_fullscreen()
	end

	for i = 2, #spec.tabs do
		local tab_spec = spec.tabs[i]
		local next_tab, next_pane = window:spawn_tab({
			workspace = spec.workspace,
			cwd = tab_spec.cwd,
		})
		configure_tab(tab_spec, next_tab, next_pane)
	end

	if active_tab then
		active_tab:activate()
	end
end

wezterm.on("gui-startup", function()
	for _, spec in ipairs(startup_windows) do
		spawn_startup_window(spec)
	end
end)

-- WezTerm reloads the config on appearance changes. The mux has no GUI.
-- Keep the ANSI slots aligned with .config/nvim/lua/user/folio.lua.
local walnut = {
	bg = "#140F08",
	bar = "#1A160F",
	line = "#241F18",
	selection = "#384C4B",
	copper = "#EC9E73",
	ansi = { "#241F18", "#E78985", "#A6BB8C", "#D6AD66", "#8CB4CA", "#CAA0BB", "#88BDB0", "#D6CEC0" },
	brights = { "#A3988D", "#F39F9A", "#BBD09B", "#EAC37D", "#A6C9DD", "#DEB5D0", "#A0D3C7", "#EAE0D0" },
}
local linen = {
	bg = "#F3EFE5",
	bar = "#EBE5D9",
	line = "#EDE8DD",
	selection = "#C6D8D5",
	copper = "#984423",
	ansi = { "#EBE5D9", "#A43246", "#47613D", "#815311", "#39617B", "#7D4D6A", "#30655E", "#393632" },
	brights = { "#676157", "#8E223A", "#35552D", "#764508", "#214F70", "#73365F", "#165450", "#282723" },
}
local function palette_for(appearance)
	return appearance:find("Dark") and walnut or linen
end

local folio = palette_for(wezterm.gui and wezterm.gui.get_appearance() or "Dark")
local fg, muted, strong = folio.ansi[8], folio.brights[1], folio.brights[8]

wezterm.on("update-status", function(window)
	local workspace = window:active_workspace()
	local date = wezterm.strftime("%a %b %-d %H:%M")
	-- A running window can change appearance after this callback was registered.
	local colors = palette_for(window:get_appearance())

	window:set_right_status(wezterm.format({
		{ Foreground = { Color = colors.copper } },
		{ Text = workspace },
		{ Foreground = { Color = colors.brights[1] } },
		{ Text = " | " .. date .. " " },
	}))
end)

--- trim_prefix returns s with the prefix removed.
--- @param s string
--- @param prefix string
--- @return string
local function trim_prefix(s, prefix)
	local len = #s
	local plen = #prefix
	if len == 0 or plen == 0 or len < plen then
		return s
	elseif s == prefix then
		return ""
	elseif string.sub(s, 1, plen) == prefix then
		-- remove prefix
		return string.sub(s, plen + 1)
	end

	return s
end

local local_hostname = wezterm.hostname()

local function clean_host(host)
	if host == nil or host == "" then
		return nil
	end

	host = trim_prefix(host, "SSH to ")
	host = trim_prefix(host, "ssh://")
	host = host:gsub("/.*$", ""):gsub("^.*@", "")

	if host == "" or host == "local" or host == "local:" or host == "localhost" then
		return nil
	end

	return host
end

local function host_stem(host)
	if host == nil then
		return nil
	end

	return host:lower():match("^[^.]+") or host:lower()
end

local function is_local_host(host)
	local candidate = host_stem(host)
	local local_candidate = host_stem(local_hostname)
	return candidate ~= nil and local_candidate ~= nil and candidate == local_candidate
end

local function pane_host(pane)
	local cwd_host = pane.current_working_dir and clean_host(pane.current_working_dir.host)
	if cwd_host and not is_local_host(cwd_host) then
		return cwd_host
	end

	return clean_host(pane.domain_name)
end

wezterm.on("format-tab-title", function(tab)
	local pane = tab.active_pane
	local title = basename(pane.current_working_dir and pane.current_working_dir.file_path or pane.title)
	local host = pane_host(pane)

	if title == "" then
		title = basename(pane.title)
	end

	if host then
		title = host .. ":" .. title
	else
		title = trim_prefix(title, "local:")
	end

	if pane.is_zoomed then
		title = title .. " +"
	end

	return {
		{ Text = " " .. title .. " " },
	}
end)

wezterm.on("user-var-changed", function(window, pane, name, value)
	local overrides = window:get_config_overrides() or {}
	if name == "ZEN_MODE" then
		local incremental = value:find("+")
		local number_value = tonumber(value)
		if incremental ~= nil then
			while number_value > 0 do
				window:perform_action(wezterm.action.IncreaseFontSize, pane)
				number_value = number_value - 1
			end
			overrides.enable_tab_bar = false
		elseif number_value < 0 then
			window:perform_action(wezterm.action.ResetFontSize, pane)
			overrides.font_size = nil
			overrides.enable_tab_bar = true
		else
			overrides.font_size = number_value
			overrides.enable_tab_bar = false
		end
	end
	window:set_config_overrides(overrides)
end)

local config = {}

if wezterm.config_builder then
	config = wezterm.config_builder()
end

config.enable_kitty_keyboard = true
config.macos_fullscreen_extend_behind_notch = true
config.initial_cols = 160
config.initial_rows = 48
config.default_prog = { "/bin/zsh", "-l" }

config.colors = {
	foreground = fg,
	background = folio.bg,
	cursor_fg = folio.bg,
	cursor_bg = folio.copper,
	cursor_border = folio.copper,
	selection_fg = strong,
	selection_bg = folio.selection,
	split = muted,
	scrollbar_thumb = muted,
	ansi = folio.ansi,
	brights = folio.brights,
	tab_bar = {
		background = folio.bar,
		active_tab = { bg_color = folio.bg, fg_color = strong, intensity = "Bold" },
		inactive_tab = { bg_color = folio.bar, fg_color = muted },
		inactive_tab_hover = { bg_color = folio.line, fg_color = fg, italic = true },
		new_tab = { bg_color = folio.bar, fg_color = muted },
		new_tab_hover = { bg_color = folio.line, fg_color = folio.copper },
	},
}
config.default_cursor_style = "SteadyBlock"
config.window_background_opacity = 1.0
config.text_background_opacity = 1.0
config.inactive_pane_hsb = { saturation = 1.0, brightness = 0.9 }

config.default_workspace = "dev"
config.font = wezterm.font("Berkeley Mono")
config.term = "wezterm"
config.font_size = 14.0
-- Give Berkeley Mono's undercurls room to dip without clipping at the cell edge.
config.underline_position = "40%"
config.use_fancy_tab_bar = false
config.tab_bar_at_bottom = true
config.tab_max_width = 24
config.show_tab_index_in_tab_bar = false
config.show_new_tab_button_in_tab_bar = false
config.window_frame = {
	font_size = 14.0,
	active_titlebar_bg = folio.bar,
	inactive_titlebar_bg = folio.bar,
}
config.window_padding = {
	left = 0,
	right = 0,
	top = 0,
	bottom = 0,
}
config.bold_brightens_ansi_colors = false
config.keys = {
	{
		key = "w",
		mods = "SUPER",
		action = act.ShowLauncherArgs({
			flags = "FUZZY|WORKSPACES",
		}),
	},
	{
		key = "l",
		mods = "SUPER|SHIFT",
		action = act.SwitchWorkspaceRelative(1),
	},
	{
		key = "a",
		mods = "SUPER|SHIFT",
		action = act.SwitchWorkspaceRelative(1),
	},
	{
		key = "r",
		mods = "SUPER|SHIFT",
		action = act.RotatePanes("Clockwise"),
	},
	{
		key = "f",
		mods = "SUPER|SHIFT",
		action = act.QuickSelect,
	},
	{
		key = "f",
		mods = "SUPER",
		action = act.Search("CurrentSelectionOrEmptyString"),
	},
	{
		key = "g",
		mods = "SUPER",
		action = act.ActivateCopyMode,
	},
	{ key = "a", mods = "ALT", action = act.ShowLauncher },
	{ key = " ", mods = "ALT", action = act.ShowTabNavigator },
	{ mods = "SUPER", key = "d", action = act.SplitHorizontal({ domain = "CurrentPaneDomain" }) },
	{ mods = "SUPER|SHIFT", key = "d", action = act.SplitVertical({ domain = "CurrentPaneDomain" }) },
	{ key = "[", mods = "SUPER", action = act.ActivatePaneDirection("Prev") },
	{ key = "]", mods = "SUPER", action = act.ActivatePaneDirection("Next") },
	{ key = "e", mods = "SUPER", action = act.ActivatePaneDirection("Next") },
	{ key = "e", mods = "SUPER|SHIFT", action = act.ActivatePaneDirection("Prev") },
	-- Maximize current pane
	{ key = "z", mods = "SUPER", action = act.TogglePaneZoomState },
	{
		key = "Enter",
		mods = "SUPER|SHIFT",
		action = act.TogglePaneZoomState,
	},
	{ key = "UpArrow", mods = "SHIFT", action = act.ScrollToPrompt(-1) },
	{ key = "DownArrow", mods = "SHIFT", action = act.ScrollToPrompt(1) },
}
config.mouse_bindings = {
	{
		event = { Down = { streak = 3, button = "Left" } },
		action = act.SelectTextAtMouseCursor("SemanticZone"),
		mods = "NONE",
	},
}

--- @generic T
--- @param dst T[]
--- @param ... T[]
--- @return T[]
local function list_extend(dst, ...)
	for _, list in ipairs({ ... }) do
		for _, v in ipairs(list) do
			table.insert(dst, v)
		end
	end
	return dst
end

local accept_pattern = {
	Multiple = {
		{ CopyMode = "ClearSelectionMode" },
		{ CopyMode = "AcceptPattern" },
	},
}
local clear_pattern = {
	Multiple = {
		{ CopyMode = "ClearPattern" },
		{ CopyMode = "ClearSelectionMode" },
		{ CopyMode = "AcceptPattern" },
	},
}

if not wezterm.gui then
	return config
end

local key_tables = wezterm.gui.default_key_tables()

list_extend(key_tables.copy_mode, {
	{ key = "/", action = { Search = { CaseInSensitiveString = "" } } },
	{ key = "n", action = { CopyMode = "NextMatch" } },
	{ key = "n", mods = "SHIFT", action = { CopyMode = "PriorMatch" } },
	{ key = "c", mods = "CTRL", action = clear_pattern },
	{
		key = "y",
		action = {
			Multiple = {
				{ CopyTo = "PrimarySelection" },
				{ CopyMode = "Close" },
			},
		},
	},
	{
		key = "[",
		mods = "NONE",
		action = act.CopyMode("MoveBackwardSemanticZone"),
	},
	{
		key = "]",
		mods = "NONE",
		action = act.CopyMode("MoveForwardSemanticZone"),
	},
})
list_extend(key_tables.search_mode, {
	{ key = "Enter", action = accept_pattern },
	{ key = "c", mods = "CTRL", action = clear_pattern },
})

config.key_tables = key_tables

return config
