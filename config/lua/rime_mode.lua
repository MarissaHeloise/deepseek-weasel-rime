-- rime_mode.lua - publish the *actual* ascii_mode of this Rime session for
-- RimeHint's 中 / 英 mode badge. Read-only with respect to Rime's state: it
-- only observes the option after ascii_composer has processed each key and
-- mirrors it to a tiny file in the Rime user directory (ime_mode.txt).
--
-- Enable by adding the line
--     - lua_processor@*rime_mode
-- to engine/processors *after* `- ascii_composer` in rime_ice.schema.yaml.
-- If Lua or the file write fails, typing is unaffected (all calls are guarded).

local M = {}

local function mode_file_path()
  local rime_api = rawget(_G, "rime_api")
  if not rime_api then return nil end
  local ok_dir, dir = pcall(function() return rime_api:get_user_data_dir() end)
  if not ok_dir or type(dir) ~= "string" or dir == "" then return nil end
  local sep = dir:find("\\") and "\\" or "/"
  if dir:sub(-1) ~= sep then dir = dir .. sep end
  return dir .. "ime_mode.txt"
end

local function publish(env, force)
  local ok, ctx = pcall(function() return env.engine.context end)
  if not ok or not ctx then return end
  local ok_opt, ascii = pcall(function() return ctx:get_option("ascii_mode") end)
  if not ok_opt then return end
  local value = ascii and "en" or "zh"
  if not force and env.rime_hint_mode == value then return end
  env.rime_hint_mode = value
  local path = env.rime_hint_path
  if not path then return end
  pcall(function()
    local fd = io.open(path, "w")
    if fd then
      fd:write(value)
      fd:close()
    end
  end)
end

function M.init(env)
  env.rime_hint_path = mode_file_path()
  publish(env, true)
end

-- Returning 2 (kNoop) lets the key continue to the remaining processors.
function M.func(key, env)
  publish(env, false)
  return 2
end

return M
