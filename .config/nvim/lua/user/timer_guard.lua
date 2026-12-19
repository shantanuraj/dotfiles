-- A blocking prompt can stop vim.schedule callbacks from running while libuv
-- timers keep firing. These plugins poll current state, so stale ticks add no value.
local timer_sources = {
  "/lualine.nvim/lua/lualine/utils/utils.lua",
  "/vim-illuminate/lua/illuminate/engine.lua",
  "/fidget.nvim/lua/fidget/poll.lua",
}

local function is_poll_timer(fn)
  if type(fn) ~= "function" then
    return false
  end
  local source = debug.getinfo(fn, "S").source
  for _, suffix in ipairs(timer_sources) do
    if vim.endswith(source, suffix) then
      return true
    end
  end
  return false
end

local schedule_wrap = vim.schedule_wrap
vim.schedule_wrap = function(fn)
  local wrapped = schedule_wrap(fn)
  if not is_poll_timer(fn) then
    return wrapped
  end

  -- Each timer gets its own slot. Clear it before calling fn, even if fn errors.
  local pending = false
  local function tick()
    pending = false
    fn()
  end

  return function(...)
    -- libuv timer callbacks have no arguments. Never discard events carrying data.
    if select("#", ...) > 0 then
      return wrapped(...)
    end
    if not pending then
      pending = true
      vim.schedule(tick)
    end
  end
end
