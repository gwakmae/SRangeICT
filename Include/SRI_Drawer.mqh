//+------------------------------------------------------------------+
//|                          SRI_Drawer.mqh                          |
//|     FVG / IFVG / CISD 미니멀 시각화                              |
//|  ★ v1.08: 무력화된 패턴은 Detector에서 사전 제거되어 전달됨      |
//|  ★ v1.08: FVG 박스 좌측 시작점 tStartBar(1번봉) 기준으로 수정   |
//+------------------------------------------------------------------+
#ifndef SRI_DRAWER_MQH
#define SRI_DRAWER_MQH

#include "SRI_Defines.mqh"
#include "SRI_Types.mqh"
#include "SRI_Inputs.mqh"
#include "SRI_DrawCore.mqh"

//+------------------------------------------------------------------+
//| 툴팁 빌더                                                         |
//+------------------------------------------------------------------+
string _BuildTip(const string body, const string footer = "")
{
   string padding = "";
   for(int i = 0; i < InpTipPadTop; i++)
      padding += " \n";

   string result = padding + body;

   if(InpTipShowFooter && footer != "")
      result += "\n──────────────\n" + footer;

   return result;
}

void _SetTooltip(const string nm, const string body, const string footer = "")
{
   ObjectSetString(0, nm, OBJPROP_TOOLTIP, _BuildTip(body, footer));
}

//+------------------------------------------------------------------+
//| TF enum → 짧은 표기                                               |
//+------------------------------------------------------------------+
string _TFShort(const ENUM_TIMEFRAMES tf)
{
   switch(tf)
   {
      case PERIOD_M1:  return "M1";
      case PERIOD_M2:  return "M2";
      case PERIOD_M3:  return "M3";
      case PERIOD_M4:  return "M4";
      case PERIOD_M5:  return "M5";
      case PERIOD_M6:  return "M6";
      case PERIOD_M10: return "M10";
      case PERIOD_M12: return "M12";
      case PERIOD_M15: return "M15";
      case PERIOD_M20: return "M20";
      case PERIOD_M30: return "M30";
      case PERIOD_H1:  return "H1";
      case PERIOD_H2:  return "H2";
      case PERIOD_H3:  return "H3";
      case PERIOD_H4:  return "H4";
      case PERIOD_H6:  return "H6";
      case PERIOD_H8:  return "H8";
      case PERIOD_H12: return "H12";
      case PERIOD_D1:  return "D1";
      case PERIOD_W1:  return "W1";
      case PERIOD_MN1: return "MN";
      case PERIOD_CURRENT:
      {
         ENUM_TIMEFRAMES cur = (ENUM_TIMEFRAMES)Period();
         if(cur == PERIOD_CURRENT) return "?";
         return _TFShort(cur);
      }
      default:
      {
         int sec = PeriodSeconds(tf);
         if(sec >= 86400) return StringFormat("%dD", sec/86400);
         if(sec >= 3600)  return StringFormat("%dH", sec/3600);
         if(sec >= 60)    return StringFormat("M%d", sec/60);
         return StringFormat("%ds", sec);
      }
   }
}

//+------------------------------------------------------------------+
//| 표시 시작 인덱스 계산                                             |
//+------------------------------------------------------------------+
int _StartIdx(const int total, const int maxShow)
{
   if(maxShow <= 0 || total <= maxShow) return 0;
   return total - maxShow;
}

//====================================================================
//  FVG
//====================================================================
void SRI_DrawFVG(const FVGItem &items[], const datetime tRight)
{
   int n = ArraySize(items);
   if(n == 0) return;

   int    s       = _StartIdx(n, InpMaxFVG);
   int    lastIdx = n - 1;
   string tfStr   = _TFShort(InpScanTF);

   for(int i = s; i < n; i++)
   {
      color  clr  = items[i].isBull ? InpFVGBullClr : InpFVGBearClr;
      string sym  = items[i].isBull ? "▲" : "▼";
      string dir  = items[i].isBull ? "Bullish" : "Bearish";
      string base = StringFormat("%sFVG_%d_%s", SRI_PREFIX, i,
                                 items[i].isBull ? "B" : "S");

      double size_pt = (items[i].top - items[i].bot) / _Point;

      string body = StringFormat(
         "FVG #%d %s  [%s %s]\n"
         "상태  : ✅ 활성 (미채움)\n"
         "방향  : %s\n"
         "Top   : %.5f\n"
         "Bot   : %.5f\n"
         "Size  : %.0f pt\n"
         "Time  : %s",
         i+1, sym, _Symbol, tfStr,
         dir,
         items[i].top, items[i].bot, size_pt,
         TimeToString(items[i].tBar, TIME_DATE|TIME_MINUTES));

      string footer = StringFormat("%s FVG ✅  %.5f~%.5f  %s",
                                   sym, items[i].top, items[i].bot, tfStr);

      //--- ① 외곽 박스: tStartBar(1번봉) ~ tRight
      string boxNm = base + "_box";
      _DrawRect(boxNm,
                items[i].tStartBar, items[i].top,
                tRight,             items[i].bot,
                clr, InpFVGWidth, InpFVGStyle);
      _SetTooltip(boxNm, body, footer);

      //--- ② 우측 태그
      bool drawTag = InpShowLblR &&
                     (!InpTagLatestOnly || i == lastIdx);
      if(drawTag)
      {
         string tagNm = base + "_tag";
         _DrawText(tagNm, tRight,
                   items[i].isBull ? items[i].top : items[i].bot,
                   StringFormat("F%d%s", i+1, sym), clr,
                   items[i].isBull ? SRI_ANCHOR_RT_DN : SRI_ANCHOR_RT_UP);
         _SetTooltip(tagNm, body, footer);
      }
   }
}

//====================================================================
//  IFVG
//====================================================================
void SRI_DrawIFVG(const IFVGItem &items[], const datetime tRight)
{
   int n = ArraySize(items);
   if(n == 0) return;

   int    s       = _StartIdx(n, InpMaxIFVG);
   int    lastIdx = n - 1;
   string tfStr   = _TFShort(InpScanTF);

   for(int i = s; i < n; i++)
   {
      color  clr  = items[i].isBull ? InpIFVGBullClr : InpIFVGBearClr;
      string sym  = items[i].isBull ? "▲" : "▼";
      string dir  = items[i].isBull ? "Bullish (반전 후 상승)" : "Bearish (반전 후 하락)";
      string base = StringFormat("%sIFVG_%d_%s", SRI_PREFIX, i,
                                 items[i].isBull ? "B" : "S");

      double size_pt  = (items[i].top - items[i].bot) / _Point;
      double midPrice = (items[i].top + items[i].bot) * 0.5;

      string body = StringFormat(
         "IFVG #%d %s  [%s %s]\n"
         "상태      : ✅ 활성\n"
         "방향      : %s\n"
         "Top       : %.5f\n"
         "Bot       : %.5f\n"
         "Size      : %.0f pt\n"
         "원본 FVG  : %s\n"
         "채움(반전): %s",
         i+1, sym, _Symbol, tfStr,
         dir,
         items[i].top, items[i].bot, size_pt,
         TimeToString(items[i].tOriginBar,    TIME_DATE|TIME_MINUTES),
         TimeToString(items[i].tMitigatedBar, TIME_DATE|TIME_MINUTES));

      string footer = StringFormat("%s IFVG ✅  %.5f~%.5f  %s",
                                   sym, items[i].top, items[i].bot, tfStr);

      //--- ① 외곽 박스
      string boxNm = base + "_box";
      _DrawRect(boxNm,
                items[i].tMitigatedBar, items[i].top,
                tRight,                 items[i].bot,
                clr, InpIFVGWidth+1, InpIFVGStyle);
      _SetTooltip(boxNm, body, footer);

      //--- ② mitigation 봉 ⚡ 마커
      string mitNm = base + "_mit";
      _DrawMarker(mitNm, items[i].tMitigatedBar, midPrice,
                  167, clr, 1);
      _SetTooltip(mitNm, body, footer);

      //--- ③ 우측 태그
      bool drawTag = InpShowLblR &&
                     (!InpTagLatestOnly || i == lastIdx);
      if(drawTag)
      {
         string tagNm = base + "_tag";
         _DrawText(tagNm, tRight,
                   items[i].isBull ? items[i].top : items[i].bot,
                   StringFormat("IF%d%s", i+1, sym), clr,
                   items[i].isBull ? SRI_ANCHOR_RT_DN : SRI_ANCHOR_RT_UP);
         _SetTooltip(tagNm, body, footer);
      }
   }
}

//====================================================================
//  CISD
//====================================================================
void SRI_DrawCISD(const CISDItem &items[], const datetime tRight)
{
   int n = ArraySize(items);
   if(n == 0) return;

   int    s       = _StartIdx(n, InpMaxCISD);
   int    lastIdx = n - 1;
   string tfStr   = _TFShort(InpScanTF);

   for(int i = s; i < n; i++)
   {
      color  clr    = items[i].isBull ? InpCISDBullClr : InpCISDBearClr;
      string dir    = items[i].isBull ? "B" : "S";
      string sym    = items[i].isBull ? "▲" : "▼";
      string dirStr = items[i].isBull ? "Bullish (상향 돌파)" : "Bearish (하향 돌파)";
      string base   = StringFormat("%sCISD_%d_%s", SRI_PREFIX, i, dir);

      string body = StringFormat(
         "CISD #%d %s BREAK  [%s %s]\n"
         "상태    : ✅ 활성\n"
         "방향    : %s\n"
         "Level   : %.5f\n"
         "스윙범위: Left=%d  Right=%d\n"
         "Bar     : %s",
         i+1, sym, _Symbol, tfStr,
         dirStr,
         items[i].swingLevel,
         InpCISDLeft, InpCISDRight,
         TimeToString(items[i].tBar, TIME_DATE|TIME_MINUTES));

      string footer = StringFormat("%s CISD ✅  Lv:%.5f  %s",
                                   sym, items[i].swingLevel, tfStr);

      //--- ① 화살표 마커
      string arrNm = base + "_arr";
      _DrawMarker(arrNm,
                  items[i].tBar, items[i].swingLevel,
                  items[i].isBull ? 233 : 234, clr, 3);
      _SetTooltip(arrNm, body, footer);

      //--- ② 레벨선
      string lineNm = base + "_level";
      _DrawHLine(lineNm,
                 items[i].tBar, tRight, items[i].swingLevel,
                 clr, STYLE_DOT, 1, false);
      _SetTooltip(lineNm, body, footer);

      //--- ③ 우측 태그
      bool drawTag = InpShowLblR &&
                     (!InpTagLatestOnly || i == lastIdx);
      if(drawTag)
      {
         string tagNm = base + "_tag";
         _DrawText(tagNm, tRight, items[i].swingLevel,
                   StringFormat("C%d%s", i+1, sym), clr,
                   items[i].isBull ? SRI_ANCHOR_RT_DN : SRI_ANCHOR_RT_UP);
         _SetTooltip(tagNm, body, footer);
      }
   }
}

//====================================================================
//  범례
//====================================================================
void SRI_DrawLegend(const int fvgCnt, const int ifvgCnt, const int cisCnt,
                    const bool isRange,
                    const datetime rStart, const datetime rEnd)
{
   if(!InpLegendOn) return;

   int x   = InpLegendX;
   int y   = InpLegendY;
   int fs  = InpLegendFS;
   int gap = fs + 5;

   string modeStr = isRange
      ? StringFormat("Range: %s ~ %s",
                     TimeToString(rStart, TIME_DATE|TIME_MINUTES),
                     TimeToString(rEnd,   TIME_DATE|TIME_MINUTES))
      : StringFormat("Recent %d bars", InpLookback);

   _DrawCornerLabel(SRI_PREFIX+"leg_title", x, y,
      StringFormat("SRangeICT  [%s %s]  %s",
                   _Symbol, _TFShort(InpScanTF), modeStr),
      clrBlack, fs+1);
   y += gap + 2;

   if(InpFVGOn)
   {
      string s = (InpMaxFVG > 0 && fvgCnt > InpMaxFVG)
         ? StringFormat("□ F#  FVG ✅ (%d활성, 표시%d)  Bull/Bear", fvgCnt, InpMaxFVG)
         : StringFormat("□ F#  FVG ✅ (%d활성)  Bull/Bear", fvgCnt);
      _DrawCornerLabel(SRI_PREFIX+"leg_fvg", x, y, s, InpFVGBullClr, fs);
      y += gap;
   }
   if(InpIFVGOn)
   {
      string s = (InpMaxIFVG > 0 && ifvgCnt > InpMaxIFVG)
         ? StringFormat("▣ IF#  IFVG ✅ (%d활성, 표시%d)  굵은박스+⚡", ifvgCnt, InpMaxIFVG)
         : StringFormat("▣ IF#  IFVG ✅ (%d활성)  굵은박스+⚡마커", ifvgCnt);
      _DrawCornerLabel(SRI_PREFIX+"leg_ifvg", x, y, s, InpIFVGBullClr, fs);
      y += gap;
   }
   if(InpCISDOn)
   {
      string s = (InpMaxCISD > 0 && cisCnt > InpMaxCISD)
         ? StringFormat("▲▼ C#  CISD ✅ (%d활성, 표시%d)  돌파레벨", cisCnt, InpMaxCISD)
         : StringFormat("▲▼ C#  CISD ✅ (%d활성)  돌파레벨선", cisCnt);
      _DrawCornerLabel(SRI_PREFIX+"leg_cisd", x, y, s, InpCISDBullClr, fs);
      y += gap;
   }

   _DrawCornerLabel(SRI_PREFIX+"leg_hint", x, y+4,
      "Tip: 박스/마커에 마우스 올리면 상세정보",
      clrGray, fs-1);
}

#endif // SRI_DRAWER_MQH
