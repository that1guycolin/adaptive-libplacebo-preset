--[[--
DO NOT MODIFY THIS FILE DIRECTLY.
Use the included `adaptive_libplacebo_preset.conf` file.
--]]

--- Adaptive Libplacebo Preset
-- script: adaptive_libplacebo_preset
-- usage: mpv plugin to set 'libplacebo-opts=preset' based on frame drops.
-- author: Colin Loeffler (that1guycolin)
-- license: MIT
-- copyright: 2026 Colin Loeffler

--- Options the user can change in script-opts.
-- Linux/MacOS- "~/.config/mpv/script-opts/adaptive_libplacebo_preset.conf".
-- Windows- "%APPDATA%\mpv\script-opts\adaptive_libplacebo_preset.conf"
-- All durations are in seconds
local opts = {
  adaptive_switch = true, -- (bool) whether to run frame drop check

  initial_preset = "high_quality_plus", -- (string) initial preset for standard videos
  initial_high_res_preset = "fast_plus", -- (string) initial preset for high resolution videos

  show_osd = true, -- (bool) display on-screen messages?
  osd_duration = 2.0, -- (float) how long on-screen messages remain on screen

  check_interval = 3.0, -- (float) how often to check for frame drops
  startup_grace = 5.0, -- (float) how long to wait after video starts to begin checking for frame drops
  seek_grace = 3.0, -- (float) how long to wait after seeking to resume checking for frame drops
  switch_cooldown = 10.0, -- (float) how long to wait after preset changes to resume checking for frame drops

  downgrade_threshold = 8, -- (int) number of frames allowed in one 'check-interval' before triggering switch
}

--- Variable Definitions
local mp = require("mp")
local msg = require("mp.msg")
local options = require("mp.options")
options.read_options(opts, "adaptive_libplacebo_preset", true)

--- High quality preset using ewa_lanczos4sharpest for upscaling & mitchell for downscaling.
local high_quality_plus = {
  "preset=high_quality",
  "upscaler=ewa_lanczos4sharpest",
  "downscaler=mitchell",
}

--- High quality preset.
local high_quality = {
  "preset=high_quality",
}

--- Default preset using ewa_lanczos for upscaling & gaussian for downscaling.
-- Also uses debanding.
local default_plus = {
  "preset=default",
  "upscaler=ewa_lanczos",
  "downscaler=gaussian",
  "deband=yes",
}

--- Default preset.
local default = {
  "preset=default",
}

--- Fast preset using gaussian for upscaling & hermite for downscaling.
-- Also sets deband to yes.
local fast_plus = {
  "preset=fast",
  "upscaler=gaussian",
  "downscaler=hermite",
  "deband=yes",
}

--- Fast preset.
local fast = {
  "preset=fast",
}

--- Define the six PRESET options.
-- The three built-in `libplacebo-opts=preset` values & a `plus` variations for each.
local PRESETS = {
  high_quality_plus = high_quality_plus,
  high_quality = high_quality,
  default_plus = default_plus,
  default = default,
  fast_plus = fast_plus,
  fast = fast,
}

local current = nil
local last_decoder_drops = nil
local last_vo_drops = nil
local ignore_until = 0.0
local cooldown_until = 8.0

--- Return the current time in seconds.
-- treturn: number current time in seconds
local function now()
  return mp.get_time()
end

--- Display text onscreen.
-- string: text message to display
local function osd(text)
  if opts.show_osd then
    mp.osd_message(text, opts.osd_duration)
  end
end

--- Return an entry from the mpv properties table as a number.
-- string: prop property to query
local function property_num(prop)
  local v = mp.get_property_number(prop)
  if v == nil then
    return 0
  end
  return v
end

--- Record the current frame-drop count (so the next check measures only new drops).
local function reset_counters()
  last_decoder_drops = property_num("decoder-frame-drop-count")
  last_vo_drops = property_num("frame-drop-count")
end

--- Set `libplacebo_opts=preset` & related values.
-- string: preset_name one of the six fields in 'PRESET'
local function set_libplacebo_bundle(preset_name)
  for _, opt in ipairs(PRESETS[preset_name]) do
    mp.commandv("change-list", "libplacebo-opts", "set", opt)
  end
end

--- Unset the custom values when switching out of a 'plus' preset.
local function unset_preset()
  if current == high_quality_plus then
    mp.commandv("change-list", "libplacebo-opts", "remove", "upscaler")
    mp.commandv("change-list", "libplacebo-opts", "remove", "downscaler")
  elseif current == (default_plus or fast_plus) then
    mp.commandv("change-list", "libplacebo-opts", "remove", "upscaler")
    mp.commandv("change-list", "libplacebo-opts", "remove", "downscaler")
    mp.commandv("change-list", "libplacebo-opts", "remove", "upscaler")
    mp.commandv("change-list", "libplacebo-opts", "remove", "deband")
  end
end

--- Apply a libplacebo preset and update internal state, cooldown, and osd.
-- string: preset one of the six fields in 'PRESETS'
-- string: reason (optional) explanation of why the preset is changing
local function set_libplacebo_opts(preset_name, reason)
  unset_preset()
  set_libplacebo_bundle(preset_name)
  current = preset_name

  cooldown_until = now() + opts.switch_cooldown
  reset_counters()

  local disp_txt = "libplacebo preset: " .. preset_name
  if reason then
    disp_txt = disp_txt .. " (" .. reason .. ")"
  end
  osd(disp_txt)
  msg.info("[adaptive_libplacebo_preset] " .. disp_txt)
end

--- Check frame drop counts and downgrade preset if threshold is exceeded.
local function framedrop_downgrade()
  if mp.get_property("path") == nil then
    return
  end

  if
    now() < ignore_until
    or now() < cooldown_until
    or mp.get_property_bool("pause")
    or mp.get_property_bool("seeking")
  then
    reset_counters()
    return
  end

  local decoder = property_num("decoder-frame-drop-count")

  local vo = property_num("frame-drop-count")

  if last_decoder_drops == nil or last_vo_drops == nil then
    last_decoder_drops = decoder
    last_vo_drops = vo
    return
  end

  local delta_decoder = math.max(0.0, decoder - last_decoder_drops)
  local delta_vo = math.max(0.0, vo - last_vo_drops)
  local delta_total = delta_decoder + delta_vo

  last_decoder_drops = decoder
  last_vo_drops = vo

  if delta_total >= opts.downgrade_threshold then
    if current == "high_quality_plus" then
      set_libplacebo_opts("high_quality", "frame_drops")
    elseif current == "high_quality" then
      set_libplacebo_opts("default_plus", "frame_drops")
    elseif current == "default_plus" then
      set_libplacebo_opts("default", "frame_drops")
    elseif current == "default" then
      set_libplacebo_opts("fast_plus", "frame_drops")
    elseif current == "fast_plus" then
      set_libplacebo_opts("fast", "frame_drops")
    end
  end
end

---  Apply initial preset based on video resolution.
local function set_initial_preset()
  local length = property_num("video-out-params/l") or property_num("length")
  local width = property_num("video-out-params/w") or property_num("width")

  if length == 0 or width == 0 then
    set_libplacebo_opts("high_quality_plus", "initial resolution fallback")
  elseif (width >= length and length >= 2000) or (length >= width and width >= 2000) then
    set_libplacebo_opts(opts.initial_high_res_preset, "initial high-resolution profile")
  else
    set_libplacebo_opts(opts.initial_preset, "initial standard profile")
  end
end

--- Set initial preset and start grace timer.
local function on_file_loaded()
  set_initial_preset()
  if opts.adaptive_switch then
    ignore_until = now() + opts.startup_grace
    cooldown_until = 0
    reset_counters()
  end
end

--- Extend grace period and reset drop counters.
local function on_seek()
  ignore_until = math.max(ignore_until, now() + opts.seek_grace)

  reset_counters()
end

--- Helper function that creates keybindings for manually setting libplacebo-opts preset.
-- string: key in the `input.conf` style
-- string: name
-- string: preset one of the six preset values
local function bind_preset(key, name, preset)
  mp.add_key_binding(key, name, function()
    set_libplacebo_opts(preset, "manually set by user")
  end)
end

bind_preset("alt+1", "preset_high_plus", "high_quality_plus")
bind_preset("alt+2", "preset_high", "high_quality")
bind_preset("alt+3", "preset_default_plus", "default_plus")
bind_preset("alt+4", "preset_default", "default")
bind_preset("alt+5", "preset_fast_plus", "fast_plus")
bind_preset("alt+6", "preset_fast", "fast")

mp.register_event("file-loaded", on_file_loaded)
if opts.adaptive_switch then
  mp.register_event("seek", on_seek)
  mp.add_periodic_timer(opts.check_interval, framedrop_downgrade)
end
