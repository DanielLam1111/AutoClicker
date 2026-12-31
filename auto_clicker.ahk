#Requires AutoHotkey v2.0
#SingleInstance Force

SendMode("Event")
SetMouseDelay(-1)
A_HotkeyInterval := 2000
A_MaxHotkeysPerInterval := 500

; ============================================================
; 設定檔路徑與預設狀態
; ============================================================
configPath := A_ScriptDir . "\autoclicker_config.ini"

cfg := {
    language: IniRead(configPath, "Settings", "Language", "en"),
    button: IniRead(configPath, "Settings", "Button", "Left"),
    speedValue: IniRead(configPath, "Settings", "SpeedValue", "10"),
    speedUnit: IniRead(configPath, "Settings", "SpeedUnit", "CPS"),
    holdMs: IniRead(configPath, "Settings", "HoldMs", "0"),
    jitterPct: IniRead(configPath, "Settings", "JitterPct", "0"),
    triggerMode: IniRead(configPath, "Settings", "TriggerMode", "Toggle"),
    hotkeyType: IniRead(configPath, "Settings", "HotkeyType", "Keyboard"),
    keyboardHotkey: IniRead(configPath, "Settings", "KeyboardHotkey", "F8"),
    alwaysOnTop: (Trim(IniRead(configPath, "Settings", "AlwaysOnTop", "0")) = "1") ? 1 : 0
}

if (cfg.language != "en" && cfg.language != "zh-TW")
    cfg.language := "en"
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
activeHotkeyUpSpec := ""
activeHotkeyRaw := ""
activeHotkeyUsesHotIf := false
hotkeyLatched := false
activeIntervalMs := 100
activeHoldMs := 0
activeJitterPct := 0
hIconSmall := 0
hIconBig := 0
hotIfAllowTrigger := (*) => !(WinActive("ahk_id " . mainGui.Hwnd) && IsObject(mainGui.FocusedCtrl) && mainGui.FocusedCtrl.Hwnd = hkEdit.Hwnd)

OnExit((*) => ReleaseHeldButton(true))

; ============================================================
; 外觀主題與圖示設定（原生 Windows 深色模式）
; ============================================================
iconPath := A_ScriptDir . "\autoclicker.ico"
darkBgColor := "1E1E1E"
darkCtrlColor := 0x2B2B2B
darkDisabledCtrlColor := 0x252525
darkTextColor := 0xE6E6E6
darkDisabledTextColor := 0x7A7A7A
hDarkCtrlBrush := DllCall("CreateSolidBrush", "UInt", darkCtrlColor, "Ptr")
hDarkDisabledBrush := DllCall("CreateSolidBrush", "UInt", darkDisabledCtrlColor, "Ptr")

EnableDarkModeApp()
try DllCall("shell32\SetCurrentProcessExplicitAppUserModelID", "Str", "Local.AutoClicker.WinNative")

; ============================================================
; 多語言字串表（預設英文 en，支援繁體中文 zh-TW）
; ============================================================
i18n := Map(
    "en", Map(
        "appTitle", "AutoClicker",
        "trayShow", "Show Window",
        "trayToggle", "Start / Stop Clicking",
        "trayExit", "Exit",
        "gbClick", "Click Settings",
        "lblMouseBtn", "Mouse Button:",
        "rbLeft", "Left",
        "rbRight", "Right",
        "lblSpeed", "Click Speed:",
        "unitCps", "Clicks / sec (CPS)",
        "unitMs", "Interval (ms)",
        "lblHold", "Hold Duration:",
        "hintHold", "ms (0 = instant)",
        "lblJitter", "Random Jitter:",
        "hintJitter", "% (0 = off, max 50%)",
        "lblTrigger", "Trigger Mode:",
        "rbToggle", "Toggle (on/off)",
        "rbHold", "Hold to Click",
        "gbHotkey", "Hotkey",
        "lblHkType", "Hotkey Type:",
        "hkOptKb", "Keyboard (custom below)",
        "hkOptMb4", "Mouse Button 4 (Back)",
        "hkOptMb5", "Mouse Button 5 (Forward)",
        "lblKbHk", "Keyboard:",
        "btnApplyHk", "Apply",
        "chkTop", "Always on Top",
        "lblLang", "Language:",
        "btnStart", "Start",
        "btnStop", "Stop",
        "hkMb4Short", "Mouse 4",
        "hkMb5Short", "Mouse 5",
        "errHoldInt", "Hold duration must be an integer (0 - 60000 ms)",
        "errJitterInt", "Random jitter must be an integer (0 - 50%)",
        "errSpeedPos", "Enter a number > 0 (using {1} ms)",
        "infoCycle", "Cycle: {1} ms{2} (hold {3} ms + 20 ms)",
        "infoIntervalHold", "Interval: {1} ms{2} (~{3} CPS, hold {4} ms)",
        "infoInterval", "Interval: {1} ms{2} (~{3} CPS){4}",
        "infoClamped", " [min 10 ms]",
        "msgNoHk", "Click the Keyboard hotkey box and press a key first.",
        "msgHkFail", "Unable to register hotkey ({1}):`n{2}",
        "statusHkApplied", "Hotkey applied: {1}",
        "msgHoldMode", "Hold mode is active. Press and hold ({1}) to auto-click.",
        "statusCountdown", "Status: Starting in {1} s...",
        "statusRunning", "Status: Clicking ({1})",
        "statusIdle", "Status: Idle ({1})"
    ),
    "zh-TW", Map(
        "appTitle", "滑鼠連點器",
        "trayShow", "顯示主視窗",
        "trayToggle", "開始 / 停止連點",
        "trayExit", "結束",
        "gbClick", "點擊設定",
        "lblMouseBtn", "滑鼠按鍵：",
        "rbLeft", "左鍵",
        "rbRight", "右鍵",
        "lblSpeed", "點擊速度：",
        "unitCps", "次 / 秒 (CPS)",
        "unitMs", "毫秒間隔 (ms)",
        "lblHold", "按住時長：",
        "hintHold", "毫秒 ms（0 = 瞬間）",
        "lblJitter", "隨機浮動：",
        "hintJitter", "%（0 = 固定，最多 50%）",
        "lblTrigger", "觸發模式：",
        "rbToggle", "按一下開／關",
        "rbHold", "按住才連點",
        "gbHotkey", "開關熱鍵",
        "lblHkType", "熱鍵類型：",
        "hkOptKb", "鍵盤快捷鍵（下方自訂）",
        "hkOptMb4", "滑鼠側鍵 4（上一頁）",
        "hkOptMb5", "滑鼠側鍵 5（下一頁）",
        "lblKbHk", "鍵盤熱鍵：",
        "btnApplyHk", "套用熱鍵",
        "chkTop", "視窗置頂",
        "lblLang", "語言：",
        "btnStart", "開始",
        "btnStop", "停止",
        "hkMb4Short", "滑鼠側鍵 4",
        "hkMb5Short", "滑鼠側鍵 5",
        "errHoldInt", "按住時長請輸入整數（0 - 60000 ms）",
        "errJitterInt", "隨機浮動請輸入整數（0 - 50 %）",
        "errSpeedPos", "請輸入大於 0 的數字（沿用 {1} ms）",
        "infoCycle", "週期：{1} ms{2}（按住 {3} ms＋放開 20 ms）",
        "infoIntervalHold", "間隔：{1} ms{2}（約 {3} 次/秒，按住 {4} ms）",
        "infoInterval", "實際間隔：{1} ms{2}（約 {3} 次/秒）{4}",
        "infoClamped", "（已套用安全限制）",
        "msgNoHk", "請先點一下「鍵盤熱鍵」輸入框並按下想設定的按鍵。",
        "msgHkFail", "無法註冊該熱鍵（{1}）：`n{2}",
        "statusHkApplied", "已套用熱鍵：{1}",
        "msgHoldMode", "目前為「按住才連點」模式，請直接按住熱鍵（{1}）來觸發連點。",
        "statusCountdown", "狀態：{1} 秒後開始...",
        "statusRunning", "狀態：連點中（{1}）",
        "statusIdle", "狀態：待命中（{1}）"
    )
)

T(key, args*) {
    global i18n, cfg
    langMap := i18n.Has(cfg.language) ? i18n[cfg.language] : i18n["en"]
    txt := langMap.Has(key) ? langMap[key] : (i18n["en"].Has(key) ? i18n["en"][key] : key)
    return args.Length ? Format(txt, args*) : txt
}

; ============================================================
; 系統列選單設定
; ============================================================
if FileExist(iconPath)
    TraySetIcon(iconPath, 1, true)
else if (A_IsCompiled)
    TraySetIcon(A_ScriptFullPath, 1, true)
RebuildTrayMenu()

; ============================================================
; 原生 Windows 風格 GUI（Segoe UI / 深色模式）
; ============================================================
mainGui := Gui("-MaximizeBox", T("appTitle"))
mainGui.BackColor := darkBgColor
mainGui.SetFont("s9 cE6E6E6", "Segoe UI")
mainGui.MarginX := 14
mainGui.MarginY := 14

ApplyDarkTitleBar(mainGui.Hwnd)
ApplyWindowIcon(mainGui.Hwnd, iconPath)

; --- 區塊 1：點擊設定 ---
gbClick := mainGui.AddGroupBox("xm ym w368 h192 cE6E6E6", T("gbClick"))

lblMouseBtn := mainGui.AddText("xm+14 ym+26 w88 cE6E6E6", T("lblMouseBtn"))
rbLeft := mainGui.AddRadio("x+4 yp-2 w86 Group cE6E6E6 Checked" . (cfg.button = "Left" ? 1 : 0), T("rbLeft"))
rbRight := mainGui.AddRadio("x+12 yp w86 cE6E6E6 Checked" . (cfg.button = "Right" ? 1 : 0), T("rbRight"))

lblSpeed := mainGui.AddText("xm+14 yp+30 w88 cE6E6E6", T("lblSpeed"))
edSpeed := mainGui.AddEdit("x+4 yp-3 w80 cE6E6E6 Background2B2B2B", cfg.speedValue)
ddlUnit := mainGui.AddDropDownList("x+8 yp w160 cE6E6E6 Background2B2B2B Choose" . (cfg.speedUnit = "CPS" ? 1 : 2), [T("unitCps"), T("unitMs")])

txtSpeedInfo := mainGui.AddText("xm+106 yp+26 w250 cA8A8A8", "")

lblHold := mainGui.AddText("xm+14 yp+24 w88 cE6E6E6", T("lblHold"))
edHoldMs := mainGui.AddEdit("x+4 yp-3 w80 cE6E6E6 Background2B2B2B", cfg.holdMs)
lblHoldHint := mainGui.AddText("x+8 yp+3 w160 cA8A8A8", T("hintHold"))

lblJitter := mainGui.AddText("xm+14 yp+28 w88 cE6E6E6", T("lblJitter"))
edJitter := mainGui.AddEdit("x+4 yp-3 w80 cE6E6E6 Background2B2B2B", cfg.jitterPct)
lblJitterHint := mainGui.AddText("x+8 yp+3 w160 cA8A8A8", T("hintJitter"))

lblTrigger := mainGui.AddText("xm+14 yp+28 w88 cE6E6E6", T("lblTrigger"))
rbToggle := mainGui.AddRadio("x+4 yp-2 w124 Group cE6E6E6 Checked" . (cfg.triggerMode = "Toggle" ? 1 : 0), T("rbToggle"))
rbHold := mainGui.AddRadio("x+8 yp w118 cE6E6E6 Checked" . (cfg.triggerMode = "Hold" ? 1 : 0), T("rbHold"))

; --- 區塊 2：開關熱鍵 ---
gbHotkey := mainGui.AddGroupBox("xm ym+204 w368 h92 Section cE6E6E6", T("gbHotkey"))

lblHkType := mainGui.AddText("xs+14 ys+26 w88 cE6E6E6", T("lblHkType"))
hkTypeChoice := (cfg.hotkeyType = "Keyboard") ? 1 : (cfg.hotkeyType = "XButton1" ? 2 : 3)
ddlHkType := mainGui.AddDropDownList("x+4 yp-3 w248 cE6E6E6 Background2B2B2B Choose" . hkTypeChoice, [T("hkOptKb"), T("hkOptMb4"), T("hkOptMb5")])

lblKbHk := mainGui.AddText("xs+14 ys+58 w88 cE6E6E6", T("lblKbHk"))
hkEdit := mainGui.AddHotkey("x+4 yp-3 w160", cfg.keyboardHotkey)
edHkDisabled := mainGui.AddEdit("xp yp w160 ReadOnly -Tabstop c7A7A7A Background252525 Hidden", FormatKeyboardHotkeyDisplay(cfg.keyboardHotkey))
btnApplyHk := mainGui.AddButton("x+8 yp-1 w80 h24", T("btnApplyHk"))

; --- 底部選項、狀態與控制 ---
chkTop := mainGui.AddCheckBox("xm ym+308 w150 cE6E6E6 Checked" . cfg.alwaysOnTop, T("chkTop"))
lblLang := mainGui.AddText("x+10 yp+2 w66 Right cA8A8A8", T("lblLang"))
ddlLang := mainGui.AddDropDownList("x+6 yp-4 w136 cE6E6E6 Background2B2B2B Choose" . (cfg.language = "zh-TW" ? 2 : 1), ["English", "繁體中文"])

txtStatus := mainGui.AddText("xm ym+336 w368 cA8A8A8", "")

btnStart := mainGui.AddButton("xm ym+360 w179 h30 Default", T("btnStart"))
btnStop := mainGui.AddButton("x+10 yp w179 h30 Disabled", T("btnStop"))

; 套用原生深色控制項樣式
for ctrl in [gbClick, gbHotkey, rbLeft, rbRight, rbToggle, rbHold, chkTop] {
    DllCall("uxtheme\SetWindowTheme", "Ptr", ctrl.Hwnd, "Str", "", "Str", "")
}
for ctrl in [edSpeed, edHoldMs, edJitter, hkEdit, edHkDisabled, btnApplyHk, btnStart, btnStop] {
    DllCall("uxtheme\SetWindowTheme", "Ptr", ctrl.Hwnd, "Str", "DarkMode_Explorer", "Ptr", 0)
}
for ctrl in [ddlUnit, ddlHkType, ddlLang] {
    DllCall("uxtheme\SetWindowTheme", "Ptr", ctrl.Hwnd, "Str", "DarkMode_CFD", "Ptr", 0)
}

OnMessage(0x0133, OnCtlColorDark)       ; WM_CTLCOLOREDIT
OnMessage(0x0134, OnCtlColorDark)       ; WM_CTLCOLORLISTBOX
OnMessage(0x0138, OnCtlColorStaticDark) ; WM_CTLCOLORSTATIC（深色唯讀熱鍵框）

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
ddlLang.OnEvent("Change", (*) => OnLanguageChanged())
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

RebuildTrayMenu() {
    A_IconTip := T("appTitle")
    A_TrayMenu.Delete()
    A_TrayMenu.Add(T("trayShow"), (*) => ShowMainWindow())
    A_TrayMenu.Add(T("trayToggle"), (*) => ToggleClicking())
    A_TrayMenu.Add()
    A_TrayMenu.Add(T("trayExit"), (*) => ExitCleanly())
    A_TrayMenu.Default := T("trayShow")
}

OnLanguageChanged() {
    cfg.language := (ddlLang.Value = 2) ? "zh-TW" : "en"
    ApplyLanguageUI()
    SaveConfig()
}

ApplyLanguageUI() {
    mainGui.Title := T("appTitle")
    RebuildTrayMenu()

    gbClick.Text := T("gbClick")
    lblMouseBtn.Text := T("lblMouseBtn")
    rbLeft.Text := T("rbLeft")
    rbRight.Text := T("rbRight")
    lblSpeed.Text := T("lblSpeed")
    lblHold.Text := T("lblHold")
    lblHoldHint.Text := T("hintHold")
    lblJitter.Text := T("lblJitter")
    lblJitterHint.Text := T("hintJitter")
    lblTrigger.Text := T("lblTrigger")
    rbToggle.Text := T("rbToggle")
    rbHold.Text := T("rbHold")

    gbHotkey.Text := T("gbHotkey")
    lblHkType.Text := T("lblHkType")
    lblKbHk.Text := T("lblKbHk")
    btnApplyHk.Text := T("btnApplyHk")

    chkTop.Text := T("chkTop")
    lblLang.Text := T("lblLang")

    unitIdx := ddlUnit.Value
    ddlUnit.Delete()
    ddlUnit.Add([T("unitCps"), T("unitMs")])
    ddlUnit.Choose(unitIdx > 0 ? unitIdx : 1)

    hkIdx := ddlHkType.Value
    ddlHkType.Delete()
    ddlHkType.Add([T("hkOptKb"), T("hkOptMb4"), T("hkOptMb5")])
    ddlHkType.Choose(hkIdx > 0 ? hkIdx : 1)

    RecalculateInterval(false)
    UpdateStatusUI()
}

ApplyAlwaysOnTop(save := true) {
    cfg.alwaysOnTop := chkTop.Value
    mainGui.Opt(cfg.alwaysOnTop ? "+AlwaysOnTop" : "-AlwaysOnTop")
    if (save)
        SaveConfig()
}

OnBasicSettingChanged() {
    newButton := rbLeft.Value ? "Left" : "Right"
    wasDown := isButtonDown
    if (wasDown && newButton != cfg.button) {
        ReleaseHeldButton(false)
    }
    cfg.button := newButton
    cfg.triggerMode := rbToggle.Value ? "Toggle" : "Hold"
    if ((isRunning || isCountingDown) && cfg.triggerMode = "Hold") {
        StopClicking()
    } else if (isRunning && wasDown) {
        ScheduleClickTimer()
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
    ; 確保有設定按住時長時至少留 20 ms 放開空檔（大於 Windows 15.6 ms 預設 Timer 精度）
    return (activeHoldMs > 0 && activeIntervalMs < activeHoldMs + 20) ? (activeHoldMs + 20) : activeIntervalMs
}

GetNextCycleMs() {
    baseCycle := GetEffectiveCycleMs()
    if (activeJitterPct <= 0)
        return baseCycle

    delta := Round(baseCycle * activeJitterPct / 100.0)
    minMs := Max(10, baseCycle - delta)
    if (activeHoldMs > 0 && minMs < activeHoldMs + 20)
        minMs := activeHoldMs + 20
    maxMs := Min(3600000, baseCycle + delta)
    if (maxMs < minMs)
        maxMs := minMs
    return Random(minMs, maxMs)
}

ScheduleClickTimer() {
    if (!isRunning)
        return
    if (activeHoldMs > 0) {
        ; 順序狀態機：若目前仍按住中，待 OnHoldReleaseTimer 釋放後自動套用新間隔
        if (!isButtonDown) {
            gapMs := Max(20, GetNextCycleMs() - activeHoldMs)
            SetTimer(DoClick, -gapMs)
        }
        return
    }
    if (isButtonDown)
        ReleaseHeldButton(false)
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
        txtSpeedInfo.Text := T("errHoldInt")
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
        txtSpeedInfo.Text := T("errJitterInt")
        txtSpeedInfo.Redraw()
        return false
    }

    if (!valid) {
        txtSpeedInfo.Opt("cFF7B7B")
        txtSpeedInfo.Text := T("errSpeedPos", activeIntervalMs)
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
    if (activeHoldMs > 0 && activeIntervalMs < activeHoldMs + 20) {
        txtSpeedInfo.Text := T("infoCycle", cycleMs, jitterTag, activeHoldMs)
    } else if (activeHoldMs > 0) {
        txtSpeedInfo.Text := T("infoIntervalHold", ms, jitterTag, Format("{:.1f}", actualCps), activeHoldMs)
    } else {
        suffix := clamped ? T("infoClamped") : ""
        txtSpeedInfo.Text := T("infoInterval", ms, jitterTag, Format("{:.1f}", actualCps), suffix)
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
    hkEdit.Visible := isKb
    hkEdit.Enabled := isKb
    edHkDisabled.Value := FormatKeyboardHotkeyDisplay(cfg.keyboardHotkey)
    edHkDisabled.Visible := !isKb
    btnApplyHk.Enabled := isKb
}

OnHotkeyTypeChanged() {
    UpdateHotkeyControlEnabled()
    ApplyHotkeyFromUI(false)
}

ResetStatusAfterNotice() {
    SetTimer(ResetStatusAfterNotice, 0)
    UpdateStatusUI()
}

ApplyHotkeyFromUI(showConfirm := false) {
    global activeHotkeySpec, activeHotkeyUpSpec, activeHotkeyRaw, activeHotkeyUsesHotIf, hotkeyLatched

    if (isRunning || isCountingDown)
        StopClicking()
    SetTimer(ResetStatusAfterNotice, 0)
    hotkeyLatched := false

    newType := (ddlHkType.Value = 1) ? "Keyboard" : (ddlHkType.Value = 2 ? "XButton1" : "XButton2")

    if (newType = "Keyboard") {
        rawHk := Trim(hkEdit.Value)
        if (rawHk = "") {
            if (showConfirm)
                MsgBox(T("msgNoHk"), T("appTitle"), "Icon!")
            hkEdit.Value := cfg.keyboardHotkey
            return false
        }
        baseKey := RegExReplace(rawHk, "[\^!\+#]")
        if (baseKey = "") {
            if (showConfirm)
                MsgBox(T("msgNoHk"), T("appTitle"), "Icon!")
            hkEdit.Value := cfg.keyboardHotkey
            return false
        }
        newSpec := "*" . rawHk
        newUpSpec := "~*" . baseKey . " Up"
        useHotIf := true
    } else {
        rawHk := newType
        newSpec := "*" . newType
        newUpSpec := "*" . newType . " Up"
        useHotIf := false
    }

    ; 卸載舊熱鍵（使用原本註冊時對應嘅 HotIf 上下文）
    if (activeHotkeySpec != "") {
        if (activeHotkeyUsesHotIf)
            HotIf(hotIfAllowTrigger)
        else
            HotIf()
        try Hotkey(activeHotkeySpec, "Off")
        HotIf()
        if (activeHotkeyUpSpec != "")
            try Hotkey(activeHotkeyUpSpec, "Off")
    }

    ; 註冊新熱鍵：側鍵使用全域 HotIf() 避免焦點變化導致 Down/Up 失配
    try {
        if (useHotIf)
            HotIf(hotIfAllowTrigger)
        else
            HotIf()
        Hotkey(newSpec, OnHotkeyTrigger, "On")
        HotIf()
        Hotkey(newUpSpec, OnHotkeyRelease, "On")
    } catch as err {
        if (useHotIf)
            HotIf(hotIfAllowTrigger)
        else
            HotIf()
        try Hotkey(newSpec, "Off")
        HotIf()
        try Hotkey(newUpSpec, "Off")
        ; 嘗試恢復舊熱鍵
        if (activeHotkeySpec != "") {
            if (activeHotkeyUsesHotIf)
                HotIf(hotIfAllowTrigger)
            else
                HotIf()
            try Hotkey(activeHotkeySpec, "On")
            HotIf()
            if (activeHotkeyUpSpec != "")
                try Hotkey(activeHotkeyUpSpec, "On")
        }
        MsgBox(T("msgHkFail", rawHk, err.Message), T("appTitle"), "Icon!")
        return false
    }
    HotIf()

    activeHotkeySpec := newSpec
    activeHotkeyUpSpec := newUpSpec
    activeHotkeyRaw := rawHk
    activeHotkeyUsesHotIf := useHotIf

    cfg.hotkeyType := newType
    if (newType = "Keyboard") {
        cfg.keyboardHotkey := rawHk
        edHkDisabled.Value := FormatKeyboardHotkeyDisplay(rawHk)
    }

    SaveConfig()
    UpdateStatusUI()

    if (showConfirm) {
        txtStatus.Opt("c60CDFF")
        txtStatus.Text := T("statusHkApplied", GetHotkeyDisplayName())
        txtStatus.Redraw()
        SetTimer(ResetStatusAfterNotice, -1500)
    }
    return true
}

FormatKeyboardHotkeyDisplay(hk) {
    s := hk
    s := StrReplace(s, "^", "Ctrl+")
    s := StrReplace(s, "!", "Alt+")
    s := StrReplace(s, "+", "Shift+")
    s := StrReplace(s, "#", "Win+")
    return StrUpper(s)
}

GetHotkeyDisplayName() {
    if (cfg.hotkeyType = "XButton1")
        return T("hkMb4Short")
    if (cfg.hotkeyType = "XButton2")
        return T("hkMb5Short")

    return FormatKeyboardHotkeyDisplay(cfg.keyboardHotkey)
}

OnHotkeyTrigger(*) {
    global hotkeyLatched
    if (cfg.triggerMode = "Toggle") {
        if (hotkeyLatched)
            return
        hotkeyLatched := true
        ToggleClicking()
    } else {
        if (!isRunning) {
            StartClicking()
            SetTimer(WatchHoldKey, 15)
        }
    }
}

OnHotkeyRelease(*) {
    global hotkeyLatched
    hotkeyLatched := false
    if (cfg.triggerMode = "Hold" && isRunning) {
        StopClicking()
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
    KeyWait("LButton", "T1")
    if (cfg.triggerMode = "Hold") {
        MsgBox(T("msgHoldMode", GetHotkeyDisplayName()), T("appTitle"), "Iconi")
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
    if (isRunning && activeHoldMs <= 0 && activeJitterPct <= 0) {
        SetTimer(DoClick, GetEffectiveCycleMs())
    }
}

StopClicking() {
    global isRunning, isCountingDown, countdownRemaining
    SetTimer(ResetStatusAfterNotice, 0)
    SetTimer(CountdownTick, 0)
    SetTimer(DoClick, 0)
    SetTimer(OnHoldReleaseTimer, 0)
    SetTimer(WatchHoldKey, 0)
    ReleaseHeldButton(true)
    isCountingDown := false
    countdownRemaining := 0
    isRunning := false
    UpdateStatusUI()
}

IsCursorOverOwnApp() {
    MouseGetPos(, , &winUnderMouse)
    if (!winUnderMouse)
        return false
    if (winUnderMouse = mainGui.Hwnd)
        return true
    try return (WinGetPID("ahk_id " . winUnderMouse) = ProcessExist())
    return false
}

DoClick() {
    global isButtonDown, pressedButton
    if (!isRunning)
        return

    ; 游標停喺連點器主視窗或其下拉選單／對話框內時自動跳過點擊，防止誤自點
    if (IsCursorOverOwnApp()) {
        if (isButtonDown)
            ReleaseHeldButton(false)
        if (activeHoldMs > 0)
            SetTimer(DoClick, -50)
        else if (activeJitterPct > 0)
            SetTimer(DoClick, -GetNextCycleMs())
        return
    }

    if (activeHoldMs <= 0) {
        Click(cfg.button)
        if (isRunning && activeJitterPct > 0) {
            SetTimer(DoClick, -GetNextCycleMs())
        }
        return
    }

    ; 嚴格順序狀態機：Down -> (activeHoldMs) -> OnHoldReleaseTimer(Up) -> (gapMs >= 20ms) -> 下一次 Down
    SetTimer(DoClick, 0)
    if (isButtonDown)
        ReleaseHeldButton(false)
    pressedButton := cfg.button
    isButtonDown := true
    Click(pressedButton . " Down")
    SetTimer(OnHoldReleaseTimer, -activeHoldMs)
}

OnHoldReleaseTimer() {
    ReleaseHeldButton(false)
    if (isRunning) {
        gapMs := Max(20, GetNextCycleMs() - activeHoldMs)
        SetTimer(DoClick, -gapMs)
    }
}

ReleaseHeldButton(forceCheckOs := false) {
    global isButtonDown, pressedButton
    SetTimer(OnHoldReleaseTimer, 0)
    if (isButtonDown && pressedButton != "") {
        try Click(pressedButton . " Up")
        isButtonDown := false
        pressedButton := ""
    }
    if (forceCheckOs) {
        ; 強制檢查 Windows 邏輯按鍵狀態：實體未按住但系統仍為按下時立即補發放開訊號
        if (GetKeyState("LButton") && !GetKeyState("LButton", "P"))
            DllCall("mouse_event", "UInt", 0x0004, "UInt", 0, "UInt", 0, "UInt", 0, "UPtr", 0) ; MOUSEEVENTF_LEFTUP
        if (GetKeyState("RButton") && !GetKeyState("RButton", "P"))
            DllCall("mouse_event", "UInt", 0x0010, "UInt", 0, "UInt", 0, "UInt", 0, "UPtr", 0) ; MOUSEEVENTF_RIGHTUP
        if (GetKeyState("XButton1") && !GetKeyState("XButton1", "P"))
            DllCall("mouse_event", "UInt", 0x0100, "UInt", 0, "UInt", 0, "UInt", 1, "UPtr", 0) ; MOUSEEVENTF_XUP (XBUTTON1)
        if (GetKeyState("XButton2") && !GetKeyState("XButton2", "P"))
            DllCall("mouse_event", "UInt", 0x0100, "UInt", 0, "UInt", 0, "UInt", 2, "UPtr", 0) ; MOUSEEVENTF_XUP (XBUTTON2)
    }
}

UpdateStatusUI() {
    hkName := GetHotkeyDisplayName()
    btnLabel := (cfg.button = "Left") ? T("rbLeft") : T("rbRight")

    btnStart.Text := T("btnStart") . " (" . hkName . ")"
    btnStop.Text := T("btnStop") . " (" . hkName . ")"

    if (isCountingDown) {
        txtStatus.Opt("c60CDFF")
        txtStatus.Text := T("statusCountdown", Format("{:.1f}", countdownRemaining / 10.0))
        txtStatus.Redraw()
        btnStart.Enabled := false
        btnStop.Enabled := true
    } else if (isRunning) {
        txtStatus.Opt("c6CCB5F")
        txtStatus.Text := T("statusRunning", btnLabel)
        txtStatus.Redraw()
        btnStart.Enabled := false
        btnStop.Enabled := true
    } else {
        txtStatus.Opt("cA8A8A8")
        txtStatus.Text := T("statusIdle", hkName)
        txtStatus.Redraw()
        btnStart.Enabled := true
        btnStop.Enabled := false
    }
}

SaveConfig() {
    try {
        IniWrite(cfg.language, configPath, "Settings", "Language")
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
    if (hDarkDisabledBrush)
        DllCall("DeleteObject", "Ptr", hDarkDisabledBrush)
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

OnCtlColorStaticDark(wParam, lParam, msg, hwnd) {
    global darkDisabledTextColor, darkDisabledCtrlColor, hDarkDisabledBrush
    if (IsSet(edHkDisabled) && lParam = edHkDisabled.Hwnd) {
        DllCall("SetTextColor", "Ptr", wParam, "UInt", darkDisabledTextColor)
        DllCall("SetBkColor", "Ptr", wParam, "UInt", darkDisabledCtrlColor)
        return hDarkDisabledBrush
    }
}
