#Requires AutoHotkey v2.0
#SingleInstance Force

SendMode("Event")
SetMouseDelay(-1)

; ============================================================
; 設定檔路徑與預設狀態
; ============================================================
configPath := A_ScriptDir . "\autoclicker_config.ini"

cfg := {
    button: IniRead(configPath, "Settings", "Button", "Left"),
    speedValue: IniRead(configPath, "Settings", "SpeedValue", "10"),
    speedUnit: IniRead(configPath, "Settings", "SpeedUnit", "CPS"),
    holdMs: IniRead(configPath, "Settings", "HoldMs", "0"),
    jitterPct: IniRead(configPath, "Settings", "JitterPct", "0"),
    triggerMode: IniRead(configPath, "Settings", "TriggerMode", "Toggle"),
    hotkeyType: IniRead(configPath, "Settings", "HotkeyType", "Keyboard"),
    keyboardHotkey: IniRead(configPath, "Settings", "KeyboardHotkey", "F8"),
    alwaysOnTop: Integer(IniRead(configPath, "Settings", "AlwaysOnTop", "0"))
}

if (cfg.button != "Left" && cfg.button != "Right")
    cfg.button := "Left"
if (cfg.speedUnit != "CPS" && cfg.speedUnit != "MS")
    cfg.speedUnit := "CPS"
if (cfg.triggerMode != "Toggle" && cfg.triggerMode != "Hold")
    cfg.triggerMode := "Toggle"
if (cfg.hotkeyType != "Keyboard" && cfg.hotkeyType != "XButton1" && cfg.hotkeyType != "XButton2")
    cfg.hotkeyType := "Keyboard"
if (Trim(cfg.keyboardHotkey) = "")
    cfg.keyboardHotkey := "F8"

isRunning := false
isCountingDown := false
countdownRemaining := 0
isButtonDown := false
pressedButton := ""
activeHotkeySpec := ""
activeHotkeyRaw := ""
activeIntervalMs := 100
activeHoldMs := 0
activeJitterPct := 0
hIconSmall := 0
hIconBig := 0
hotIfAllowTrigger := (*) => !(WinActive("ahk_id " . mainGui.Hwnd) && IsObject(mainGui.FocusedCtrl) && mainGui.FocusedCtrl.Hwnd = hkEdit.Hwnd)

OnExit((*) => ReleaseHeldButton())

; ============================================================
; 外觀主題與圖示設定（原生 Windows 深色模式）
; ============================================================
iconPath := A_ScriptDir . "\autoclicker.ico"
darkBgColor := "1E1E1E"
darkCtrlColor := 0x2B2B2B
darkTextColor := 0xE6E6E6
hDarkCtrlBrush := DllCall("CreateSolidBrush", "UInt", darkCtrlColor, "Ptr")

EnableDarkModeApp()
try DllCall("shell32\SetCurrentProcessExplicitAppUserModelID", "Str", "Local.AutoClicker.WinNative")

; ============================================================
; 系統列選單設定
; ============================================================
A_IconTip := "滑鼠連點器"
if FileExist(iconPath)
    TraySetIcon(iconPath, 1, true)
A_TrayMenu.Delete()
A_TrayMenu.Add("顯示主視窗", (*) => ShowMainWindow())
A_TrayMenu.Add("開始 / 停止連點", (*) => ToggleClicking())
A_TrayMenu.Add()
A_TrayMenu.Add("結束", (*) => ExitCleanly())
A_TrayMenu.Default := "顯示主視窗"

; ============================================================
; 原生 Windows 風格 GUI（Segoe UI / 深色模式）
; ============================================================
mainGui := Gui("-MaximizeBox", "滑鼠連點器")
mainGui.BackColor := darkBgColor
mainGui.SetFont("s9 cE6E6E6", "Segoe UI")
mainGui.MarginX := 14
mainGui.MarginY := 14

ApplyDarkTitleBar(mainGui.Hwnd)
ApplyWindowIcon(mainGui.Hwnd, iconPath)

; --- 區塊 1：點擊設定 ---
gbClick := mainGui.AddGroupBox("xm ym w352 h192 cE6E6E6", "點擊設定")

mainGui.AddText("xm+14 ym+26 w66 cE6E6E6", "滑鼠按鍵：")
rbLeft := mainGui.AddRadio("x+4 yp-2 Group cE6E6E6 Checked" . (cfg.button = "Left" ? 1 : 0), "左鍵")
rbRight := mainGui.AddRadio("x+18 yp cE6E6E6 Checked" . (cfg.button = "Right" ? 1 : 0), "右鍵")

mainGui.AddText("xm+14 yp+30 w66 cE6E6E6", "點擊速度：")
edSpeed := mainGui.AddEdit("x+4 yp-3 w86 cE6E6E6 Background2B2B2B", cfg.speedValue)
ddlUnit := mainGui.AddDropDownList("x+8 yp w156 cE6E6E6 Background2B2B2B Choose" . (cfg.speedUnit = "CPS" ? 1 : 2), ["次 / 秒 (CPS)", "毫秒間隔 (ms)"])

txtSpeedInfo := mainGui.AddText("xm+84 yp+26 w260 cA8A8A8", "")

mainGui.AddText("xm+14 yp+24 w66 cE6E6E6", "按住時長：")
edHoldMs := mainGui.AddEdit("x+4 yp-3 w86 cE6E6E6 Background2B2B2B", cfg.holdMs)
mainGui.AddText("x+8 yp+3 w156 cA8A8A8", "毫秒 ms（0 = 瞬間）")

mainGui.AddText("xm+14 yp+28 w66 cE6E6E6", "隨機浮動：")
edJitter := mainGui.AddEdit("x+4 yp-3 w86 cE6E6E6 Background2B2B2B", cfg.jitterPct)
mainGui.AddText("x+8 yp+3 w156 cA8A8A8", "%（0 = 固定，最多 50%）")

mainGui.AddText("xm+14 yp+28 w66 cE6E6E6", "觸發模式：")
rbToggle := mainGui.AddRadio("x+4 yp-2 Group cE6E6E6 Checked" . (cfg.triggerMode = "Toggle" ? 1 : 0), "按一下開／關")
rbHold := mainGui.AddRadio("x+14 yp cE6E6E6 Checked" . (cfg.triggerMode = "Hold" ? 1 : 0), "按住才連點")

; --- 區塊 2：開關熱鍵 ---
gbHotkey := mainGui.AddGroupBox("xm ym+204 w352 h92 Section cE6E6E6", "開關熱鍵")

mainGui.AddText("xs+14 ys+26 w66 cE6E6E6", "熱鍵類型：")
hkTypeChoice := (cfg.hotkeyType = "Keyboard") ? 1 : (cfg.hotkeyType = "XButton1" ? 2 : 3)
ddlHkType := mainGui.AddDropDownList("x+4 yp-3 w250 cE6E6E6 Background2B2B2B Choose" . hkTypeChoice, ["鍵盤快捷鍵（下方自訂）", "滑鼠側鍵 4（上一頁）", "滑鼠側鍵 5（下一頁）"])

mainGui.AddText("xs+14 ys+58 w66 cE6E6E6", "鍵盤熱鍵：")
hkEdit := mainGui.AddHotkey("x+4 yp-3 w164", cfg.keyboardHotkey)
btnApplyHk := mainGui.AddButton("x+8 yp-1 w78 h24", "套用熱鍵")

; --- 底部狀態與控制 ---
chkTop := mainGui.AddCheckBox("xm ym+308 cE6E6E6 Checked" . cfg.alwaysOnTop, "視窗置頂")
txtStatus := mainGui.AddText("x+14 yp w258 Right cA8A8A8", "狀態：待命中")

btnStart := mainGui.AddButton("xm ym+334 w171 h30 Default", "開始")
btnStop := mainGui.AddButton("x+10 yp w171 h30 Disabled", "停止")

; 套用原生深色控制項樣式
for ctrl in [gbClick, gbHotkey, rbLeft, rbRight, rbToggle, rbHold, chkTop] {
    DllCall("uxtheme\SetWindowTheme", "Ptr", ctrl.Hwnd, "Str", "", "Str", "")
}
for ctrl in [edSpeed, edHoldMs, edJitter, hkEdit, btnApplyHk, btnStart, btnStop] {
    DllCall("uxtheme\SetWindowTheme", "Ptr", ctrl.Hwnd, "Str", "DarkMode_Explorer", "Ptr", 0)
}
for ctrl in [ddlUnit, ddlHkType] {
    DllCall("uxtheme\SetWindowTheme", "Ptr", ctrl.Hwnd, "Str", "DarkMode_CFD", "Ptr", 0)
}

OnMessage(0x0133, OnCtlColorDark) ; WM_CTLCOLOREDIT
OnMessage(0x0134, OnCtlColorDark) ; WM_CTLCOLORLISTBOX

; ============================================================
; 事件繫結
; ============================================================
rbLeft.OnEvent("Click", (*) => OnBasicSettingChanged())
rbRight.OnEvent("Click", (*) => OnBasicSettingChanged())
edSpeed.OnEvent("Change", (*) => OnSpeedInputChanged())
ddlUnit.OnEvent("Change", (*) => OnSpeedInputChanged())
edHoldMs.OnEvent("Change", (*) => OnHoldInputChanged())
edJitter.OnEvent("Change", (*) => OnJitterInputChanged())
rbToggle.OnEvent("Click", (*) => OnBasicSettingChanged())
rbHold.OnEvent("Click", (*) => OnBasicSettingChanged())
ddlHkType.OnEvent("Change", (*) => OnHotkeyTypeChanged())
btnApplyHk.OnEvent("Click", (*) => ApplyHotkeyFromUI(true))
chkTop.OnEvent("Click", (*) => ApplyAlwaysOnTop())
btnStart.OnEvent("Click", (*) => StartFromButton())
btnStop.OnEvent("Click", (*) => StopClicking())
mainGui.OnEvent("Close", (*) => ExitCleanly())

; ============================================================
; 初始化套用並顯示視窗
; ============================================================
UpdateHotkeyControlEnabled()
RecalculateInterval(false)
ApplyAlwaysOnTop(false)
ApplyHotkeyFromUI(false)
SaveConfig()
UpdateStatusUI()
mainGui.Show("AutoSize Center")

; ============================================================
; 核心邏輯函式
; ============================================================
ShowMainWindow() {
    mainGui.Show()
}

ApplyAlwaysOnTop(save := true) {
    cfg.alwaysOnTop := chkTop.Value
    mainGui.Opt(cfg.alwaysOnTop ? "+AlwaysOnTop" : "-AlwaysOnTop")
    if (save)
        SaveConfig()
}

OnBasicSettingChanged() {
    newButton := rbLeft.Value ? "Left" : "Right"
    if (isButtonDown && newButton != cfg.button) {
        ReleaseHeldButton()
    }
    cfg.button := newButton
    cfg.triggerMode := rbToggle.Value ? "Toggle" : "Hold"
    if ((isRunning || isCountingDown) && cfg.triggerMode = "Hold") {
        StopClicking()
    }
    SaveConfig()
    UpdateStatusUI()
}

OnSpeedInputChanged() {
    cfg.speedValue := Trim(edSpeed.Value)
    cfg.speedUnit := (ddlUnit.Value = 1) ? "CPS" : "MS"
    RecalculateInterval(true)
    SaveConfig()
}

OnHoldInputChanged() {
    cfg.holdMs := Trim(edHoldMs.Value)
    RecalculateInterval(true)
    SaveConfig()
}

OnJitterInputChanged() {
    cfg.jitterPct := Trim(edJitter.Value)
    RecalculateInterval(true)
    SaveConfig()
}

GetEffectiveCycleMs() {
    return (activeHoldMs > 0 && activeIntervalMs <= activeHoldMs) ? (activeHoldMs + 10) : activeIntervalMs
}

GetNextCycleMs() {
    baseCycle := GetEffectiveCycleMs()
    if (activeJitterPct <= 0)
        return baseCycle

    delta := Round(baseCycle * activeJitterPct / 100.0)
    minMs := Max(10, baseCycle - delta)
    if (activeHoldMs > 0 && minMs <= activeHoldMs)
        minMs := activeHoldMs + 10
    maxMs := Min(3600000, baseCycle + delta)
    if (maxMs < minMs)
        maxMs := minMs
    return Random(minMs, maxMs)
}

ScheduleClickTimer() {
    if (!isRunning)
        return
    if (activeJitterPct > 0)
        SetTimer(DoClick, -GetNextCycleMs())
    else
        SetTimer(DoClick, GetEffectiveCycleMs())
}

RecalculateInterval(updateRunningTimer := false) {
    global activeIntervalMs, activeHoldMs, activeJitterPct
    rawVal := Trim(edSpeed.Value)
    rawHold := Trim(edHoldMs.Value)
    rawJitter := Trim(edJitter.Value)
    num := 0.0
    valid := false

    if (RegExMatch(rawVal, "^\d+(\.\d+)?$")) {
        num := Number(rawVal)
        if (num > 0)
            valid := true
    }

    if (RegExMatch(rawHold, "^\d+$")) {
        holdVal := Integer(rawHold)
        if (holdVal > 60000)
            holdVal := 60000
        activeHoldMs := holdVal
    } else if (rawHold = "") {
        activeHoldMs := 0
    } else {
        txtSpeedInfo.Opt("cFF7B7B")
        txtSpeedInfo.Text := "按住時長請輸入整數（0 - 60000 ms）"
        txtSpeedInfo.Redraw()
        return false
    }

    if (RegExMatch(rawJitter, "^\d+$")) {
        jitterVal := Integer(rawJitter)
        if (jitterVal > 50)
            jitterVal := 50
        activeJitterPct := jitterVal
    } else if (rawJitter = "") {
        activeJitterPct := 0
    } else {
        txtSpeedInfo.Opt("cFF7B7B")
        txtSpeedInfo.Text := "隨機浮動請輸入整數（0 - 50 %）"
        txtSpeedInfo.Redraw()
        return false
    }

    if (!valid) {
        txtSpeedInfo.Opt("cFF7B7B")
        txtSpeedInfo.Text := "請輸入大於 0 的數字（沿用 " . activeIntervalMs . " ms）"
        txtSpeedInfo.Redraw()
        return false
    }

    if (ddlUnit.Value = 1) {
        ms := Round(1000.0 / num)
    } else {
        ms := Round(num)
    }

    clamped := false
    if (ms < 10) {
        ms := 10
        clamped := true
    } else if (ms > 3600000) {
        ms := 3600000
        clamped := true
    }

    activeIntervalMs := ms
    cycleMs := GetEffectiveCycleMs()
    actualCps := Round(1000.0 / cycleMs, 2)
    jitterTag := (activeJitterPct > 0) ? (" ±" . activeJitterPct . "%") : ""
    txtSpeedInfo.Opt("cA8A8A8")
    if (activeHoldMs > 0 && activeIntervalMs <= activeHoldMs) {
        txtSpeedInfo.Text := "週期：" . cycleMs . " ms" . jitterTag . "（按住 " . activeHoldMs . " ms＋放開 10 ms）"
    } else if (activeHoldMs > 0) {
        txtSpeedInfo.Text := "間隔：" . ms . " ms" . jitterTag . "（約 " . Format("{:.1f}", actualCps) . " 次/秒，按住 " . activeHoldMs . " ms）"
    } else {
        suffix := clamped ? "（已套用安全限制）" : ""
        txtSpeedInfo.Text := "實際間隔：" . ms . " ms" . jitterTag . "（約 " . Format("{:.1f}", actualCps) . " 次/秒）" . suffix
    }
    txtSpeedInfo.Redraw()

    if (updateRunningTimer && isRunning) {
        SetTimer(DoClick, 0)
        ScheduleClickTimer()
    }
    return true
}

UpdateHotkeyControlEnabled() {
    isKb := (ddlHkType.Value = 1)
    hkEdit.Enabled := isKb
    btnApplyHk.Enabled := isKb
}

OnHotkeyTypeChanged() {
    UpdateHotkeyControlEnabled()
    ApplyHotkeyFromUI(false)
}

ApplyHotkeyFromUI(showConfirm := false) {
    global activeHotkeySpec, activeHotkeyRaw

    if (isRunning)
        StopClicking()

    newType := (ddlHkType.Value = 1) ? "Keyboard" : (ddlHkType.Value = 2 ? "XButton1" : "XButton2")

    if (newType = "Keyboard") {
        rawHk := Trim(hkEdit.Value)
        if (rawHk = "") {
            if (showConfirm)
                MsgBox("請先點一下「鍵盤熱鍵」輸入框並按下想設定的按鍵。", "滑鼠連點器", "Icon!")
            hkEdit.Value := cfg.keyboardHotkey
            return false
        }
        newSpec := "*" . rawHk
    } else {
        rawHk := newType
        newSpec := "*" . newType
    }

    HotIf(hotIfAllowTrigger)
    if (activeHotkeySpec != "") {
        try Hotkey(activeHotkeySpec, "Off")
    }

    try {
        Hotkey(newSpec, OnHotkeyTrigger, "On")
    } catch as err {
        if (activeHotkeySpec != "")
            try Hotkey(activeHotkeySpec, "On")
        HotIf()
        MsgBox("無法註冊該熱鍵（" . rawHk . "）：`n" . err.Message, "滑鼠連點器", "Icon!")
        return false
    }
    HotIf()

    activeHotkeySpec := newSpec
    activeHotkeyRaw := rawHk

    cfg.hotkeyType := newType
    if (newType = "Keyboard")
        cfg.keyboardHotkey := rawHk

    SaveConfig()
    UpdateStatusUI()

    if (showConfirm) {
        txtStatus.Opt("c60CDFF")
        txtStatus.Text := "已套用熱鍵：" . GetHotkeyDisplayName()
        txtStatus.Redraw()
        SetTimer(() => UpdateStatusUI(), -1500)
    }
    return true
}

GetHotkeyDisplayName() {
    if (cfg.hotkeyType = "XButton1")
        return "滑鼠側鍵 4"
    if (cfg.hotkeyType = "XButton2")
        return "滑鼠側鍵 5"

    s := cfg.keyboardHotkey
    s := StrReplace(s, "^", "Ctrl+")
    s := StrReplace(s, "!", "Alt+")
    s := StrReplace(s, "+", "Shift+")
    s := StrReplace(s, "#", "Win+")
    return StrUpper(s)
}

OnHotkeyTrigger(*) {
    if (cfg.triggerMode = "Toggle") {
        ToggleClicking()
    } else {
        if (!isRunning) {
            StartClicking()
            SetTimer(WatchHoldKey, 15)
        }
    }
}

WatchHoldKey() {
    if (!isRunning || cfg.triggerMode != "Hold") {
        SetTimer(WatchHoldKey, 0)
        return
    }
    if (!IsHotkeyStillHeld(activeHotkeyRaw)) {
        StopClicking()
    }
}

IsHotkeyStillHeld(hkRaw) {
    if (hkRaw = "")
        return false

    needCtrl := InStr(hkRaw, "^") > 0
    needAlt := InStr(hkRaw, "!") > 0
    needShift := InStr(hkRaw, "+") > 0
    needWin := InStr(hkRaw, "#") > 0

    baseKey := RegExReplace(hkRaw, "[\^!\+#]")
    if (baseKey = "")
        return false

    if (needCtrl && !GetKeyState("Ctrl", "P"))
        return false
    if (needAlt && !GetKeyState("Alt", "P"))
        return false
    if (needShift && !GetKeyState("Shift", "P"))
        return false
    if (needWin && !(GetKeyState("LWin", "P") || GetKeyState("RWin", "P")))
        return false

    return GetKeyState(baseKey, "P")
}

StartFromButton() {
    global isCountingDown, countdownRemaining
    KeyWait("LButton")
    if (cfg.triggerMode = "Hold") {
        MsgBox("目前為「按住才連點」模式，請直接按住熱鍵（" . GetHotkeyDisplayName() . "）來觸發連點。", "滑鼠連點器", "Iconi")
        return
    }
    if (isRunning || isCountingDown)
        return
    RecalculateInterval(false)
    isCountingDown := true
    countdownRemaining := 15 ; 1.5 秒（每 100 ms 遞減）
    UpdateStatusUI()
    SetTimer(CountdownTick, 100)
}

CountdownTick() {
    global isCountingDown, countdownRemaining
    if (!isCountingDown) {
        SetTimer(CountdownTick, 0)
        return
    }
    countdownRemaining -= 1
    if (countdownRemaining <= 0) {
        SetTimer(CountdownTick, 0)
        isCountingDown := false
        StartClicking()
        return
    }
    UpdateStatusUI()
}

ToggleClicking() {
    if (isRunning || isCountingDown)
        StopClicking()
    else
        StartClicking()
}

StartClicking() {
    global isRunning, isCountingDown
    if (isRunning)
        return
    SetTimer(CountdownTick, 0)
    isCountingDown := false
    RecalculateInterval(false)
    isRunning := true
    UpdateStatusUI()
    DoClick()
    if (isRunning && activeJitterPct <= 0) {
        SetTimer(DoClick, GetEffectiveCycleMs())
    }
}

StopClicking() {
    global isRunning, isCountingDown, countdownRemaining
    SetTimer(CountdownTick, 0)
    SetTimer(DoClick, 0)
    SetTimer(ReleaseHeldButton, 0)
    SetTimer(WatchHoldKey, 0)
    ReleaseHeldButton()
    isCountingDown := false
    countdownRemaining := 0
    isRunning := false
    UpdateStatusUI()
}

IsCursorOverMainGui() {
    MouseGetPos(, , &winUnderMouse)
    return (winUnderMouse = mainGui.Hwnd)
}

DoClick() {
    global isButtonDown, pressedButton
    if (!isRunning)
        return

    ; 游標停喺連點器視窗內時自動跳過點擊，防止誤點自己嘅按鈕
    if (IsCursorOverMainGui()) {
        if (isButtonDown)
            ReleaseHeldButton()
        if (activeJitterPct > 0)
            SetTimer(DoClick, -GetNextCycleMs())
        return
    }

    if (activeHoldMs <= 0) {
        Click(cfg.button)
    } else {
        if (isButtonDown) {
            ReleaseHeldButton()
        }
        pressedButton := cfg.button
        isButtonDown := true
        Click(pressedButton . " Down")
        SetTimer(ReleaseHeldButton, -activeHoldMs)
    }

    if (isRunning && activeJitterPct > 0) {
        SetTimer(DoClick, -GetNextCycleMs())
    }
}

ReleaseHeldButton() {
    global isButtonDown, pressedButton
    if (isButtonDown && pressedButton != "") {
        Click(pressedButton . " Up")
        isButtonDown := false
        pressedButton := ""
    }
}

UpdateStatusUI() {
    hkName := GetHotkeyDisplayName()
    btnLabel := (cfg.button = "Left") ? "左鍵" : "右鍵"

    btnStart.Text := "開始 (" . hkName . ")"
    btnStop.Text := "停止 (" . hkName . ")"

    if (isCountingDown) {
        txtStatus.Opt("c60CDFF")
        txtStatus.Text := "狀態：" . Format("{:.1f}", countdownRemaining / 10.0) . " 秒後開始..."
        txtStatus.Redraw()
        btnStart.Enabled := false
        btnStop.Enabled := true
    } else if (isRunning) {
        txtStatus.Opt("c6CCB5F")
        txtStatus.Text := "狀態：連點中（" . btnLabel . "）"
        txtStatus.Redraw()
        btnStart.Enabled := false
        btnStop.Enabled := true
    } else {
        txtStatus.Opt("cA8A8A8")
        txtStatus.Text := "狀態：待命中（" . hkName . "）"
        txtStatus.Redraw()
        btnStart.Enabled := true
        btnStop.Enabled := false
    }
}

SaveConfig() {
    try {
        IniWrite(cfg.button, configPath, "Settings", "Button")
        IniWrite(cfg.speedValue, configPath, "Settings", "SpeedValue")
        IniWrite(cfg.speedUnit, configPath, "Settings", "SpeedUnit")
        IniWrite(cfg.holdMs, configPath, "Settings", "HoldMs")
        IniWrite(cfg.jitterPct, configPath, "Settings", "JitterPct")
        IniWrite(cfg.triggerMode, configPath, "Settings", "TriggerMode")
        IniWrite(cfg.hotkeyType, configPath, "Settings", "HotkeyType")
        IniWrite(cfg.keyboardHotkey, configPath, "Settings", "KeyboardHotkey")
        IniWrite(String(cfg.alwaysOnTop), configPath, "Settings", "AlwaysOnTop")
    }
}

ExitCleanly() {
    StopClicking()
    SaveConfig()
    if (hDarkCtrlBrush)
        DllCall("DeleteObject", "Ptr", hDarkCtrlBrush)
    if (hIconSmall)
        DllCall("DestroyIcon", "Ptr", hIconSmall)
    if (hIconBig)
        DllCall("DestroyIcon", "Ptr", hIconBig)
    ExitApp()
}

EnableDarkModeApp() {
    if (VerCompare(A_OSVersion, "10.0.17763") < 0)
        return
    hUx := DllCall("GetModuleHandle", "Str", "uxtheme.dll", "Ptr")
    if (!hUx)
        hUx := DllCall("LoadLibrary", "Str", "uxtheme.dll", "Ptr")
    if (hUx) {
        ; ordinal 135: SetPreferredAppMode (1903+) / AllowDarkModeForApp (1809)
        pSetMode := DllCall("GetProcAddress", "Ptr", hUx, "Ptr", 135, "Ptr")
        if (pSetMode) {
            mode := (VerCompare(A_OSVersion, "10.0.18362") >= 0) ? 2 : 1
            DllCall(pSetMode, "Int", mode)
        }
        ; ordinal 136: FlushMenuThemes
        pFlush := DllCall("GetProcAddress", "Ptr", hUx, "Ptr", 136, "Ptr")
        if (pFlush)
            DllCall(pFlush)
    }
}

ApplyDarkTitleBar(hwnd) {
    if (VerCompare(A_OSVersion, "10.0.17763") < 0)
        return
    attr := (VerCompare(A_OSVersion, "10.0.18985") >= 0) ? 20 : 19
    DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", hwnd, "Int", attr, "Int*", 1, "Int", 4)
}

ApplyWindowIcon(hwnd, icoFile) {
    global hIconSmall, hIconBig
    if !FileExist(icoFile)
        return
    smW := SysGet(49) ; SM_CXSMICON
    smH := SysGet(50) ; SM_CYSMICON
    lgW := SysGet(11) ; SM_CXICON
    lgH := SysGet(12) ; SM_CYICON
    hIconSmall := DllCall("LoadImage", "Ptr", 0, "Str", icoFile, "UInt", 1, "Int", smW, "Int", smH, "UInt", 0x10, "Ptr")
    hIconBig := DllCall("LoadImage", "Ptr", 0, "Str", icoFile, "UInt", 1, "Int", lgW, "Int", lgH, "UInt", 0x10, "Ptr")
    if (hIconSmall)
        DllCall("SendMessage", "Ptr", hwnd, "UInt", 0x0080, "Ptr", 0, "Ptr", hIconSmall) ; WM_SETICON ICON_SMALL
    if (hIconBig)
        DllCall("SendMessage", "Ptr", hwnd, "UInt", 0x0080, "Ptr", 1, "Ptr", hIconBig)   ; WM_SETICON ICON_BIG
}

OnCtlColorDark(wParam, lParam, msg, hwnd) {
    global darkTextColor, darkCtrlColor, hDarkCtrlBrush
    if (IsSet(mainGui) && hwnd = mainGui.Hwnd) {
        DllCall("SetTextColor", "Ptr", wParam, "UInt", darkTextColor)
        DllCall("SetBkColor", "Ptr", wParam, "UInt", darkCtrlColor)
        return hDarkCtrlBrush
    }
}
