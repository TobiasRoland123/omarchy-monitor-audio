# omarchy-monitor-audio

Direct hardware speaker volume control for HDMI/DisplayPort monitors on [Omarchy](https://omarchy.org/) via DDC/CI (`ddcutil`).

When an external monitor with built-in speakers is selected as your audio output, HDMI/DP doesn't sync OS volume to the monitor—so you normally end up with two volume sliders fighting each other (e.g. monitor at 20%, Omarchy at 100%).

`omarchy-monitor-audio` fixes that by routing your volume keys straight to the monitor's hardware speaker volume (`VCP 0x62`) while keeping the PipeWire sink pinned at **100%**.

## Features

- **Automatic monitor detection** — matches PipeWire's active HDMI/DP sink `[Monitor Name]` to its DRM EDID and I2C bus automatically (survives reboots and monitor replugs).
- **Works with any DDC/CI audio monitor** — probes `VCP 0x62` (Audio Speaker Volume); monitors/TVs without DDC/CI support are cached as unsupported and immediately fall back to stock `omarchy-audio-output-volume`.
- **Seamless fallback** — headphones, Bluetooth, USB audio, and laptop speakers use Omarchy's default PipeWire volume untouched.
- **Fast & smooth key repeats** — updates the Omarchy OSD immediately and coalesces rapid key repeats through a locked background worker to avoid I2C bus contention.
- **Stays in sync with monitor buttons** — re-reads actual hardware volume after 3 seconds of inactivity.
- **Instant mute** — toggles PipeWire mute (works even on monitors like the Dell S2725QC that don't support DDC/CI `VCP 0x8d` mute) and reflects muted state in the Omarchy bar.

## Prerequisites

- [Omarchy](https://omarchy.org/) (Hyprland + PipeWire + `omarchy-osd`)
- `ddcutil`:
  ```bash
  omarchy pkg add ddcutil
  ```
  *(On Arch/Omarchy, `ddcutil` ships a udev rule that grants your desktop session direct access to `/dev/i2c-*`. Make sure DDC/CI is enabled in your monitor's on-screen menu.)*

## Install

### One-line install

```bash
curl -fsSL https://raw.githubusercontent.com/TobiasRoland123/omarchy-monitor-audio/main/install.sh | bash
```

### From a local clone

```bash
git clone https://github.com/TobiasRoland123/omarchy-monitor-audio.git
cd omarchy-monitor-audio
./install.sh
```

The installer:
1. Installs `omarchy-monitor-audio-volume` to `~/.local/bin/`.
2. Backs up `~/.config/hypr/bindings.lua` and rebinds `XF86AudioRaiseVolume`, `XF86AudioLowerVolume`, `XF86AudioMute`, and `ALT + XF86AudioRaiseVolume/LowerVolume`.
3. Reloads Hyprland.

## Configuration (optional)

Create `~/.config/omarchy-monitor-audio/config` to customize behavior:

```ini
# Volume increment per Volume Up/Down keypress (1–50, default: 1)
STEP=1

# Seconds to cache target volume before re-reading from monitor hardware (default: 3)
CACHE_TTL=3

# Optional comma-separated list of monitor names to limit DDC/CI control to.
# Leave empty (default) to automatically handle any DDC/CI monitor supporting VCP 0x62.
MONITORS=""
```

## Uninstall

```bash
curl -fsSL https://raw.githubusercontent.com/TobiasRoland123/omarchy-monitor-audio/main/uninstall.sh | bash
```

Or from a local clone:

```bash
./uninstall.sh
```

## Troubleshooting

Check if your monitor exposes DDC/CI speaker volume (`0x62`):

```bash
ddcutil detect
ddcutil getvcp 62
```

If `ddcutil detect` shows permission errors on `/dev/i2c-*`, ensure `i2c-dev` is loaded (`sudo modprobe i2c-dev`) and re-log in after installing `ddcutil`.

## License

MIT
