# Windows 原生滑鼠自動連點器（AutoClicker）

一個輕量、純原生 Windows 風格（Win32 / Segoe UI / 原生深色模式）嘅滑鼠自動連點工具，以 **AutoHotkey v2** 單一腳本撰寫，免安裝、零外部依賴、開箱即用。

## 主要功能

- **純原生 Windows 深色介面**：採用原生 Win32 控制項、深色標題列與自訂多尺寸滑鼠圖示（`autoclicker.ico`）。
- **左鍵／右鍵切換**：即時切換連點滑鼠左鍵或右鍵。
- **彈性點擊速度**：支援「次／秒（CPS）」與「毫秒間隔（ms）」雙單位，內建最低 `10 ms` 安全下限。
- **自訂按住時長**：支援 `0 – 60000 ms`（`0` 為瞬間點擊），具備防卡鍵保護（含 `OnExit` 強制釋放）與防重疊保護。
- **隨機浮動間隔（Random Jitter）**：支援 `0% – 50%` 隨機浮動，讓點擊節奏更自然。
- **雙觸發模式**：支援「按一下開／關（Toggle）」及「按住才連點（Hold）」。
- **自訂開關熱鍵**：支援鍵盤快捷鍵錄製，以及滑鼠側鍵 4（上一頁）／側鍵 5（下一頁）。
- **防誤觸保護**：按「開始」按鈕時提供 1.5 秒倒數，且游標停留喺連點器視窗內時會自動跳過點擊。
- **可攜式設定**：支援視窗置頂與系統列右鍵選單，所有設定自動讀寫同目錄下嘅 `autoclicker_config.ini`。

## 系統需求

- Windows 10 / 11
- [AutoHotkey v2.0+](https://www.autohotkey.com/)

## 快速使用（Portable）

1. 下載或 Clone 本專案資料夾（只需 `auto_clicker.ahk` 與 `autoclicker.ico`）。
2. 直接雙擊 `auto_clicker.ahk`，或以 AutoHotkey v2 執行：
   ```powershell
   AutoHotkey64.exe auto_clicker.ahk
   ```
3. 首次執行會自動喺同目錄建立 `autoclicker_config.ini` 儲存你嘅個人設定。

## 檔案說明

| 檔案 | 說明 |
| --- | --- |
| `auto_clicker.ahk` | 主程式（UTF-8 with BOM + CRLF） |
| `autoclicker.ico` | 視窗、工作列與系統列自訂多尺寸圖示 |
| `autoclicker_config.ini` | 使用者設定檔（首次啟動自動產生，唔納入版控） |
