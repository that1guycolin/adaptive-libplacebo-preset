# Adaptive Libplacebo Preset

This script for the MPV media player adaptively adjusts the **libplacebo**
preset (libplacebo_opts=preset) based on frame drop telemetry, ensuring smooth
playback while maximizing video quality.

## Libplacebo Presets

- **high-quality-plus**: libplacebo's built-in `high_quality` preset, with
  `upscaler` and `downscaler` set to `ewa_lanczossharp`.
- **high-quality**: libplacebo's built-in `high_quality` preset.
- **default-plus**: libplacebo's built-in `default` preset, with `upscaler` and
  `downscaler` set to `ewa_lanczos`.
- **default**: libplacebo's built-in `default` preset.
- **fast-plus**: libplacebo's built-in `fast` preset, with `upscaler` and
  `downscaler` set to `gaussian`.
- **fast**: libplacebo's built-in `fast` preset.

## Requirements

[Mpv media player](https://mpv.io/) built with libplacebo and lua support (the
version installed via your package manager almost certainly meets these
criteria).

## Custom Options

You can modify the following settings using the included
*adaptive-libplacebo-preset.conf* file:

- **adaptive_switch** (bool): Enable or disable adaptive switching.
- **initial_preset** (str): Preset for standard videos.
- **initial_high_res_preset** (str): Preset for high resolution videos.
- **show_osd** (bool): Display on-screen messages.
- **osd_duration** (float): Duration of on-screen messages.
- **check_interval** (float): Interval for frame drop checks.
- **startup_grace** (float): Grace period after video start.
- **seek_grace** (float): Grace period after seeking.
- **switch_cooldown** (float): Cooldown period after preset changes.
- **downgrade_threshold** (int): Threshold for frame drops before switching
  presets.

## Usage

1. Place the *adaptive-libplacebo-preset.lua* script in your MPV scripts
   directory.
   - **Unix/MacOS**: ~/.config/mpv/scripts
   - **Windows**: %APPDATA%\mpv\scripts
2. Place the *adaptive-libplacebo-preset.conf* configuration file in your MPV
   script options directory.
   - **Unix/MacOS**: ~/.config/mpv/script-opts
   - **Windows**: %APPDATA%\mpv\script-opts
3. Load an MPV video and observe the on-screen messages and logs for preset
   switches.

## Key Bindings

By default, the various presets are bound to `alt+[1-6]`. To change these
bindings, add:

```input.conf
[key] script-message-to adaptive-libplacebo-preset [preset]
```

where `[key]` is the desired key and `[preset]` is one of preset_high_plus,
preset_high, preset_default_plus, preset_default, preset_fast_plus, or
preset_fast.

## License

MIT License - Copyright (c) 2026 Colin Loeffler
