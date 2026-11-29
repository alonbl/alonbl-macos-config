local wezterm = require 'wezterm'
local act = wezterm.action
local config = wezterm.config_builder()

-- theme = Flexoki Dark
config.color_scheme = 'flexoki-dark'

-- font size (default 12)
config.font_size = 13.0

-- font-feature = -calt, -liga, -dlig
config.harfbuzz_features = { 'calt=0', 'liga=0', 'dlig=0' }

-- selection-word-chars (double-click word boundaries)
config.selection_word_boundary = " \t\n'\"│`|:,()[]{}<>$"
config.send_composed_key_when_left_alt_is_pressed = false
config.send_composed_key_when_right_alt_is_pressed = false
config.bidi_enabled = true
config.bidi_direction = "LeftToRight"

-- clipboard-paste-protection = false
-- (WezTerm has no paste-confirmation prompt, so nothing to disable)

config.mouse_bindings = {
  -- copy-on-select = clipboard
  {
    event = { Up = { streak = 1, button = 'Left' } },
    mods = 'NONE',
    action = act.CompleteSelectionOrOpenLinkAtMouseCursor 'ClipboardAndPrimarySelection',
  },
  -- right-click-action = paste
  {
    event = { Down = { streak = 1, button = 'Right' } },
    mods = 'NONE',
    action = act.PasteFrom 'Clipboard',
  },
}

-- Show the current directory (with ~ for home) in tab and window titles
local home = os.getenv('HOME') or ''

local function cwd_of(pane)
  local cwd = pane.current_working_dir
  if not cwd then return nil end
  local path
  if type(cwd) == 'userdata' then
    path = cwd.file_path
  else
    path = tostring(cwd):gsub('^file://[^/]*', '')
  end
  if home ~= '' and path:sub(1, #home) == home then
    path = '~' .. path:sub(#home + 1)
  end
  return path
end

-- Folder, plus the running program's title when it isn't just the shell
local shells = { zsh = true, bash = true, fish = true, sh = true, login = true }

local function title_for(pane)
  local path = cwd_of(pane)
  local proc = (pane.foreground_process_name or ''):match('([^/]+)$') or ''
  if not path then return pane.title end
  -- Just the last folder name; '~' for home, '/' for root
  local folder = path:match('([^/]+)/?$') or path
  if shells[proc] or pane.title == '' then return folder end
  return folder .. ' · ' .. pane.title
end

wezterm.on('format-tab-title', function(tab, tabs, panes, cfg, hover, max_width)
  return ' ' .. title_for(tab.active_pane) .. ' '
end)

wezterm.on('format-window-title', function(tab, pane, tabs, panes, cfg)
  return title_for(pane)
end)

config.tab_max_width = 60

-- Cmd+T: open the new tab right after the current one, in the same folder
config.keys = {
  {
    key = 'phys:T',
    mods = 'CMD',
    action = wezterm.action_callback(function(window, pane)
      local mux_window = window:mux_window()
      local current_index = 0
      for _, info in ipairs(mux_window:tabs_with_info()) do
        if info.is_active then current_index = info.index end
      end

      local cwd = pane:get_current_working_dir()
      local tab = mux_window:spawn_tab { cwd = cwd and cwd.file_path or nil }
      tab:activate()
      window:perform_action(act.MoveTab(current_index + 1), tab:active_pane())
    end),
  },
  { key = 'LeftArrow',  mods = 'CMD', action = act.SendString('\x1bOH') }, -- Home
  { key = 'RightArrow', mods = 'CMD', action = act.SendString('\x1bOF') }, -- End
  { key = 'LeftArrow',  mods = 'ALT', action = act.SendString('\x1b[1;5D') },
  { key = 'RightArrow', mods = 'ALT', action = act.SendString('\x1b[1;5C') },
  -- Ctrl+Shift+Left/Right: move the current tab left or right
  { key = 'LeftArrow',  mods = 'CTRL|SHIFT', action = act.MoveTabRelative(-1) },
  { key = 'RightArrow', mods = 'CTRL|SHIFT', action = act.MoveTabRelative(1) },
}

return config
