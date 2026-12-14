; =============================================================================
;  CalcQuiz 1.1.0
;  AutoIt3 桌面計算機 + 答題測驗
;
;  檔案：CalcQuiz.au3
;  版本：1.1.0
;  授權：MIT（完整條文見同目錄 LICENSE）
;  語言：繁體中文 / English 雙語，切換鈕在標題列右側，選擇存於同目錄 語言設定.ini
;
;  設計原則：
;    1. 單一檔案、無外部依賴、不連網、不寫登錄檔、不需管理員權限。
;    2. 介面文字與程式註解一律繁體中文。
;    3. 求值層、出題層、介面層各自獨立，介面只負責調度。
;
;  結構：
;    一、常數與全域變數
;    二、程式進入點
;    三、介面建立與版面配置
;    四、介面互動（按鍵、頁面切換、狀態列）
;    五、表示式求值層（記號解析、四則、函數、百分比、階乘）
;    六、答題測驗層（出題、作答、統計、評分）
;    七、鍵盤輸入
;    八、共用小工具
; =============================================================================

#NoTrayIcon
#include <GUIConstantsEx.au3>
#include <WindowsConstants.au3>
#include <EditConstants.au3>
#include <StaticConstants.au3>
#include <ButtonConstants.au3>
#include <Misc.au3>

Opt("MustDeclareVars", 1)

; ─────────────────────────────────────────────────────────────────────────────
;  一、常數與全域變數
; ─────────────────────────────────────────────────────────────────────────────

; 字型
Global Const $FONT_UI = "Microsoft JhengHei UI"
Global Const $FONT_MONO = "Consolas"

; 顏色一律以 RGB 定義；GUICtrlSetColor 與 GUISetBkColor 需經 _BGR() 轉換
Global Const $COL_BG = 0xF3F5F9
Global Const $COL_CARD = 0xFFFFFF
Global Const $COL_HEADER = 0x27313F
Global Const $COL_ACCENT = 0x4C8BF5
Global Const $COL_ACCENT_DARK = 0x3F7BE0
Global Const $COL_TEXT = 0x1F2A37
Global Const $COL_MUTED = 0x6B7A90
Global Const $COL_KEY = 0xFFFFFF
Global Const $COL_KEY_FN = 0xE7EDF7
Global Const $COL_KEY_OP = 0xDCE7FB
Global Const $COL_OK = 0x1E8E55
Global Const $COL_ERR = 0xC0392B

; 版面常數
Global Const $PAD = 20
Global Const $GAP = 8
Global Const $HDR_H = 52
Global Const $STATUS_H = 26

; 視窗與控件
Global $hGUI = 0
Global $btnGuard = 0
Global $lblHeader = 0, $lblTitle = 0, $btnPageCalc = 0, $btnPageQuiz = 0, $lblStatus = 0
Global $inpExpr = 0, $lblResult = 0
Global $aFnBtn[14], $aFnTok[14]
Global $aKeyBtn[5][5], $aKeyTok[5][5]
Global $lblCount = 0, $cboCount = 0, $btnQuizStart = 0, $lblProgress = 0
Global $lblQuestion = 0, $inpAnswer = 0, $btnSubmit = 0, $lblFeedback = 0, $edtReport = 0

Global $g_iMinWinW = 792, $g_iMinWinH = 700
Global $g_iPage = 0

; 語言層
Global Const $LANG_ZH = 0
Global Const $LANG_EN = 1
Global $g_iLang = $LANG_ZH
Global $g_sIniPath = @ScriptDir & "\語言設定.ini"
Global $lblLang = 0
Global $g_aLZh, $g_aLEn

; 計算機狀態
Global $g_sExpr = ""
Global $g_sDisplay = "0"
Global $g_bDegrees = True

; 求值狀態
Global $g_sEvalSrc = ""
Global $g_iEvalPos = 1
Global $g_bEvalErr = False
Global $g_sEvalErrMsg = ""

; 版面狀態（記住上次排版時的用戶區尺寸，供主迴圈偵測變更）
Global $g_iLayW = 0
Global $g_iLayH = 0

; 測驗狀態
Global Const $MAX_Q = 20
Global $g_bQuizOn = False
Global $g_iQCount = 0
Global $g_iQIdx = 0
Global $g_iQRight = 0
Global $aQShow[$MAX_Q + 1]
Global $aQCalc[$MAX_Q + 1]
Global $aQTruth[$MAX_Q + 1]
Global $aQUser[$MAX_Q + 1]
Global $aQOk[$MAX_Q + 1]
Global $aQAns[$MAX_Q + 1]

; 鍵盤對照（VK 代碼 → 動作代號）
Global $aKeyMap[29][2] = [ _
    ["30", "0"], ["31", "1"], ["32", "2"], ["33", "3"], ["34", "4"], _
    ["35", "5"], ["36", "6"], ["37", "7"], ["38", "8"], ["39", "9"], _
    ["60", "0"], ["61", "1"], ["62", "2"], ["63", "3"], ["64", "4"], _
    ["65", "5"], ["66", "6"], ["67", "7"], ["68", "8"], ["69", "9"], _
    ["6B", "+"], ["6D", "-"], ["BD", "-"], ["6A", "*"], ["6F", "/"], _
    ["BE", "."], ["0D", "="], ["08", "BS"], ["1B", "CLR"] ]
Global $aKeyDown[29]

; ─────────────────────────────────────────────────────────────────────────────
;  二、程式進入點
; ─────────────────────────────────────────────────────────────────────────────

SRandom(TimerInit())

_LoadLang()
_CreateUI()
_ApplyStyle()
_Layout()
_ShowPage(0)
_SetStatus(_T(12))
GUISetState(@SW_SHOW, $hGUI)

GUIRegisterMsg($WM_GETMINMAXINFO, "_WM_GETMINMAXINFO")

_MainLoop()

; ─────────────────────────────────────────────────────────────────────────────
;  三、介面建立與版面配置
; ─────────────────────────────────────────────────────────────────────────────

Func _CreateUI()
    $hGUI = GUICreate(_T(0), 760, 620, -1, -1, $WS_OVERLAPPEDWINDOW)
    GUISetBkColor(_BGR($COL_BG), $hGUI)

    ; 置於畫面外的預設鈕：Enter 的隱式按鈕啟動會落到這裡，避免誤觸其他按鈕
    $btnGuard = GUICtrlCreateButton("", -40, -40, 1, 1, $BS_DEFPUSHBUTTON)

    ; 標題列
    $lblHeader = GUICtrlCreateLabel("", 0, 0, 760, $HDR_H, $SS_NOTIFY)
    GUICtrlSetBkColor($lblHeader, $COL_HEADER)

    $lblTitle = GUICtrlCreateLabel(_T(1), $PAD, 14, 360, 26)
    GUICtrlSetBkColor($lblTitle, $COL_HEADER)
    GUICtrlSetColor($lblTitle, _BGR(0xFFFFFF))
    GUICtrlSetFont($lblTitle, 14, 700, 0, $FONT_UI)

    $btnPageCalc = GUICtrlCreateButton(_T(2), 0, 0, 104, 30)
    $btnPageQuiz = GUICtrlCreateButton(_T(3), 0, 0, 104, 30)

    ; 語言切換牌（顯示用；點擊由 _HitHeaderTab 依 X 座標判定）
    $lblLang = GUICtrlCreateLabel(_T(64), 0, 0, 118, 26, BitOR($SS_CENTER, $SS_CENTERIMAGE))
    GUICtrlSetBkColor($lblLang, 0x3A4757)
    GUICtrlSetColor($lblLang, _BGR(0xFFFFFF))
    GUICtrlSetFont($lblLang, 9.5, 400, 0, $FONT_UI)

    ; ── 計算機頁 ──
    $inpExpr = GUICtrlCreateInput("", $PAD, 68, 720, 36, BitOR($ES_READONLY, $ES_RIGHT))
    GUICtrlSetFont($inpExpr, 14, 400, 0, $FONT_MONO)
    GUICtrlSetBkColor($inpExpr, $COL_CARD)
    GUICtrlSetColor($inpExpr, _BGR($COL_TEXT))

    $lblResult = GUICtrlCreateLabel("0", $PAD, 110, 720, 50, BitOR($SS_RIGHT, $SS_CENTERIMAGE))
    GUICtrlSetFont($lblResult, 26, 700, 0, $FONT_MONO)
    GUICtrlSetColor($lblResult, _BGR($COL_TEXT))
    GUICtrlSetBkColor($lblResult, $COL_BG)

    ; 函數列：兩排共 14 顆
    Local $aFn[14] = ["sin", "cos", "tan", "asin", "acos", "atan", "度數", "√", "abs", "ln", "log", "exp", "^", "!"]
    Local $aFnIns[14] = ["sin", "cos", "tan", "asin", "acos", "atan", "度數", "√", "abs", "ln", "log", "exp", "^", "!"]
    Local $i
    For $i = 0 To 13
        $aFnTok[$i] = $aFnIns[$i]
        $aFnBtn[$i] = GUICtrlCreateButton($aFn[$i], 0, 0, 90, 30)
    Next
    GUICtrlSetData($aFnBtn[6], _T(4))

    ; 主鍵盤：5 × 5（最後一列「＝」跨兩欄）
    Local $aKey[5][5] = [ _
        ["C", "⌫", "(", ")", "÷"], _
        ["7", "8", "9", "%", "×"], _
        ["4", "5", "6", "π", "−"], _
        ["1", "2", "3", "e", "+"], _
        ["±", "0", ".", "＝", ""] ]
    Local $r, $c
    For $r = 0 To 4
        For $c = 0 To 4
            $aKeyTok[$r][$c] = $aKey[$r][$c]
            If $aKey[$r][$c] = "" Then
                $aKeyBtn[$r][$c] = 0
            Else
                $aKeyBtn[$r][$c] = GUICtrlCreateButton($aKey[$r][$c], 0, 0, 120, 50)
            EndIf
        Next
    Next

    ; ── 答題測驗頁 ──
    $lblCount = GUICtrlCreateLabel(_T(6), $PAD, 76, 44, 22)
    GUICtrlSetFont($lblCount, 10, 400, 0, $FONT_UI)
    GUICtrlSetColor($lblCount, _BGR($COL_MUTED))
    GUICtrlSetBkColor($lblCount, $COL_BG)

    $cboCount = GUICtrlCreateCombo("", $PAD + 48, 68, 84, 26)
    GUICtrlSetData($cboCount, "5|10|20", "10")
    GUICtrlSetFont($cboCount, 10, 400, 0, $FONT_UI)

    $btnQuizStart = GUICtrlCreateButton(_T(7), $PAD + 142, 68, 124, 32)

    $lblProgress = GUICtrlCreateLabel(_T(9), 0, 76, 260, 22, $SS_RIGHT)
    GUICtrlSetFont($lblProgress, 10, 400, 0, $FONT_UI)
    GUICtrlSetColor($lblProgress, _BGR($COL_MUTED))
    GUICtrlSetBkColor($lblProgress, $COL_BG)

    $lblQuestion = GUICtrlCreateLabel(_T(10), $PAD, 112, 720, 60, BitOR($SS_CENTER, $SS_CENTERIMAGE))
    GUICtrlSetFont($lblQuestion, 18, 700, 0, $FONT_UI)
    GUICtrlSetColor($lblQuestion, _BGR($COL_TEXT))
    GUICtrlSetBkColor($lblQuestion, $COL_BG)

    $inpAnswer = GUICtrlCreateInput("", $PAD, 182, 572, 38)
    GUICtrlSetFont($inpAnswer, 14, 400, 0, $FONT_MONO)

    $btnSubmit = GUICtrlCreateButton(_T(11), 604, 182, 136, 38)

    $lblFeedback = GUICtrlCreateLabel("", $PAD, 228, 720, 26)
    GUICtrlSetFont($lblFeedback, 10, 700, 0, $FONT_UI)
    GUICtrlSetColor($lblFeedback, _BGR($COL_MUTED))
    GUICtrlSetBkColor($lblFeedback, $COL_BG)

    $edtReport = GUICtrlCreateEdit("", $PAD, 262, 720, 326, BitOR($ES_MULTILINE, $ES_READONLY, $WS_VSCROLL))
    GUICtrlSetFont($edtReport, 10, 400, 0, $FONT_MONO)
    GUICtrlSetBkColor($edtReport, $COL_CARD)
    GUICtrlSetColor($edtReport, _BGR($COL_TEXT))

    ; 狀態列
    $lblStatus = GUICtrlCreateLabel("", $PAD, 590, 720, 20)
    GUICtrlSetFont($lblStatus, 9, 400, 0, $FONT_UI)
    GUICtrlSetColor($lblStatus, _BGR($COL_MUTED))
    GUICtrlSetBkColor($lblStatus, $COL_BG)

    ; 記下預設尺寸作為最小尺寸
    Local $aWin = WinGetPos($hGUI)
    If IsArray($aWin) Then
        $g_iMinWinW = $aWin[2]
        $g_iMinWinH = $aWin[3]
    EndIf
EndFunc

; 顏色與樣式
Func _ApplyStyle()
    Local $i
    _StyleBtn($btnPageCalc, $COL_ACCENT, 0xFFFFFF, 10, 700)
    _StyleBtn($btnPageQuiz, $COL_CARD, $COL_TEXT, 10, 400)

    ; 函數鍵
    For $i = 0 To 13
        _StyleBtn($aFnBtn[$i], $COL_KEY_FN, $COL_TEXT, 10, 400)
    Next
    _StyleBtn($aFnBtn[6], $COL_ACCENT, 0xFFFFFF, 10, 700)

    ; 主鍵盤
    Local $r, $c, $sTok
    For $r = 0 To 4
        For $c = 0 To 4
            If $aKeyBtn[$r][$c] = 0 Then ContinueLoop
            $sTok = $aKeyTok[$r][$c]
            If $sTok = "＝" Then
                _StyleBtn($aKeyBtn[$r][$c], $COL_ACCENT, 0xFFFFFF, 16, 700)
            ElseIf $sTok = "÷" Or $sTok = "×" Or $sTok = "−" Or $sTok = "+" Then
                _StyleBtn($aKeyBtn[$r][$c], $COL_KEY_OP, $COL_ACCENT_DARK, 15, 700)
            ElseIf $sTok = "C" Then
                _StyleBtn($aKeyBtn[$r][$c], $COL_KEY, $COL_ERR, 14, 700)
            ElseIf $sTok = "⌫" Then
                _StyleBtn($aKeyBtn[$r][$c], $COL_KEY, $COL_MUTED, 14, 400)
            Else
                _StyleBtn($aKeyBtn[$r][$c], $COL_KEY, $COL_TEXT, 15, 700)
            EndIf
        Next
    Next

    _StyleBtn($btnQuizStart, $COL_ACCENT, 0xFFFFFF, 10, 700)
    _StyleBtn($btnSubmit, $COL_ACCENT, 0xFFFFFF, 11, 700)
EndFunc

Func _StyleBtn($id, $iBkRGB, $iFgRGB, $iSize, $iWeight)
    GUICtrlSetBkColor($id, $iBkRGB)
    GUICtrlSetColor($id, _BGR($iFgRGB))
    GUICtrlSetFont($id, $iSize, $iWeight, 0, $FONT_UI)
EndFunc

Func _Layout()
    Local $aClient = WinGetClientSize($hGUI)
    Local $iW, $iH
    If IsArray($aClient) Then
        $iW = $aClient[0]
        $iH = $aClient[1]
    Else
        $iW = 760
        $iH = 620
    EndIf

    GUICtrlSetPos($lblHeader, 0, 0, $iW, $HDR_H)
    Local $iLangW = 118
    Local $iLangL = $iW - $PAD - 104 - $GAP - 104 - $GAP - $iLangW
    GUICtrlSetPos($lblTitle, $PAD, 14, $iLangL - $PAD - 12, 26)
    GUICtrlSetPos($lblLang, $iLangL, 13, $iLangW, 26)
    GUICtrlSetPos($btnPageQuiz, $iW - $PAD - 104, 11, 104, 30)
    GUICtrlSetPos($btnPageCalc, $iW - $PAD - 104 - $GAP - 104, 11, 104, 30)

    Local $iTop = $HDR_H + 16
    Local $iBodyW = $iW - 2 * $PAD

    ; 計算機頁
    GUICtrlSetPos($inpExpr, $PAD, $iTop, $iBodyW, 36)
    GUICtrlSetPos($lblResult, $PAD, $iTop + 42, $iBodyW, 50)

    Local $iFnGap = 6
    Local $iFnW = Int(($iBodyW - 6 * $iFnGap) / 7)
    Local $iFnH = 30
    Local $iFnY = $iTop + 102
    Local $i
    For $i = 0 To 6
        GUICtrlSetPos($aFnBtn[$i], $PAD + $i * ($iFnW + $iFnGap), $iFnY, $iFnW, $iFnH)
    Next
    For $i = 7 To 13
        GUICtrlSetPos($aFnBtn[$i], $PAD + ($i - 7) * ($iFnW + $iFnGap), $iFnY + $iFnH + 6, $iFnW, $iFnH)
    Next

    Local $iKeyTop = $iFnY + 2 * $iFnH + 6 + 16
    Local $iKeyBottom = $iH - $STATUS_H - 12
    Local $iKeyW = Int(($iBodyW - 4 * $GAP) / 5)
    Local $iKeyH = Int(($iKeyBottom - $iKeyTop - 4 * $GAP) / 5)
    If $iKeyH < 34 Then $iKeyH = 34
    Local $r, $c, $iCellW
    For $r = 0 To 4
        For $c = 0 To 4
            If $aKeyBtn[$r][$c] = 0 Then ContinueLoop
            $iCellW = $iKeyW
            If $r = 4 And $c = 3 Then $iCellW = 2 * $iKeyW + $GAP
            GUICtrlSetPos($aKeyBtn[$r][$c], $PAD + $c * ($iKeyW + $GAP), $iKeyTop + $r * ($iKeyH + $GAP), $iCellW, $iKeyH)
        Next
    Next

    ; 答題測驗頁
    ; 「題數／Questions」標籤依語言實際字寬配置，避免英文被下拉框蓋住
    Local $iCntW = _TextWidthPx(_T(6), 10, 400) + 8
    GUICtrlSetPos($lblCount, $PAD, $iTop + 8, $iCntW, 22)
    GUICtrlSetPos($cboCount, $PAD + $iCntW + 6, $iTop, 84, 26)
    GUICtrlSetPos($btnQuizStart, $PAD + $iCntW + 6 + 84 + 10, $iTop, 124, 32)
    GUICtrlSetPos($lblProgress, $iW - $PAD - 260, $iTop + 8, 260, 22)

    Local $iQy = $iTop + 44
    GUICtrlSetPos($lblQuestion, $PAD, $iQy, $iBodyW, 60)
    Local $iAnsY = $iQy + 70
    GUICtrlSetPos($inpAnswer, $PAD, $iAnsY, $iBodyW - 148, 38)
    GUICtrlSetPos($btnSubmit, $iW - $PAD - 138, $iAnsY, 138, 38)
    GUICtrlSetPos($lblFeedback, $PAD, $iAnsY + 46, $iBodyW, 26)
    Local $iRepY = $iAnsY + 80
    GUICtrlSetPos($edtReport, $PAD, $iRepY, $iBodyW, $iH - $STATUS_H - 8 - $iRepY)

    GUICtrlSetPos($lblStatus, $PAD, $iH - $STATUS_H, $iBodyW, 20)

    $g_iLayW = $iW
    $g_iLayH = $iH

    ; 標題列是覆蓋整個上方區域的 Label，實際會蓋在頁籤按鈕上面，
    ; 點擊因此被它吃掉。這裡讓它也能回報點擊（見 _MainLoop 的 $lblHeader），
    ; 由滑鼠 X 座標判定要切到哪一頁，確保頁籤一定切得動。
EndFunc

; 量測文字像素寬度：用視窗自己的 DC 與介面字型，跨語系都準
Func _TextWidthPx($sText, $iPt, $iWeight)
    Local $aDC = DllCall("user32.dll", "handle", "GetDC", "hwnd", $hGUI)
    If @error Or $aDC[0] = 0 Then Return StringLen($sText) * 12
    Local $hDC = $aDC[0]
    Local $iDpi = DllCall("gdi32.dll", "int", "GetDeviceCaps", "handle", $hDC, "int", 90)
    If @error Then $iDpi = 96
    Local $iDpiVal = $iDpi[0]
    If $iDpiVal < 72 Then $iDpiVal = 96

    Local $tLF = DllStructCreate("int lfHeight;int lfWidth;int lfEscapement;int lfOrientation;int lfWeight;" & _
            "byte lfItalic;byte lfUnderline;byte lfStrikeOut;byte lfCharSet;byte lfOutPrecision;" & _
            "byte lfClipPrecision;byte lfQuality;byte lfPitchAndFamily;wchar lfFaceName[32]")
    DllStructSetData($tLF, "lfHeight", -Round($iPt * $iDpiVal / 72))
    DllStructSetData($tLF, "lfWeight", $iWeight)
    DllStructSetData($tLF, "lfCharSet", 1)
    DllStructSetData($tLF, "lfFaceName", $FONT_UI)

    Local $aFont = DllCall("gdi32.dll", "handle", "CreateFontIndirectW", "ptr", DllStructGetPtr($tLF))
    If @error Or $aFont[0] = 0 Then
        DllCall("user32.dll", "int", "ReleaseDC", "hwnd", $hGUI, "handle", $hDC)
        Return StringLen($sText) * 12
    EndIf

    Local $aOld = DllCall("gdi32.dll", "handle", "SelectObject", "handle", $hDC, "handle", $aFont[0])
    Local $tSz = DllStructCreate("long cx;long cy")
    DllCall("gdi32.dll", "bool", "GetTextExtentPoint32W", "handle", $hDC, "wstr", $sText, "int", StringLen($sText), "ptr", DllStructGetPtr($tSz))
    Local $iWpx = DllStructGetData($tSz, "cx")

    If Not @error And IsArray($aOld) Then DllCall("gdi32.dll", "handle", "SelectObject", "handle", $hDC, "handle", $aOld[0])
    DllCall("gdi32.dll", "bool", "DeleteObject", "handle", $aFont[0])
    DllCall("user32.dll", "int", "ReleaseDC", "hwnd", $hGUI, "handle", $hDC)
    Return $iWpx
EndFunc

; 取得滑鼠在視窗用戶區的 X 座標（統一用螢幕座標換算，避免座標系不一致）
Func _CursorClientX()
    Local $tPt = DllStructCreate("int X;int Y")
    DllCall("user32.dll", "bool", "GetCursorPos", "ptr", DllStructGetPtr($tPt))
    DllCall("user32.dll", "bool", "ScreenToClient", "hwnd", $hGUI, "ptr", DllStructGetPtr($tPt))
    Return DllStructGetData($tPt, "X")
EndFunc

; 依滑鼠 X 座標判定使用者點的是「計算機」還是「答題測驗」頁籤
Func _HitHeaderTab($iX)
    Local $aClient = WinGetClientSize($hGUI)
    Local $iW = 760
    If IsArray($aClient) Then $iW = $aClient[0]
    Local $iQuizL = $iW - $PAD - 104
    Local $iCalcL = $iQuizL - $GAP - 104
    Local $iLangW = 118
    Local $iLangL = $iCalcL - $GAP - $iLangW
    If $iX >= $iQuizL And $iX <= ($iQuizL + 104) Then Return 1
    If $iX >= $iCalcL And $iX <= ($iCalcL + 104) Then Return 0
    If $iX >= $iLangL And $iX <= ($iLangL + $iLangW) Then Return 2
    Return -1
EndFunc

Func _WM_GETMINMAXINFO($hWnd, $iMsg, $wParam, $lParam)
    #forceref $iMsg, $wParam
    If $hWnd = $hGUI And $lParam <> 0 Then
        Local $tInfo = DllStructCreate("long;long;long;long;long;long;long;long;long;long", $lParam)
        DllStructSetData($tInfo, 7, $g_iMinWinW)
        DllStructSetData($tInfo, 8, $g_iMinWinH)
    EndIf
    Return $GUI_RUNDEFMSG
EndFunc

; ─────────────────────────────────────────────────────────────────────────────
;  四、介面互動
; ─────────────────────────────────────────────────────────────────────────────

Func _MainLoop()
    Local $msg, $sTok
    While True
        $msg = GUIGetMsg()
        Switch $msg
            Case $GUI_EVENT_CLOSE
                ExitLoop
            Case $GUI_EVENT_RESIZED
                _Layout()
            Case $btnGuard
                ; 攔下 Enter 的隱式啟動，不做事
            Case $btnPageCalc
                _ShowPage(0)
            Case $btnPageQuiz
                _ShowPage(1)
            Case $lblHeader
                ; 標題列 Label 蓋在頁籤之上，點擊會落在這裡；
                ; 依滑鼠 X 座標判定使用者按的是哪個頁籤
                Switch _HitHeaderTab(_CursorClientX())
                    Case 1
                        _ShowPage(1)
                    Case 0
                        _ShowPage(0)
                    Case 2
                        _ToggleLang()
                EndSwitch
            Case $btnQuizStart
                _QuizStart()
            Case $btnSubmit
                _QuizSubmit()
            Case Else
                If $msg <> 0 Then
                    $sTok = _LookupToken($msg)
                    If $sTok <> "" Then
                        _HandleToken($sTok)
                        _FocusWindow()
                    EndIf
                EndIf
        EndSwitch

        ; 直接比對用戶區尺寸：GUI_EVENT_RESIZED 在部分情況下不會送出，
        ; 只靠事件會漏掉縮放，這裡主動偵測並重排版面。
        Local $aCS = WinGetClientSize($hGUI)
        If IsArray($aCS) Then
            If $aCS[0] <> $g_iLayW Or $aCS[1] <> $g_iLayH Then _Layout()
        EndIf

        _PollKeys()
        Sleep(15)
    WEnd
EndFunc

Func _ShowPage($iPage)
    $g_iPage = $iPage
    Local $bCalc = ($iPage = 0)
    Local $iState = $GUI_HIDE
    If $bCalc Then $iState = $GUI_SHOW

    GUICtrlSetState($inpExpr, $iState)
    GUICtrlSetState($lblResult, $iState)
    Local $i
    For $i = 0 To 13
        GUICtrlSetState($aFnBtn[$i], $iState)
    Next
    Local $r, $c
    For $r = 0 To 4
        For $c = 0 To 4
            If $aKeyBtn[$r][$c] = 0 Then ContinueLoop
            GUICtrlSetState($aKeyBtn[$r][$c], $iState)
        Next
    Next

    If $bCalc Then
        $iState = $GUI_HIDE
    Else
        $iState = $GUI_SHOW
    EndIf
    GUICtrlSetState($lblCount, $iState)
    GUICtrlSetState($cboCount, $iState)
    GUICtrlSetState($btnQuizStart, $iState)
    GUICtrlSetState($lblProgress, $iState)
    GUICtrlSetState($lblQuestion, $iState)
    GUICtrlSetState($inpAnswer, $iState)
    GUICtrlSetState($btnSubmit, $iState)
    GUICtrlSetState($lblFeedback, $iState)
    GUICtrlSetState($edtReport, $iState)

    If $bCalc Then
        _StyleBtn($btnPageCalc, $COL_ACCENT, 0xFFFFFF, 10, 700)
        _StyleBtn($btnPageQuiz, $COL_CARD, $COL_TEXT, 10, 400)
        _SetStatus(_T(13))
        _FocusWindow()
    Else
        _StyleBtn($btnPageCalc, $COL_CARD, $COL_TEXT, 10, 400)
        _StyleBtn($btnPageQuiz, $COL_ACCENT, 0xFFFFFF, 10, 700)
        If $g_bQuizOn Then
            ControlFocus($hGUI, "", $inpAnswer)
            _SetStatus(_T(14))
        Else
            _SetStatus(_T(15))
            _FocusWindow()
        EndIf
    EndIf
EndFunc

Func _LookupToken($id)
    Local $i
    For $i = 0 To 13
        If $id = $aFnBtn[$i] Then Return $aFnTok[$i]
    Next
    Local $r, $c
    For $r = 0 To 4
        For $c = 0 To 4
            If $aKeyBtn[$r][$c] <> 0 Then
                If $id = $aKeyBtn[$r][$c] Then Return $aKeyTok[$r][$c]
            EndIf
        Next
    Next
    Return ""
EndFunc

Func _HandleToken($sTok)
    Local $sAppend = ""

    Switch $sTok
        Case "C"
            $g_sExpr = ""
            _RefreshExpr()
            _SetResult("0", False)
            _SetFeedback("", $COL_MUTED)
            _SetStatus(_T(16))
            Return
        Case "⌫"
            If StringLen($g_sExpr) > 0 Then
                $g_sExpr = StringLeft($g_sExpr, StringLen($g_sExpr) - 1)
            EndIf
            _RefreshExpr()
            If $g_sExpr = "" Then
                _SetResult("0", False)
            Else
                _LivePreview()
            EndIf
            Return
        Case "±"
            _ToggleSign()
            _RefreshExpr()
            _LivePreview()
            Return
        Case "＝"
            _DoEquals()
            Return
        Case "度數"
            $g_bDegrees = Not $g_bDegrees
            If $g_bDegrees Then
                GUICtrlSetData($aFnBtn[6], _T(4))
            Else
                GUICtrlSetData($aFnBtn[6], _T(5))
            EndIf
            _LivePreview()
            Return
        Case "("
            $sAppend = "("
        Case ")"
            $sAppend = ")"
        Case "%"
            $sAppend = "%"
        Case "π"
            $sAppend = "pi"
        Case "e"
            $sAppend = "e"
        Case "÷"
            $sAppend = "/"
        Case "×"
            $sAppend = "*"
        Case "−"
            $sAppend = "-"
        Case "+", "-", "*", "/", "^", "!"
            $sAppend = $sTok
        Case "sin", "cos", "tan", "asin", "acos", "atan", "abs", "ln", "log", "exp"
            $sAppend = $sTok & "("
        Case "√"
            $sAppend = "sqrt("
        Case "0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "."
            $sAppend = $sTok
        Case Else
            Return
    EndSwitch

    If $sAppend <> "" Then
        If StringLen($g_sExpr) >= 80 Then
            _SetStatus(_T(17))
            Return
        EndIf
        $g_sExpr &= $sAppend
    EndIf

    _RefreshExpr()
    _LivePreview()
EndFunc

Func _RefreshExpr()
    GUICtrlSetData($inpExpr, $g_sExpr)
EndFunc

Func _LivePreview()
    Local $sErr, $v
    If $g_sExpr = "" Then
        _SetResult("0", False)
        Return
    EndIf
    If _Calc($g_sExpr, $sErr, $v) Then
        _SetResult(_FmtNum($v), False)
    EndIf
EndFunc

Func _DoEquals()
    Local $sErr, $v
    If $g_sExpr = "" Then
        _SetStatus(_T(18))
        Return
    EndIf
    If _Calc($g_sExpr, $sErr, $v) Then
        _SetResult(_FmtNum($v), False)
        _SetStatus(_T(19) & _FmtNum($v))
    Else
        _SetResult($sErr, True)
        _SetStatus(_T(20) & $sErr)
    EndIf
EndFunc

Func _ToggleSign()
    If $g_sExpr = "" Then Return
    If StringLeft($g_sExpr, 2) = "-(" And StringRight($g_sExpr, 1) = ")" Then
        $g_sExpr = StringMid($g_sExpr, 3, StringLen($g_sExpr) - 3)
    Else
        $g_sExpr = "-(" & $g_sExpr & ")"
    EndIf
EndFunc

Func _SetResult($sText, $bError)
    Local $iLen = StringLen($sText)
    Local $iSize = 26
    Local $sFont = $FONT_MONO
    Local $iColor = $COL_TEXT
    If $bError Then
        $iSize = 13
        $sFont = $FONT_UI
        $iColor = $COL_ERR
    Else
        If $iLen > 22 Then
            $iSize = 14
        ElseIf $iLen > 15 Then
            $iSize = 18
        EndIf
    EndIf
    GUICtrlSetFont($lblResult, $iSize, 700, 0, $sFont)
    GUICtrlSetColor($lblResult, _BGR($iColor))
    GUICtrlSetData($lblResult, $sText)
    $g_sDisplay = $sText
EndFunc

Func _SetStatus($sText)
    GUICtrlSetData($lblStatus, $sText)
EndFunc

Func _SetFeedback($sText, $iColorRGB)
    GUICtrlSetColor($lblFeedback, _BGR($iColorRGB))
    GUICtrlSetData($lblFeedback, $sText)
EndFunc

; ─────────────────────────────────────────────────────────────────────────────
;  五、表示式求值層
; ─────────────────────────────────────────────────────────────────────────────

; 對外入口：成功回傳 True，值放在 $vOut；失敗回傳 False，原因放在 $sErrMsg
Func _Calc($sExpr, ByRef $sErrMsg, ByRef $vOut)
    Local $s = _NormalizeExpr($sExpr)
    $sErrMsg = ""
    If $s = "" Then
        $sErrMsg = _T(18)
        Return False
    EndIf

    $g_sEvalSrc = $s
    $g_iEvalPos = 1
    $g_bEvalErr = False
    $g_sEvalErrMsg = ""

    Local $aRes = _PExpr()
    If $g_bEvalErr Then
        $sErrMsg = $g_sEvalErrMsg
        Return False
    EndIf

    _PSkipSpace()
    If $g_iEvalPos <= StringLen($g_sEvalSrc) Then
        $sErrMsg = _T(46)
        Return False
    EndIf

    If $aRes[1] Then $aRes[0] = $aRes[0] / 100
    If Abs($aRes[0]) > 1E15 Then
        $sErrMsg = _T(45)
        Return False
    EndIf

    $vOut = $aRes[0]
    Return True
EndFunc

Func _NormalizeExpr($sExpr)
    Local $s = StringStripWS($sExpr, 3)
    $s = StringReplace($s, "×", "*")
    $s = StringReplace($s, "÷", "/")
    $s = StringReplace($s, "−", "-")
    $s = StringReplace($s, "＋", "+")
    $s = StringReplace($s, "（", "(")
    $s = StringReplace($s, "）", ")")
    $s = StringReplace($s, "％", "%")
    $s = StringReplace($s, "０", "0")
    $s = StringReplace($s, "１", "1")
    $s = StringReplace($s, "２", "2")
    $s = StringReplace($s, "３", "3")
    $s = StringReplace($s, "４", "4")
    $s = StringReplace($s, "５", "5")
    $s = StringReplace($s, "６", "6")
    $s = StringReplace($s, "７", "7")
    $s = StringReplace($s, "８", "8")
    $s = StringReplace($s, "９", "9")
    Return $s
EndFunc

; 記號輔助
Func _PCur()
    If $g_iEvalPos > StringLen($g_sEvalSrc) Then Return ""
    Return StringMid($g_sEvalSrc, $g_iEvalPos, 1)
EndFunc

Func _PSkipSpace()
    While $g_iEvalPos <= StringLen($g_sEvalSrc)
        If StringMid($g_sEvalSrc, $g_iEvalPos, 1) <> " " Then ExitLoop
        $g_iEvalPos += 1
    WEnd
EndFunc

Func _PPeek()
    _PSkipSpace()
    Return _PCur()
EndFunc

Func _PErrArr($sMsg)
    $g_bEvalErr = True
    $g_sEvalErrMsg = $sMsg
    Local $a[2] = [0, False]
    Return $a
EndFunc

Func _PArr($v, $bPercent)
    Local $a[2] = [$v, $bPercent]
    Return $a
EndFunc

; 加減層（百分比的相對計算法在此處理）
Func _PExpr()
    Local $aLeft = _PTerm()
    If $g_bEvalErr Then Return $aLeft
    If $aLeft[1] Then
        $aLeft[0] = $aLeft[0] / 100
        $aLeft[1] = False
    EndIf

    Local $c, $aRight, $v
    While True
        $c = _PPeek()
        If $c = "+" Or $c = "-" Then
            $g_iEvalPos += 1
            $aRight = _PTerm()
            If $g_bEvalErr Then Return $aRight
            If $aRight[1] Then
                $v = $aLeft[0] * ($aRight[0] / 100)
            Else
                $v = $aRight[0]
            EndIf
            If $c = "+" Then
                $aLeft[0] = $aLeft[0] + $v
            Else
                $aLeft[0] = $aLeft[0] - $v
            EndIf
        Else
            ExitLoop
        EndIf
    WEnd

    If Abs($aLeft[0]) > 1E15 Then Return _PErrArr(_T(45))
    Return $aLeft
EndFunc

; 乘除層
Func _PTerm()
    Local $aLeft = _PUnary()
    If $g_bEvalErr Then Return $aLeft

    ; 注意：百分比旗標必須保留給加減層做「相對百分比」判斷，
    ; 只有在與 * / 結合時才即時換算成百分比數值。
    Local $c, $aRight
    While True
        $c = _PPeek()
        If $c = "*" Or $c = "/" Then
            If $aLeft[1] Then
                $aLeft[0] = $aLeft[0] / 100
                $aLeft[1] = False
            EndIf
            $g_iEvalPos += 1
            $aRight = _PUnary()
            If $g_bEvalErr Then Return $aRight
            If $aRight[1] Then $aRight[0] = $aRight[0] / 100
            If $c = "*" Then
                $aLeft[0] = $aLeft[0] * $aRight[0]
            Else
                If $aRight[0] = 0 Then Return _PErrArr(_T(47))
                $aLeft[0] = $aLeft[0] / $aRight[0]
            EndIf
        Else
            ExitLoop
        EndIf
    WEnd

    If Abs($aLeft[0]) > 1E15 Then Return _PErrArr(_T(45))
    Return $aLeft
EndFunc

; 一元正負號
Func _PUnary()
    Local $c = _PPeek()
    If $c = "-" Then
        $g_iEvalPos += 1
        Local $a = _PUnary()
        If $g_bEvalErr Then Return $a
        Return _PArr(- $a[0], $a[1])
    EndIf
    If $c = "+" Then
        $g_iEvalPos += 1
        Return _PUnary()
    EndIf
    Return _PPower()
EndFunc

; 次方（右結合）
Func _PPower()
    Local $aBase = _PPostfix()
    If $g_bEvalErr Then Return $aBase
    If _PPeek() = "^" Then
        $g_iEvalPos += 1
        Local $aExp = _PUnary()
        If $g_bEvalErr Then Return $aExp
        Local $vBase = $aBase[0]
        If $aBase[1] Then $vBase = $vBase / 100
        Local $v = $vBase ^ $aExp[0]
        If @error Then Return _PErrArr(_T(48))
        If Abs($v) > 1E15 Then Return _PErrArr(_T(45))
        Return _PArr($v, False)
    EndIf
    Return $aBase
EndFunc

; 後置：階乘、百分比
Func _PPostfix()
    Local $a = _PPrimary()
    If $g_bEvalErr Then Return $a
    Local $c
    While True
        $c = _PPeek()
        If $c = "!" Then
            $g_iEvalPos += 1
            $a[0] = _Factorial($a[0])
            If $g_bEvalErr Then Return _PErrArr($g_sEvalErrMsg)
            $a[1] = False
        ElseIf $c = "%" Then
            $g_iEvalPos += 1
            $a[1] = True
        Else
            ExitLoop
        EndIf
    WEnd
    Return $a
EndFunc

Func _PPrimary()
    Local $c = _PPeek()
    If $c = "" Then Return _PErrArr(_T(49))

    ; 數字（含小數點）
    If StringInStr("0123456789.", $c) > 0 Then
        Local $iStart = $g_iEvalPos
        Local $bDot = False
        While $g_iEvalPos <= StringLen($g_sEvalSrc)
            $c = StringMid($g_sEvalSrc, $g_iEvalPos, 1)
            If StringInStr("0123456789", $c) > 0 Then
                $g_iEvalPos += 1
            ElseIf $c = "." And Not $bDot Then
                $bDot = True
                $g_iEvalPos += 1
            Else
                ExitLoop
            EndIf
        WEnd
        Local $sNum = StringMid($g_sEvalSrc, $iStart, $g_iEvalPos - $iStart)
        If $sNum = "." Then Return _PErrArr(_T(50))
        Return _PArr(Number($sNum), False)
    EndIf

    ; 識別字：函數或常數
    If StringInStr("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ", $c) > 0 Then
        Local $iStart2 = $g_iEvalPos
        While $g_iEvalPos <= StringLen($g_sEvalSrc)
            $c = StringMid($g_sEvalSrc, $g_iEvalPos, 1)
            If StringInStr("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ", $c) > 0 Then
                $g_iEvalPos += 1
            Else
                ExitLoop
            EndIf
        WEnd
        Local $sName = StringLower(StringMid($g_sEvalSrc, $iStart2, $g_iEvalPos - $iStart2))
        Return _PName($sName)
    EndIf

    ; 括號
    If $c = "(" Then
        $g_iEvalPos += 1
        Local $a = _PExpr()
        If $g_bEvalErr Then Return $a
        If _PPeek() <> ")" Then Return _PErrArr(_T(51))
        $g_iEvalPos += 1
        Return $a
    EndIf

    Return _PErrArr(StringFormat(_T(52), $c))
EndFunc

Func _PName($sName)
    If $sName = "pi" Then Return _PArr(3.141592653589793, False)
    If $sName = "e" Then Return _PArr(2.718281828459045, False)

    If _PPeek() <> "(" Then Return _PErrArr(StringFormat(_T(53), $sName))
    $g_iEvalPos += 1

    Local $a1 = _PExpr()
    If $g_bEvalErr Then Return $a1
    If $a1[1] Then
        $a1[0] = $a1[0] / 100
        $a1[1] = False
    EndIf

    Local $a2 = $a1
    If $sName = "pow" Then
        If _PPeek() <> "," Then Return _PErrArr(_T(54))
        $g_iEvalPos += 1
        $a2 = _PExpr()
        If $g_bEvalErr Then Return $a2
        If $a2[1] Then
            $a2[0] = $a2[0] / 100
            $a2[1] = False
        EndIf
    EndIf

    If _PPeek() <> ")" Then Return _PErrArr(_T(51))
    $g_iEvalPos += 1

    Return _PApply($sName, $a1[0], $a2[0])
EndFunc

Func _PApply($sName, $v1, $v2)
    Local $v
    Local $vPi = 3.141592653589793
    Local $vDegToRad = $vPi / 180

    Switch $sName
        Case "sin"
            If $g_bDegrees Then
                $v = Sin($v1 * $vDegToRad)
            Else
                $v = Sin($v1)
            EndIf
        Case "cos"
            If $g_bDegrees Then
                $v = Cos($v1 * $vDegToRad)
            Else
                $v = Cos($v1)
            EndIf
        Case "tan"
            If $g_bDegrees Then
                If Abs(Mod(Abs($v1), 180) - 90) < 1E-9 Then Return _PErrArr(_T(55))
                $v = Tan($v1 * $vDegToRad)
            Else
                $v = Tan($v1)
            EndIf
        Case "asin"
            If $v1 < -1 Or $v1 > 1 Then Return _PErrArr(_T(56))
            If $g_bDegrees Then
                $v = ASin($v1) / $vDegToRad
            Else
                $v = ASin($v1)
            EndIf
        Case "acos"
            If $v1 < -1 Or $v1 > 1 Then Return _PErrArr(_T(57))
            If $g_bDegrees Then
                $v = ACos($v1) / $vDegToRad
            Else
                $v = ACos($v1)
            EndIf
        Case "atan"
            If $g_bDegrees Then
                $v = ATan($v1) / $vDegToRad
            Else
                $v = ATan($v1)
            EndIf
        Case "sqrt"
            If $v1 < 0 Then Return _PErrArr(_T(58))
            $v = Sqrt($v1)
        Case "abs"
            $v = Abs($v1)
        Case "ln"
            If $v1 <= 0 Then Return _PErrArr(_T(59))
            $v = Log($v1)
        Case "log"
            If $v1 <= 0 Then Return _PErrArr(_T(60))
            $v = Log($v1) / Log(10)
        Case "exp"
            $v = Exp($v1)
        Case "fact"
            $v = _Factorial($v1)
            If $g_bEvalErr Then Return _PErrArr($g_sEvalErrMsg)
        Case "pow"
            $v = $v1 ^ $v2
            If @error Then Return _PErrArr(_T(48))
        Case Else
            Return _PErrArr(StringFormat(_T(61), $sName))
    EndSwitch

    If Abs($v) > 1E15 Then Return _PErrArr(_T(45))
    Return _PArr($v, False)
EndFunc

Func _Factorial($v)
    If $v < 0 Or $v <> Int($v) Then
        $g_bEvalErr = True
        $g_sEvalErrMsg = _T(62)
        Return 0
    EndIf
    If $v > 170 Then
        $g_bEvalErr = True
        $g_sEvalErrMsg = _T(63)
        Return 0
    EndIf
    Local $i, $r = 1
    For $i = 2 To Int($v)
        $r = $r * $i
    Next
    Return $r
EndFunc

; ─────────────────────────────────────────────────────────────────────────────
;  六、答題測驗層
; ─────────────────────────────────────────────────────────────────────────────

Func _QuizStart()
    Local $iCount = Int(Number(GUICtrlRead($cboCount)))
    If $iCount <> 5 And $iCount <> 10 And $iCount <> 20 Then $iCount = 10
    If $iCount > $MAX_Q Then $iCount = $MAX_Q

    Local $i, $sShow, $sCalc, $vTruth, $iTry, $bOk
    For $i = 0 To $iCount - 1
        $bOk = False
        For $iTry = 1 To 40
            If _GenQuestion($sShow, $sCalc, $vTruth) Then
                $bOk = True
                ExitLoop
            EndIf
        Next
        If Not $bOk Then
            $sShow = "1 + 1"
            $sCalc = "1 + 1"
            $vTruth = 2
        EndIf
        $aQShow[$i] = $sShow
        $aQCalc[$i] = $sCalc
        $aQTruth[$i] = $vTruth
        $aQUser[$i] = ""
        $aQOk[$i] = False
        $aQAns[$i] = False
    Next

    $g_iQCount = $iCount
    $g_iQIdx = 0
    $g_iQRight = 0
    $g_bQuizOn = True

    GUICtrlSetData($btnQuizStart, _T(8))
    GUICtrlSetData($edtReport, "")
    _SetFeedback("", $COL_MUTED)
    _ShowQuestion()
    _SetStatus(StringFormat(_T(21), $iCount))
EndFunc

; 產生一題：顯示字串、計算字串、正確答案
Func _GenQuestion(ByRef $sShow, ByRef $sCalc, ByRef $vTruth)
    Local $iKind = Random(1, 10, 1)
    Local $a, $b, $c, $q

    If $iKind <= 7 Then
        ; ── 四則運算 ──
        Local $iPattern = Random(1, 4, 1)
        Switch $iPattern
            Case 1
                $a = Random(2, 60, 1)
                $b = Random(2, 60, 1)
                If Random(0, 1, 1) = 0 Then
                    $sCalc = $a & " + " & $b
                    $sShow = $sCalc
                Else
                    $sCalc = $a & " - " & $b
                    $sShow = $sCalc
                EndIf
            Case 2
                ; 整除的除法
                $b = Random(2, 12, 1)
                $q = Random(2, 12, 1)
                $a = $b * $q
                $sCalc = $a & " / " & $b
                $sShow = $a & " ÷ " & $b
            Case 3
                $a = Random(2, 12, 1)
                $b = Random(2, 12, 1)
                $c = Random(2, 40, 1)
                If Random(0, 1, 1) = 0 Then
                    $sCalc = $a & " * " & $b & " - " & $c
                    $sShow = $a & " × " & $b & " − " & $c
                Else
                    $sCalc = $a & " * " & $b & " + " & $c
                    $sShow = $a & " × " & $b & " + " & $c
                EndIf
            Case Else
                ; 括號題
                $a = Random(2, 20, 1)
                $b = Random(2, 20, 1)
                $c = Random(2, 9, 1)
                $sCalc = "(" & $a & " + " & $b & ") * " & $c
                $sShow = "(" & $a & " + " & $b & ") × " & $c
        EndSwitch
    Else
        ; ── 函數題（一律以度數計，題面帶 ° 號避免歧義）──
        Local $iTpl = Random(1, 9, 1)
        Switch $iTpl
            Case 1
                $sCalc = "sin(30)"
                $sShow = "sin(30°)"
            Case 2
                $sCalc = "cos(60)"
                $sShow = "cos(60°)"
            Case 3
                $sCalc = "tan(45)"
                $sShow = "tan(45°)"
            Case 4
                $sCalc = "sin(90)"
                $sShow = "sin(90°)"
            Case 5
                $sCalc = "cos(0)"
                $sShow = "cos(0°)"
            Case 6
                $sCalc = "sqrt(49)"
                $sShow = "√49"
            Case 7
                $sCalc = "log(100)"
                $sShow = "log(100)"
            Case 8
                $sCalc = "fact(5)"
                $sShow = "5!"
            Case Else
                $sCalc = "pow(2, 8)"
                $sShow = "2^8"
        EndSwitch
    EndIf

    ; 以同一套求值引擎算出正確答案，避免題面與答案不同步
    Local $bSaved = $g_bDegrees
    $g_bDegrees = True
    Local $sErr, $v
    Local $bOk = _Calc($sCalc, $sErr, $v)
    $g_bDegrees = $bSaved
    If Not $bOk Then Return False

    $vTruth = $v
    Return True
EndFunc

Func _ShowQuestion()
    If $g_iQIdx >= $g_iQCount Then
        _QuizFinish()
        Return
    EndIf
    GUICtrlSetData($lblQuestion, $aQShow[$g_iQIdx] & "  =  ?")
    GUICtrlSetData($lblProgress, StringFormat(_T(44), $g_iQIdx + 1, $g_iQCount))
    GUICtrlSetData($inpAnswer, "")
    ControlFocus($hGUI, "", $inpAnswer)
EndFunc

Func _QuizSubmit()
    If Not $g_bQuizOn Then
        _SetStatus(_T(22))
        Return
    EndIf

    Local $sAns = StringStripWS(GUICtrlRead($inpAnswer), 3)
    If $sAns = "" Then
        _SetStatus(_T(23))
        Return
    EndIf

    Local $sErr, $v, $bOk = False
    If _Calc($sAns, $sErr, $v) Then
        If Abs($v - $aQTruth[$g_iQIdx]) <= 1E-6 * _MaxNum(1, Abs($aQTruth[$g_iQIdx])) Then $bOk = True
    EndIf

    $aQUser[$g_iQIdx] = $sAns
    $aQOk[$g_iQIdx] = $bOk
    $aQAns[$g_iQIdx] = True

    If $bOk Then
        $g_iQRight += 1
        _SetFeedback(_T(24), $COL_OK)
        _SetStatus(StringFormat(_T(26), $g_iQIdx + 1))
    Else
        _SetFeedback(_T(25) & _FmtNum($aQTruth[$g_iQIdx]), $COL_ERR)
        _SetStatus(StringFormat(_T(27), $g_iQIdx + 1))
    EndIf

    $g_iQIdx += 1
    _ShowQuestion()
EndFunc

Func _QuizFinish()
    $g_bQuizOn = False
    Local $iTotal = $g_iQCount
    Local $iRight = $g_iQRight
    Local $iWrong = $iTotal - $iRight
    Local $iScore = Int(Round(($iRight / $iTotal) * 100))
    Local $sGrade
    If $iScore >= 90 Then
        $sGrade = _T(40)
    ElseIf $iScore >= 75 Then
        $sGrade = _T(41)
    ElseIf $iScore >= 60 Then
        $sGrade = _T(42)
    Else
        $sGrade = _T(43)
    EndIf

    Local $s = _T(31) & @CRLF
    $s &= "----------------------------------------------------------" & @CRLF
    $s &= StringFormat(_T(32), $iTotal, $iRight, $iWrong) & @CRLF
    $s &= StringFormat(_T(33), Int(Round(($iRight / $iTotal) * 100)), $iScore, $sGrade) & @CRLF
    $s &= @CRLF & _T(34) & @CRLF

    Local $i, $sMark, $sUser
    For $i = 0 To $iTotal - 1
        If Not $aQAns[$i] Then
            $sUser = _T(35)
            $sMark = _T(36)
        ElseIf $aQOk[$i] Then
            $sUser = $aQUser[$i]
            $sMark = _T(37)
        Else
            $sUser = $aQUser[$i]
            $sMark = _T(38) & _FmtNum($aQTruth[$i])
        EndIf
        $s &= StringFormat("%2d. ", $i + 1) & $aQShow[$i] & "　" & _T(39) & $sUser & "　" & $sMark & @CRLF
    Next

    GUICtrlSetData($edtReport, $s)
    GUICtrlSetData($lblQuestion, _T(28))
    GUICtrlSetData($lblProgress, StringFormat(_T(29), $iRight, $iTotal))
    GUICtrlSetData($btnQuizStart, _T(8))
    _SetStatus(StringFormat(_T(30), $iScore, $sGrade))
EndFunc

Func _MaxNum($a, $b)
    If $a > $b Then Return $a
    Return $b
EndFunc

; ─────────────────────────────────────────────────────────────────────────────
;  七、鍵盤輸入
; ─────────────────────────────────────────────────────────────────────────────

Func _PollKeys()
    Local $aFg = DllCall("user32.dll", "hwnd", "GetForegroundWindow")
    If @error Then Return
    If Number($aFg[0]) <> Number($hGUI) Then
        Local $k
        For $k = 0 To UBound($aKeyDown) - 1
            $aKeyDown[$k] = False
        Next
        Return
    EndIf

    Local $i, $bNow, $sTok
    For $i = 0 To UBound($aKeyMap) - 1
        $bNow = _IsPressed($aKeyMap[$i][0])
        If $bNow And Not $aKeyDown[$i] Then
            $sTok = $aKeyMap[$i][1]
            _HandleKey($sTok)
        EndIf
        $aKeyDown[$i] = $bNow
    Next
EndFunc

Func _HandleKey($sTok)
    If $sTok = "CLR" Then
        If $g_iPage = 0 Then _HandleToken("C")
        Return
    EndIf

    If $g_iPage = 0 Then
        If $sTok = "=" Then
            _DoEquals()
            Return
        EndIf
        If $sTok = "BS" Then
            _HandleToken("⌫")
            Return
        EndIf
        _HandleToken($sTok)
        Return
    EndIf

    ; 答題頁只攔 Enter，其餘輸入交給輸入框處理
    If $sTok = "=" Then
        _QuizSubmit()
    EndIf
EndFunc

; ─────────────────────────────────────────────────────────────────────────────
;  八、共用小工具
; ─────────────────────────────────────────────────────────────────────────────

; 把鍵盤焦點交還主視窗，避免按鈕保有焦點時 Enter 又被觸發一次
Func _FocusWindow()
    DllCall("user32.dll", "hwnd", "SetFocus", "hwnd", $hGUI)
EndFunc

; RGB → BGR（GUICtrlSetColor、GUISetBkColor 使用）
Func _BGR($iRGB)
    Local $iR = BitAND($iRGB, 0xFF)
    Local $iG = BitAND(BitShift($iRGB, 8), 0xFF)
    Local $iB = BitAND(BitShift($iRGB, 16), 0xFF)
    Return BitOR(BitShift($iB, -16), BitShift($iG, -8), $iR)
EndFunc

; 數值顯示：整數原樣，小數最多 10 位並去除尾零
Func _FmtNum($v)
    If $v = 0 Then Return "0"
    Local $s = StringFormat("%.10f", $v)
    If StringInStr($s, ".") > 0 Then
        While StringRight($s, 1) = "0"
            $s = StringLeft($s, StringLen($s) - 1)
        WEnd
        If StringRight($s, 1) = "." Then $s = StringLeft($s, StringLen($s) - 1)
    EndIf
    If $s = "-0" Then $s = "0"
    If $s = "" Then $s = "0"
    Return $s
EndFunc

; ─────────────────────────────────────────────────────────────────────────────
;  九、語言層（繁體中文 / English）
;
;  介面文字集中在下面的字串表，索引 0–64。
;  語言切換牌在標題列右側，點擊由 _HitHeaderTab 依 X 座標判定（回傳 2）。
;  選擇寫入同目錄 語言設定.ini，下次啟動沿用。
; ─────────────────────────────────────────────────────────────────────────────

Func _InitLangTable()
    Local $aZh[65] = [ _
        "CalcQuiz 1.1.0 ─ 計算機與答題測驗", _
        "CalcQuiz　計算機與答題測驗", _
        "計算機", _
        "答題測驗", _
        "度數", _
        "弧度", _
        "題數", _
        "開始測驗", _
        "重新出題", _
        "尚未開始", _
        "按「開始測驗」產生題目", _
        "送出", _
        "就緒　按鍵或鍵盤皆可輸入，按 Enter 或 ＝ 求值。", _
        "計算機　按鍵或鍵盤皆可輸入，按 Enter 或 ＝ 求值。", _
        "答題中　輸入答案後按 Enter 或「送出」。", _
        "答題測驗　選好題數後按「開始測驗」。", _
        "已清除", _
        "算式已達長度上限，請先清除或求值。", _
        "請先輸入算式", _
        "計算完成：", _
        "計算失敗：", _
        "測驗開始，共 %d 題。輸入答案後按 Enter 或「送出」。", _
        "尚未開始測驗，請先按「開始測驗」。", _
        "請先輸入答案", _
        "正確！", _
        "答錯了，正確答案是 ", _
        "第 %d 題答對。", _
        "第 %d 題答錯。", _
        "測驗結束", _
        "答對 %d / %d", _
        "測驗結束：得分 %d（%s），可再按「重新出題」。", _
        "測驗結果", _
        "題數：%d　答對：%d　答錯：%d", _
        "正確率：%d%%　得分：%d　等級：%s", _
        "逐題對照：", _
        "（未作答）", _
        "錯誤", _
        "正確", _
        "錯誤　正確答案：", _
        "你的答案：", _
        "優", _
        "良", _
        "及格", _
        "待加強", _
        "第 %d / %d 題", _
        "數值超出可顯示範圍", _
        "算式含無法辨識的字元或多餘的字元", _
        "不能除以零", _
        "次方運算超出範圍", _
        "算式不完整，結尾缺少數字", _
        "小數點格式錯誤", _
        "括號不配對，缺少右括號", _
        "算式含無法辨識的字元「%s」", _
        "函數「%s」後面缺少左括號", _
        "pow 需要兩個參數，以逗號分隔", _
        "tan 在 90 度（含 90＋180n）無定義", _
        "asin 的參數必須在 -1 到 1 之間", _
        "acos 的參數必須在 -1 到 1 之間", _
        "sqrt 的參數不能是負數", _
        "ln 的參數必須大於 0", _
        "log 的參數必須大於 0", _
        "不支援的函數「%s」", _
        "階乘只能用在非負整數", _
        "階乘數值過大，最多支援 170!", _
        "繁體中文" _
    ]

    Local $aEn[65] = [ _
        "CalcQuiz 1.1.0 ─ Calculator & Quiz", _
        "CalcQuiz　Calculator && Quiz", _
        "Calculator", _
        "Quiz", _
        "DEG", _
        "RAD", _
        "Questions", _
        "Start Quiz", _
        "Restart", _
        "Not started", _
        "Press Start Quiz to generate questions", _
        "Submit", _
        "Ready. Use the keypad or the keyboard, then press Enter or = to evaluate.", _
        "Calculator: use the keypad or the keyboard, then press Enter or = to evaluate.", _
        "Quiz in progress: type your answer, then press Enter or Submit.", _
        "Quiz: choose the number of questions, then press Start Quiz.", _
        "Cleared", _
        "Expression limit reached. Clear it or evaluate first.", _
        "Please enter an expression first", _
        "Result: ", _
        "Error: ", _
        "Quiz started: %d questions. Type your answer, then press Enter or Submit.", _
        "No quiz in progress. Press Start Quiz first.", _
        "Please enter an answer first", _
        "Correct!", _
        "Wrong. The correct answer is ", _
        "Question %d correct.", _
        "Question %d wrong.", _
        "Quiz finished", _
        "Correct %d / %d", _
        "Quiz finished: score %d (%s). Press Restart for a new set.", _
        "QUIZ RESULT", _
        "Questions: %d   Correct: %d   Wrong: %d", _
        "Accuracy: %d%%   Score: %d   Grade: %s", _
        "Question by question:", _
        "(not answered)", _
        "WRONG", _
        "CORRECT", _
        "WRONG, correct answer: ", _
        "your answer: ", _
        "Excellent", _
        "Good", _
        "Pass", _
        "Needs work", _
        "Question %d / %d", _
        "Value out of the displayable range", _
        "The expression contains unrecognised or extra characters", _
        "Cannot divide by zero", _
        "Power operation out of range", _
        "Incomplete expression: a number is missing at the end", _
        "Malformed decimal point", _
        "Unbalanced brackets: missing a closing bracket", _
        "Unrecognised character in the expression: %s", _
        "Function %s is missing an opening bracket", _
        "pow needs two arguments separated by a comma", _
        "tan is undefined at 90 degrees (and 90 + 180n)", _
        "asin expects an argument between -1 and 1", _
        "acos expects an argument between -1 and 1", _
        "sqrt does not accept a negative argument", _
        "ln expects an argument greater than 0", _
        "log expects an argument greater than 0", _
        "Unsupported function: %s", _
        "Factorial only applies to non-negative integers", _
        "Factorial too large: up to 170! is supported", _
        "English" _
    ]

    $g_aLZh = $aZh
    $g_aLEn = $aEn
EndFunc

; 取字串：索引超出範圍回傳空字串
Func _T($iIdx)
    If $g_iLang = $LANG_EN Then
        If $iIdx >= 0 And $iIdx < UBound($g_aLEn) Then Return $g_aLEn[$iIdx]
    Else
        If $iIdx >= 0 And $iIdx < UBound($g_aLZh) Then Return $g_aLZh[$iIdx]
    EndIf
    Return ""
EndFunc

; 啟動時讀取語言設定；檔案不存在或內容無效一律回繁體中文
Func _LoadLang()
    _InitLangTable()
    Local $sLang = IniRead($g_sIniPath, "Language", "Language", "zh")
    If StringLower(StringStripWS($sLang, 3)) = "en" Then
        $g_iLang = $LANG_EN
    Else
        $g_iLang = $LANG_ZH
    EndIf
EndFunc

Func _SaveLang()
    Local $sVal = "zh"
    If $g_iLang = $LANG_EN Then $sVal = "en"
    IniWrite($g_sIniPath, "Language", "Language", $sVal)
EndFunc

Func _ToggleLang()
    If $g_iLang = $LANG_EN Then
        $g_iLang = $LANG_ZH
    Else
        $g_iLang = $LANG_EN
    EndIf
    _SaveLang()
    _ApplyLang()
    _FocusWindow()
EndFunc

; 切換語言後整份介面重刷：靜態標籤直接換字，動態文字依目前狀態重算
Func _ApplyLang()
    WinSetTitle($hGUI, "", _T(0))
    GUICtrlSetData($lblTitle, _T(1))
    GUICtrlSetData($btnPageCalc, _T(2))
    GUICtrlSetData($btnPageQuiz, _T(3))
    GUICtrlSetData($lblLang, _T(64))
    GUICtrlSetData($lblCount, _T(6))
    GUICtrlSetData($btnSubmit, _T(11))

    If $g_bDegrees Then
        GUICtrlSetData($aFnBtn[6], _T(4))
    Else
        GUICtrlSetData($aFnBtn[6], _T(5))
    EndIf

    If $g_bQuizOn Then
        GUICtrlSetData($btnQuizStart, _T(8))
        GUICtrlSetData($lblProgress, StringFormat(_T(44), $g_iQIdx + 1, $g_iQCount))
        If $g_iQIdx < $g_iQCount Then GUICtrlSetData($lblQuestion, $aQShow[$g_iQIdx] & "  =  ?")
    ElseIf GUICtrlRead($edtReport) = "" Or $g_iQCount <= 0 Then
        GUICtrlSetData($btnQuizStart, _T(7))
        GUICtrlSetData($lblProgress, _T(9))
        GUICtrlSetData($lblQuestion, _T(10))
    EndIf

    GUICtrlSetData($lblFeedback, "")
    _Layout()
    _ShowPage($g_iPage)
    ; 已結束的測驗：重畫報告與狀態列，避免語言切換後狀態列回到「請先開始」
    If Not $g_bQuizOn And $g_iQCount > 0 And GUICtrlRead($edtReport) <> "" Then _QuizFinish()
EndFunc
