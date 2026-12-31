# 滑鼠連點器（Windows 原生／AutoHotkey v2）

<p align="center">
  <a href="README.md">English</a> | <strong>繁體中文</strong>
</p>

一個輕量、可攜（Portable）嘅滑鼠自動連點器，採用原生 Windows 11 深色風格介面（`Segoe UI`／Win32 標準控制項），以單一 **AutoHotkey v2** 腳本撰寫，免安裝、零外部依賴。

<p align="center">
  <img src="assets/screenshot-zh-TW.png" alt="AutoClicker 繁體中文深色介面截圖" width="380">
</p>

## 主要功能

- **原生 Windows 深色模式**：深色標題列（`DwmSetWindowAttribute`）、深色 Win32 控制項，並附自訂多尺寸滑鼠圖示（`autoclicker.ico`），同步套用於標題列、工作列與系統列。
- **多語言介面（即時切換）**：預設 **English**，內建 **English / 繁體中文** 下拉選單，免重開即時刷新所有介面文字與提示訊息。
- **左鍵／右鍵切換**：支援即時切換滑鼠左鍵或右鍵連點，並提供安全釋放保護。
- **彈性點擊速度**：支援 **次／秒（CPS）** 與 **毫秒間隔（ms）** 雙單位，內建最低 `10 ms` 安全下限。
- **自訂按住時長**：支援 `0`（瞬間點擊）至 `60000 ms`，具備防重疊與 `OnExit` 防卡鍵保護。
- **隨機浮動間隔（Random Jitter）**：可選 `0%–50%` 隨機間隔浮動，令點擊節奏更自然。
- **雙觸發模式**：支援 **按一下開／關（Toggle）** 及 **按住才連點（Hold）**。
- **自訂開關熱鍵**：支援鍵盤快捷鍵錄製，以及 **滑鼠側鍵 4（上一頁）**／**側鍵 5（下一頁）**。
- **防誤觸保護**：按「開始」按鈕時提供可取消嘅 `1.5` 秒倒數，且游標停留喺連點器視窗內時會自動跳過點擊。
- **可攜式設定檔**：支援視窗置頂與系統列右鍵選單，所有設定自動讀寫同目錄下嘅 `autoclicker_config.ini`。

## 系統需求

- Windows 10 / 11
- [AutoHotkey v2.0+](https://www.autohotkey.com/)

## 快速使用（Portable）

1. 下載或 Clone 本專案（只需 `auto_clicker.ahk` 與 `autoclicker.ico`）。
2. 直接雙擊 `auto_clicker.ahk`，或以 AutoHotkey v2 執行：
   ```powershell
   AutoHotkey64.exe auto_clicker.ahk
   ```
3. 首次啟動會自動喺同目錄建立 `autoclicker_config.ini` 儲存個人設定。

## 介面說明

| 區塊 | 控制項 | 說明 |
| --- | --- | --- |
| **點擊設定** | 滑鼠按鍵 | 切換左鍵／右鍵連點 |
| | 點擊速度 | 輸入 `CPS` 或 `ms` 數值（自動顯示實際週期） |
| | 按住時長 | 每次點擊按住毫秒數（`0` = 瞬間點擊） |
| | 隨機浮動 | 間隔隨機浮動比例（`0%` – `50%`） |
| | 觸發模式 | **按一下開／關** 或 **按住才連點** |
| **開關熱鍵** | 熱鍵類型 | 鍵盤快捷鍵、滑鼠側鍵 4 或滑鼠側鍵 5 |
| | 鍵盤熱鍵 | 錄製自訂按鍵組合並按「套用熱鍵」 |
| **底部控制** | 視窗置頂 | 保持視窗顯示於最上層 |
| | 語言 | 即時切換 `English`（預設）與 `繁體中文` |
| | 開始／停止 | 開始（含 `1.5` 秒倒數）或停止連點 |

## 專案結構

| 檔案 | 說明 |
| --- | --- |
| `auto_clicker.ahk` | AutoHotkey v2 主程式（`UTF-8 with BOM`, `CRLF`） |
| `autoclicker.ico` | 自訂多尺寸圖示（`16/24/32/48/64/256 px`） |
| `assets/screenshot.png` | 英文介面截圖 |
| `assets/screenshot-zh-TW.png` | 繁體中文介面截圖 |
| `autoclicker_config.ini` | 本機使用者設定檔（首次啟動自動產生，唔納入版控） |

## 授權

歡迎個人自由使用與修改。
