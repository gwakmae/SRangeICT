//+------------------------------------------------------------------+
//|                         SRI_Inputs.mqh                           |
//+------------------------------------------------------------------+
#ifndef SRI_INPUTS_MQH
#define SRI_INPUTS_MQH

// ★========== Set Range 설정 ==========★
input group "───────── Set Range ─────────"
input int    InpStartBarsAgo   = 10;
input int    InpEndBarsAgo     = 0;
input bool   InpAutoExtendEnd  = true;
input color  InpStartColor     = clrDodgerBlue;
input color  InpEndColor       = clrMagenta;
input ENUM_LINE_STYLE InpRangeStyle = STYLE_DASH;
input int    InpRangeLineWidth = 3;
input bool   InpRangeShowLabel = true;
input int    InpRangeLabelSize = 9;

// ★========== 스캔 설정 ==========★
input group "───────── 스캔 설정 ─────────"
input ENUM_TIMEFRAMES InpScanTF        = PERIOD_M5;
input int             InpLookback      = 200;
input int             InpLabelOffset   = 6;

// ★========== 표시 정책 ==========★
input group "───────── 표시 정책 ─────────"
input int             InpBoxRightBars  = 10;
input int             InpMaxFVG        = 5;
input int             InpMaxIFVG       = 5;
input int             InpMaxCISD       = 3;
input bool            InpTagLatestOnly = true;

// ★========== 툴팁 설정 ==========★
input group "───────── 툴팁 설정 ─────────"
input int             InpTipPadTop     = 3;
input bool            InpTipShowFooter = true;

// ★========== FVG 설정 ==========★
input group "───────── FVG 설정 ─────────"
input bool            InpFVGOn        = true;
input int             InpFVGMinPts    = 0;
input color           InpFVGBullClr   = C'41,98,255';
input color           InpFVGBearClr   = C'255,82,82';
input ENUM_LINE_STYLE InpFVGStyle     = STYLE_SOLID;
input int             InpFVGWidth     = 1;

// ★========== IFVG 설정 ==========★
input group "───────── IFVG 설정 ─────────"
input bool            InpIFVGOn       = true;
input color           InpIFVGBullClr  = C'0,188,212';
input color           InpIFVGBearClr  = C'255,152,0';
input ENUM_LINE_STYLE InpIFVGStyle    = STYLE_SOLID;
input int             InpIFVGWidth    = 1;
input int             InpIFVGMinBars  = 3;

// ★========== CISD 설정 ==========★
input group "───────── CISD 설정 ─────────"
input bool            InpCISDOn       = true;
input int             InpCISDLeft     = 5;
input int             InpCISDRight    = 2;
input color           InpCISDBullClr  = clrLimeGreen;
input color           InpCISDBearClr  = clrOrangeRed;

// ★========== 무효화 설정 ==========★
input group "───────── 무효화 설정 ─────────"
input int             InpInvalidCount = 2;

// ★========== 라인 / 라벨 ==========★
input group "───────── 라인 / 라벨 ─────────"
input bool            InpRayRight     = false;
input bool            InpShowLblR     = true;
input bool            InpShowLblL     = false;
input int             InpLblFontSize  = 8;
input color           InpLblTopClr    = clrDarkOrange;
input color           InpLblBotClr    = clrMediumPurple;

// ★========== 만료 시각화 ==========★
input group "───────── 만료 시각화 ─────────"
input color           InpExpEndClr    = clrRed;
input int             InpExpEndWidth  = 1;
input ENUM_LINE_STYLE InpExpEndStyle  = STYLE_DOT;
input bool            InpExpShowLabel = true;

// ★========== 알람 설정 ==========★
input group "───────── 알람 설정 ─────────"
input bool            InpAltFVG          = true;
input bool            InpAltIFVG         = true;
input bool            InpAltCISD         = true;
input bool            InpAltPopup        = true;
input bool            InpAltMobile       = false;
input bool            InpAltRangeOnly    = true;
input bool            InpAltRangeExpired = false;

// ★========== 범례 ==========★
input group "───────── 범례 ─────────"
input bool            InpLegendOn     = true;
input int             InpLegendX      = 12;
input int             InpLegendY      = 80;
input int             InpLegendFS     = 8;

#endif // SRI_INPUTS_MQH
