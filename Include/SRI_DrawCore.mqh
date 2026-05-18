//+------------------------------------------------------------------+
//|                         SRI_DrawCore.mqh                         |
//|   차트 객체 그리기 공통 헬퍼 (Rect / Line / Text / Marker 등)    |
//+------------------------------------------------------------------+
#ifndef SRI_DRAWCORE_MQH
#define SRI_DRAWCORE_MQH

#include "SRI_Defines.mqh"
#include "SRI_Inputs.mqh"

//+------------------------------------------------------------------+
//| 객체 존재 보장 + 공통 속성 세팅                                   |
//+------------------------------------------------------------------+
void _EnsureObj(const string nm, const ENUM_OBJECT type,
                const datetime t, const double p)
{
   if(ObjectFind(0, nm) < 0)
      ObjectCreate(0, nm, type, 0, t, p);
   ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, nm, OBJPROP_HIDDEN,     true);
   ObjectSetInteger(0, nm, OBJPROP_BACK,       false);
}

//+------------------------------------------------------------------+
//| 외곽선 사각형 (fill 없음) — FVG/IFVG 영역 표시용                  |
//+------------------------------------------------------------------+
void _DrawRect(const string nm,
               const datetime t1, const double p1,
               const datetime t2, const double p2,
               const color clr, const int w,
               const ENUM_LINE_STYLE sty)
{
   if(ObjectFind(0, nm) < 0)
      ObjectCreate(0, nm, OBJ_RECTANGLE, 0, t1, p1, t2, p2);
   ObjectSetInteger(0, nm, OBJPROP_TIME,  0, t1);
   ObjectSetDouble (0, nm, OBJPROP_PRICE, 0, p1);
   ObjectSetInteger(0, nm, OBJPROP_TIME,  1, t2);
   ObjectSetDouble (0, nm, OBJPROP_PRICE, 1, p2);
   ObjectSetInteger(0, nm, OBJPROP_COLOR,      clr);
   ObjectSetInteger(0, nm, OBJPROP_STYLE,      sty);
   ObjectSetInteger(0, nm, OBJPROP_WIDTH,      w);
   ObjectSetInteger(0, nm, OBJPROP_FILL,       (long)false);  // 채움 OFF
   ObjectSetInteger(0, nm, OBJPROP_BACK,       false);        // 봉 위에
   ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, nm, OBJPROP_HIDDEN,     true);
}

//+------------------------------------------------------------------+
//| 채워진 사각형 (배경 음영용) — 봉 뒤에 깔림                         |
//|  만료 영역(rEnd 오른쪽) 표시 등에 사용                            |
//+------------------------------------------------------------------+
void _DrawFillRect(const string nm,
                   const datetime t1, const double p1,
                   const datetime t2, const double p2,
                   const color clr)
{
   if(ObjectFind(0, nm) < 0)
      ObjectCreate(0, nm, OBJ_RECTANGLE, 0, t1, p1, t2, p2);
   ObjectSetInteger(0, nm, OBJPROP_TIME,  0, t1);
   ObjectSetDouble (0, nm, OBJPROP_PRICE, 0, p1);
   ObjectSetInteger(0, nm, OBJPROP_TIME,  1, t2);
   ObjectSetDouble (0, nm, OBJPROP_PRICE, 1, p2);
   ObjectSetInteger(0, nm, OBJPROP_COLOR,      clr);
   ObjectSetInteger(0, nm, OBJPROP_STYLE,      STYLE_SOLID);
   ObjectSetInteger(0, nm, OBJPROP_WIDTH,      1);
   ObjectSetInteger(0, nm, OBJPROP_FILL,       (long)true);   // 채움 ON
   ObjectSetInteger(0, nm, OBJPROP_BACK,       true);         // 봉 뒤로
   ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, nm, OBJPROP_HIDDEN,     true);
}

//+------------------------------------------------------------------+
//| 수평 세그먼트 라인 (OBJ_TREND, ray 옵션)                          |
//+------------------------------------------------------------------+
void _DrawHLine(const string nm,
                const datetime t1, const datetime t2,
                const double price,
                const color clr, const ENUM_LINE_STYLE sty, const int w,
                const bool ray)
{
   _EnsureObj(nm, OBJ_TREND, t1, price);
   ObjectSetInteger(0, nm, OBJPROP_TIME,  0, t1);
   ObjectSetDouble (0, nm, OBJPROP_PRICE, 0, price);
   ObjectSetInteger(0, nm, OBJPROP_TIME,  1, t2);
   ObjectSetDouble (0, nm, OBJPROP_PRICE, 1, price);
   ObjectSetInteger(0, nm, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, nm, OBJPROP_STYLE, sty);
   ObjectSetInteger(0, nm, OBJPROP_WIDTH, w);
   ObjectSetInteger(0, nm, OBJPROP_RAY_RIGHT, (long)ray);
   ObjectSetInteger(0, nm, OBJPROP_RAY_LEFT,  (long)false);
}

//+------------------------------------------------------------------+
//| 화살표 트렌드 라인 (인과관계 표시용)                              |
//+------------------------------------------------------------------+
void _DrawArrowLine(const string nm,
                    const datetime t1, const double p1,
                    const datetime t2, const double p2,
                    const color clr, const ENUM_LINE_STYLE sty, const int w)
{
   if(ObjectFind(0, nm) < 0)
      ObjectCreate(0, nm, OBJ_ARROWED_LINE, 0, t1, p1, t2, p2);
   ObjectSetInteger(0, nm, OBJPROP_TIME,  0, t1);
   ObjectSetDouble (0, nm, OBJPROP_PRICE, 0, p1);
   ObjectSetInteger(0, nm, OBJPROP_TIME,  1, t2);
   ObjectSetDouble (0, nm, OBJPROP_PRICE, 1, p2);
   ObjectSetInteger(0, nm, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, nm, OBJPROP_STYLE, sty);
   ObjectSetInteger(0, nm, OBJPROP_WIDTH, w);
   ObjectSetInteger(0, nm, OBJPROP_RAY_RIGHT, (long)false);
   ObjectSetInteger(0, nm, OBJPROP_RAY_LEFT,  (long)false);
   ObjectSetInteger(0, nm, OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0, nm, OBJPROP_HIDDEN,    true);
   ObjectSetInteger(0, nm, OBJPROP_BACK,      false);
}

//+------------------------------------------------------------------+
//| 텍스트 라벨                                                        |
//+------------------------------------------------------------------+
void _DrawText(const string nm,
               const datetime t, const double price,
               const string txt, const color clr,
               const ENUM_SRI_ANCHOR anchor,
               const int fontSize = 0)
{
   _EnsureObj(nm, OBJ_TEXT, t, price);
   ObjectSetInteger(0, nm, OBJPROP_TIME,  0, t);
   ObjectSetDouble (0, nm, OBJPROP_PRICE, 0, price);
   ObjectSetString (0, nm, OBJPROP_TEXT,  txt);
   ObjectSetInteger(0, nm, OBJPROP_COLOR, clr);
   ObjectSetString (0, nm, OBJPROP_FONT,  "Trebuchet MS");
   ObjectSetInteger(0, nm, OBJPROP_FONTSIZE,
                    fontSize > 0 ? fontSize : InpLblFontSize);

   ENUM_ANCHOR_POINT ap = ANCHOR_RIGHT_UPPER;
   switch(anchor)
   {
      case SRI_ANCHOR_RT_UP: ap = ANCHOR_RIGHT_UPPER; break;
      case SRI_ANCHOR_RT_DN: ap = ANCHOR_RIGHT_LOWER; break;
      case SRI_ANCHOR_LT_UP: ap = ANCHOR_LEFT_UPPER;  break;
      case SRI_ANCHOR_LT_DN: ap = ANCHOR_LEFT_LOWER;  break;
   }
   ObjectSetInteger(0, nm, OBJPROP_ANCHOR, ap);
}

//+------------------------------------------------------------------+
//| 코너 고정 라벨 (픽셀 좌표)                                        |
//+------------------------------------------------------------------+
void _DrawCornerLabel(const string nm,
                      const int x, const int y,
                      const string txt, const color clr, const int fs)
{
   if(ObjectFind(0, nm) < 0)
      ObjectCreate(0, nm, OBJ_LABEL, 0, 0, 0);
   ObjectSetInteger(0, nm, OBJPROP_CORNER,    CORNER_LEFT_UPPER);
   ObjectSetInteger(0, nm, OBJPROP_ANCHOR,    ANCHOR_LEFT_UPPER);
   ObjectSetInteger(0, nm, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, nm, OBJPROP_YDISTANCE, y);
   ObjectSetString (0, nm, OBJPROP_TEXT,      txt);
   ObjectSetInteger(0, nm, OBJPROP_COLOR,     clr);
   ObjectSetString (0, nm, OBJPROP_FONT,      "Trebuchet MS");
   ObjectSetInteger(0, nm, OBJPROP_FONTSIZE,  fs);
   ObjectSetInteger(0, nm, OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0, nm, OBJPROP_HIDDEN,    true);
   ObjectSetInteger(0, nm, OBJPROP_BACK,      false);
}

//+------------------------------------------------------------------+
//| 마커 (화살표 객체로 점/별 등 표시)                                |
//+------------------------------------------------------------------+
void _DrawMarker(const string nm,
                 const datetime t, const double price,
                 const int code, const color clr, const int w)
{
   _EnsureObj(nm, OBJ_ARROW, t, price);
   ObjectSetInteger(0, nm, OBJPROP_TIME,       0, t);
   ObjectSetDouble (0, nm, OBJPROP_PRICE,      0, price);
   ObjectSetInteger(0, nm, OBJPROP_ARROWCODE,  code);
   ObjectSetInteger(0, nm, OBJPROP_COLOR,      clr);
   ObjectSetInteger(0, nm, OBJPROP_WIDTH,      w);
   ObjectSetInteger(0, nm, OBJPROP_ANCHOR,     ANCHOR_CENTER);
}

//+------------------------------------------------------------------+
//| 수직선 (OBJ_VLINE) — 종료선 강조 등에 사용                        |
//+------------------------------------------------------------------+
void _DrawVLine(const string nm,
                const datetime t,
                const color clr, const int w,
                const ENUM_LINE_STYLE sty)
{
   if(ObjectFind(0, nm) < 0)
      ObjectCreate(0, nm, OBJ_VLINE, 0, t, 0);
   ObjectSetInteger(0, nm, OBJPROP_TIME,  0, t);
   ObjectSetInteger(0, nm, OBJPROP_COLOR,      clr);
   ObjectSetInteger(0, nm, OBJPROP_STYLE,      sty);
   ObjectSetInteger(0, nm, OBJPROP_WIDTH,      w);
   ObjectSetInteger(0, nm, OBJPROP_BACK,       true);   // 봉 뒤로
   ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, nm, OBJPROP_HIDDEN,     true);
}

#endif // SRI_DRAWCORE_MQH
