//+------------------------------------------------------------------+
//|                          SRI_Buttons.mqh                         |
//|       차트 우상단 컨트롤 버튼 (Refresh / Clear / Toggle)          |
//+------------------------------------------------------------------+
#ifndef SRI_BUTTONS_MQH
#define SRI_BUTTONS_MQH

#include "SRI_Defines.mqh"
#include "SRI_Inputs.mqh"

//--- 버튼 이름 (외부에서 클릭 이벤트 매칭용)
#define SRI_BTN_REFRESH   SRI_PREFIX "btn_refresh"
#define SRI_BTN_CLEAR     SRI_PREFIX "btn_clear"
#define SRI_BTN_FVG       SRI_PREFIX "btn_fvg"
#define SRI_BTN_IFVG      SRI_PREFIX "btn_ifvg"
#define SRI_BTN_CISD      SRI_PREFIX "btn_cisd"

//--- 런타임 토글 상태 (input 값을 복사해서 쓰면서 사용자가 끄고켤 수 있게)
bool g_showFVG  = true;
bool g_showIFVG = true;
bool g_showCISD = true;

//--- 외부에서 강제 재스캔 요청 플래그
bool g_forceRescan = false;

//+------------------------------------------------------------------+
//| 버튼 한 개 생성/업데이트                                          |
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

   ObjectSetInteger(0, nm, OBJPROP_CORNER,    CORNER_RIGHT_UPPER);
   ObjectSetInteger(0, nm, OBJPROP_ANCHOR,    ANCHOR_RIGHT_UPPER);
   ObjectSetInteger(0, nm, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, nm, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, nm, OBJPROP_XSIZE,     w);
   ObjectSetInteger(0, nm, OBJPROP_YSIZE,     h);
   ObjectSetString (0, nm, OBJPROP_TEXT,      txt);
   ObjectSetInteger(0, nm, OBJPROP_BGCOLOR,   bg);
   ObjectSetInteger(0, nm, OBJPROP_COLOR,     fg);
   ObjectSetInteger(0, nm, OBJPROP_BORDER_COLOR, clrDimGray);
   ObjectSetString (0, nm, OBJPROP_FONT,      "Trebuchet MS");
   ObjectSetInteger(0, nm, OBJPROP_FONTSIZE,  9);
   ObjectSetInteger(0, nm, OBJPROP_STATE,     pressed);
   ObjectSetInteger(0, nm, OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0, nm, OBJPROP_HIDDEN,    true);
   ObjectSetInteger(0, nm, OBJPROP_BACK,      false);
}

//+------------------------------------------------------------------+
//| 모든 버튼 생성 (OnInit에서 호출)                                  |
//+------------------------------------------------------------------+
void SRI_CreateButtons()
{
   // 초기 상태: input 값 그대로
   g_showFVG  = InpFVGOn;
   g_showIFVG = InpIFVGOn;
   g_showCISD = InpCISDOn;

   int w   = 70;
   int h   = 22;
   int gap = 4;
   int y   = 28;

   // 우상단 기준: ANCHOR_RIGHT_UPPER + CORNER_RIGHT_UPPER 이므로
   // X가 클수록 왼쪽으로 감. 가격축 폭(약 60px) 고려해서 여유있게.
   int xRightMargin = 70;        // 가격축 영역 회피
   int totalW       = (w + gap) * 5 - gap;  // 5개 버튼 총 폭

   // 화면 좌→우 순서: [Clear] [Refresh] [FVG] [IFVG] [CISD]
   //   → 우상단 좌표계에서는 CISD가 가장 오른쪽(x 작음), Clear가 가장 왼쪽(x 큼)
   int xCISD    = xRightMargin;
   int xIFVG    = xCISD + (w + gap);
   int xFVG     = xIFVG + (w + gap);
   int xRefresh = xFVG  + (w + gap);
   int xClear   = xRefresh + (w + gap);

   _MakeButton(SRI_BTN_CISD,    xCISD,    y, w, h,
               "CISD",      clrDarkSlateGray, clrWhite, !g_showCISD);
   _MakeButton(SRI_BTN_IFVG,    xIFVG,    y, w, h,
               "IFVG",      clrDarkSlateGray, clrWhite, !g_showIFVG);
   _MakeButton(SRI_BTN_FVG,     xFVG,     y, w, h,
               "FVG",       clrDarkSlateGray, clrWhite, !g_showFVG);
   _MakeButton(SRI_BTN_REFRESH, xRefresh, y, w, h,
               "↻ Refresh", clrSteelBlue,     clrWhite);
   _MakeButton(SRI_BTN_CLEAR,   xClear,   y, w, h,
               "✕ Clear",   clrFireBrick,     clrWhite);

   // 토글 버튼 초기 색상 (켜진 상태면 초록)
   _UpdateToggleVisual(SRI_BTN_FVG,  g_showFVG);
   _UpdateToggleVisual(SRI_BTN_IFVG, g_showIFVG);
   _UpdateToggleVisual(SRI_BTN_CISD, g_showCISD);
}


//+------------------------------------------------------------------+
//| 토글 버튼 시각 상태 갱신                                          |
//+------------------------------------------------------------------+
void _UpdateToggleVisual(const string nm, const bool on)
{
   ObjectSetInteger(0, nm, OBJPROP_BGCOLOR,
                    on ? clrSeaGreen : clrDarkSlateGray);
   ObjectSetInteger(0, nm, OBJPROP_STATE, false);  // 클릭 후 눌림 해제
}

//+------------------------------------------------------------------+
//| 클릭 이벤트 처리                                                   |
//| 반환 true = 재스캔 필요                                           |
//+------------------------------------------------------------------+
bool SRI_HandleButtonClick(const string sparam)
{
   if(sparam == SRI_BTN_REFRESH)
   {
      g_forceRescan = true;
      ObjectSetInteger(0, SRI_BTN_REFRESH, OBJPROP_STATE, false);
      return true;
   }
   if(sparam == SRI_BTN_CLEAR)
   {
      ObjectSetInteger(0, SRI_BTN_CLEAR, OBJPROP_STATE, false);
      // 객체만 지우고 재스캔은 안 함 → 빈 차트 유지
      return false;   // 실제 Clear 동작은 호출부에서 처리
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
//| Clear 버튼이 눌렸는지 확인                                        |
//+------------------------------------------------------------------+
bool SRI_IsClearClick(const string sparam)
{
   return (sparam == SRI_BTN_CLEAR);
}

#endif // SRI_BUTTONS_MQH
