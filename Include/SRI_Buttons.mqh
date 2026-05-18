//+------------------------------------------------------------------+
//|                          SRI_Buttons.mqh                         |
//|       차트 좌하단 컨트롤 버튼                                      |
//+------------------------------------------------------------------+
#ifndef SRI_BUTTONS_MQH
#define SRI_BUTTONS_MQH

#include "SRI_Defines.mqh"
#include "SRI_Inputs.mqh"

#define SRI_BTN_REFRESH     SRI_PREFIX "btn_refresh"
#define SRI_BTN_CLEAR       SRI_PREFIX "btn_clear"
#define SRI_BTN_FVG         SRI_PREFIX "btn_fvg"
#define SRI_BTN_IFVG        SRI_PREFIX "btn_ifvg"
#define SRI_BTN_CISD        SRI_PREFIX "btn_cisd"
#define SRI_BTN_SETRANGE    SRI_PREFIX "btn_setrange"
#define SRI_BTN_AUTOEXTEND  SRI_PREFIX "btn_autoextend"

bool g_showFVG     = true;
bool g_showIFVG    = true;
bool g_showCISD    = true;
bool g_autoExtend  = false;
bool g_forceRescan = false;

//+------------------------------------------------------------------+
void _MakeButton(const string nm,
                 const int x, const int y,
                 const int w, const int h,
                 const string txt,
                 const color bg, const color fg,
                 const bool pressed = false)
{
   if(ObjectFind(0, nm) < 0)
      ObjectCreate(0, nm, OBJ_BUTTON, 0, 0, 0);

   ObjectSetInteger(0, nm, OBJPROP_CORNER,    CORNER_LEFT_LOWER);  // ★ 좌하단
   ObjectSetInteger(0, nm, OBJPROP_ANCHOR,    ANCHOR_LEFT_LOWER);  // ★ 좌하단
   ObjectSetInteger(0, nm, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, nm, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, nm, OBJPROP_XSIZE,     w);
   ObjectSetInteger(0, nm, OBJPROP_YSIZE,     h);
   ObjectSetString (0, nm, OBJPROP_TEXT,      txt);
   ObjectSetInteger(0, nm, OBJPROP_BGCOLOR,   bg);
   ObjectSetInteger(0, nm, OBJPROP_COLOR,     fg);
   ObjectSetInteger(0, nm, OBJPROP_BORDER_COLOR, clrDimGray);
   ObjectSetString (0, nm, OBJPROP_FONT,      "Trebuchet MS");
   ObjectSetInteger(0, nm, OBJPROP_FONTSIZE,  7);
   ObjectSetInteger(0, nm, OBJPROP_STATE,     pressed);
   ObjectSetInteger(0, nm, OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0, nm, OBJPROP_HIDDEN,    true);
   ObjectSetInteger(0, nm, OBJPROP_BACK,      false);
}

//+------------------------------------------------------------------+
void SRI_CreateButtons()
{
   g_showFVG    = InpFVGOn;
   g_showIFVG   = InpIFVGOn;
   g_showCISD   = InpCISDOn;
   g_autoExtend = InpAutoExtendEnd;

   // ★★★★★ 조절할 값 ★★★★★
   int w   = 65;           // 버튼 너비
   int h   = 20;           // 버튼 높이
   int gap = 3;            // 버튼 간격
   int y   = 70;           // 아래에서부터의 거리 (클수록 위, 작을수록 아래)
   int xLeft = 12;         // 왼쪽에서부터의 거리 (클수록 오른쪽, 작을수록 왼쪽)

   // 좌 → 우 순서: [Clear] [SetRange] [AUTO] [Refresh] [FVG] [IFVG] [CISD]
   int xClear    = xLeft;
   int xSetRange = xClear + (w + gap);
   int xAuto     = xSetRange + (w + gap);
   int xRefresh  = xAuto + (w + gap);
   int xFVG      = xRefresh + (w + gap);
   int xIFVG     = xFVG + (w + gap);
   int xCISD     = xIFVG + (w + gap);

   // SetRange 버튼
   _MakeButton(SRI_BTN_SETRANGE, xSetRange, y, w, h,
               "SetRange", clrDodgerBlue, clrWhite);

   // AutoExtend 버튼
   _MakeButton(SRI_BTN_AUTOEXTEND, xAuto, y, w, h,
               g_autoExtend ? "AUTO ON" : "AUTO OFF",
               g_autoExtend ? clrSeaGreen : clrDarkSlateGray, clrWhite);

   _MakeButton(SRI_BTN_CISD,    xCISD,    y, w, h,
               "CISD",      clrDarkSlateGray, clrWhite, !g_showCISD);
   _MakeButton(SRI_BTN_IFVG,    xIFVG,    y, w, h,
               "IFVG",      clrDarkSlateGray, clrWhite, !g_showIFVG);
   _MakeButton(SRI_BTN_FVG,     xFVG,     y, w, h,
               "FVG",       clrDarkSlateGray, clrWhite, !g_showFVG);
   _MakeButton(SRI_BTN_REFRESH, xRefresh, y, w, h,
               "Refresh", clrSteelBlue,     clrWhite);
   _MakeButton(SRI_BTN_CLEAR,   xClear,   y, w, h,
               "Clear",   clrFireBrick,     clrWhite);

   _UpdateToggleVisual(SRI_BTN_FVG,  g_showFVG);
   _UpdateToggleVisual(SRI_BTN_IFVG, g_showIFVG);
   _UpdateToggleVisual(SRI_BTN_CISD, g_showCISD);
}

//+------------------------------------------------------------------+
void _UpdateToggleVisual(const string nm, const bool on)
{
   ObjectSetInteger(0, nm, OBJPROP_BGCOLOR,
                    on ? clrSeaGreen : clrDarkSlateGray);
   ObjectSetInteger(0, nm, OBJPROP_STATE, false);
}

//+------------------------------------------------------------------+
bool SRI_HandleButtonClick(const string sparam)
{
   if(sparam == SRI_BTN_SETRANGE)
   {
      datetime tStart = iTime(_Symbol, PERIOD_CURRENT, InpStartBarsAgo);
      datetime tEnd;

      if(g_autoExtend)
      {
         datetime curBar = iTime(_Symbol, PERIOD_CURRENT, 0);
         int sec = PeriodSeconds(PERIOD_CURRENT);
         tEnd = curBar + 2 * sec;
      }
      else
      {
         tEnd = iTime(_Symbol, PERIOD_CURRENT, InpEndBarsAgo);
      }

      if(tEnd == 0) tEnd = TimeCurrent();
      SRI_CreateRangeVLines(tStart, tEnd);
      g_forceRescan = true;
      ObjectSetInteger(0, SRI_BTN_SETRANGE, OBJPROP_STATE, false);
      return true;
   }

   if(sparam == SRI_BTN_AUTOEXTEND)
   {
      g_autoExtend = !g_autoExtend;
      ObjectSetString (0, SRI_BTN_AUTOEXTEND, OBJPROP_TEXT,
                       g_autoExtend ? "AUTO ON" : "AUTO OFF");
      ObjectSetInteger(0, SRI_BTN_AUTOEXTEND, OBJPROP_BGCOLOR,
                       g_autoExtend ? clrSeaGreen : clrDarkSlateGray);
      ObjectSetInteger(0, SRI_BTN_AUTOEXTEND, OBJPROP_STATE, false);

      if(g_autoExtend && SRI_HasRangeVLines())
      {
         datetime curBar = iTime(_Symbol, PERIOD_CURRENT, 0);
         int sec = PeriodSeconds(PERIOD_CURRENT);
         SRI_UpdateRangeEnd(curBar + 2 * sec);
         PrintFormat("[SRI] 자동 확장 ON: 종료선 → %s (2봉 뒤)",
                     TimeToString(curBar + 2 * sec, TIME_MINUTES));
      }
      else
      {
         PrintFormat("[SRI] 자동 확장 OFF");
      }

      g_forceRescan = true;
      return true;
   }

   if(sparam == SRI_BTN_REFRESH)
   {
      g_forceRescan = true;
      ObjectSetInteger(0, SRI_BTN_REFRESH, OBJPROP_STATE, false);
      return true;
   }

   if(sparam == SRI_BTN_CLEAR)
   {
      ObjectSetInteger(0, SRI_BTN_CLEAR, OBJPROP_STATE, false);
      return false;
   }

   if(sparam == SRI_BTN_FVG)
   {
      g_showFVG = !g_showFVG;
      _UpdateToggleVisual(SRI_BTN_FVG, g_showFVG);
      return true;
   }

   if(sparam == SRI_BTN_IFVG)
   {
      g_showIFVG = !g_showIFVG;
      _UpdateToggleVisual(SRI_BTN_IFVG, g_showIFVG);
      return true;
   }

   if(sparam == SRI_BTN_CISD)
   {
      g_showCISD = !g_showCISD;
      _UpdateToggleVisual(SRI_BTN_CISD, g_showCISD);
      return true;
   }

   return false;
}

//+------------------------------------------------------------------+
bool SRI_IsClearClick(const string sparam)
{
   return (sparam == SRI_BTN_CLEAR);
}

#endif // SRI_BUTTONS_MQH
