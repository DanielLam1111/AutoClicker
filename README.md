# AutoClicker (Windows Native / AutoHotkey v2)

<p align="center">
  <strong>English</strong> | <a href="README.zh-TW.md">繁體中文</a>
</p>

A lightweight, portable mouse auto-clicker with a native Windows 11 dark-mode UI (`Segoe UI` / Win32 controls), written as a single **AutoHotkey v2** script with zero external dependencies.

<p align="center">
  <img src="assets/screenshot.png" alt="AutoClicker Dark Mode UI" width="380">
</p>

## Features

- **Native Windows Dark Mode**: Dark title bar (`DwmSetWindowAttribute`), dark Win32 controls, and a custom multi-size mouse icon (`autoclicker.ico`) for the title bar, taskbar, and system tray.
- **Multi-Language UI**: Defaults to **English**, with instant live switching between **English** and **Traditional Chinese (`繁體中文`)** — no restart required.
- **Left / Right Button Toggle**: Instantly switch between left-click and right-click with safe key release.
- **Flexible Click Speed**: Set speed in **CPS** (clicks per second) or **ms** (interval in milliseconds), with a built-in `10 ms` minimum safety floor.
- **Custom Hold Duration**: Configure key-down duration from `0` (instant click) up to `60000 ms`, with overlap protection and `OnExit` stuck-key prevention.
- **Random Jitter**: Optional `0%–50%` randomized interval variation for more natural click timing.
- **Dual Trigger Modes**: Choose between **Toggle** (press once to start/stop) and **Hold** (click only while holding the hotkey).
- **Custom Hotkeys**: Supports keyboard hotkey recording as well as **Mouse Side Button 4 (`XButton1`)** and **Side Button 5 (`XButton2`)**.
- **Accidental Self-Click Protection**: Clicking the **Start** button triggers a cancelable `1.5 s` countdown, and clicking is automatically skipped whenever the cursor is over the AutoClicker window.
- **Portable Configuration**: Always-on-top toggle, system tray menu, and automatic read/write to `autoclicker_config.ini` in the same folder.

## Requirements

- Windows 10 / 11
- [AutoHotkey v2.0+](https://www.autohotkey.com/)

## Quick Start (Portable)

1. Download or clone this repository (you only need `auto_clicker.ahk` and `autoclicker.ico`).
2. Double-click `auto_clicker.ahk`, or launch it via AutoHotkey v2:
   ```powershell
   AutoHotkey64.exe auto_clicker.ahk
   ```
3. On first launch, `autoclicker_config.ini` is created automatically in the same directory to store your preferences.

## UI Overview

| Section | Control | Description |
| --- | --- | --- |
| **Click Settings** | Mouse Button | Switch between Left and Right click |
| | Click Speed | Enter value in `CPS` or `ms` (auto-displays effective cycle time) |
| | Hold Duration | Hold time per click in `ms` (`0` = instant) |
| | Random Jitter | Random interval variance from `0%` to `50%` |
| | Trigger Mode | **Toggle (on/off)** or **Hold to Click** |
| **Hotkey** | Hotkey Type | Keyboard shortcut, Mouse Button 4, or Mouse Button 5 |
| | Keyboard | Record a custom key combination and click **Apply** |
| **Controls** | Always on Top | Keep the window above other windows |
| | Language | Switch live between `English` (default) and `繁體中文` |
| | Start / Stop | Start (with `1.5 s` countdown) or stop auto-clicking |

## Repository Structure

| File | Description |
| --- | --- |
| `auto_clicker.ahk` | Main AutoHotkey v2 script (`UTF-8 with BOM`, `CRLF`) |
| `autoclicker.ico` | Custom multi-size icon (`16/24/32/48/64/256 px`) |
| `assets/screenshot.png` | Application UI screenshot |
| `autoclicker_config.ini` | User config file (auto-generated locally, git-ignored) |

## License

Free for personal use and modification.
