//+------------------------------------------------------------------+
//|                          SRangeICT.mq5                           |
//|   Set Range 구역 내 FVG / IFVG / CISD 실시간 감지 인디케이터     |
//|   ★ v1.12: 자동 확장 조건 수정 (>=)                              |
//+------------------------------------------------------------------+
#property copyright   "SRangeICT"
#property version     "1.12"
#property description "Set Range 구역 FVG / IFVG / CISD 감지 인디케이터"
#property indicator_chart_window
#property indicator_buffers 0
#property indicator_plots   0

#include "Include/SRI_Defines.mqh"
#include "Include/SRI_Types.mqh"
#include "Include/SRI_Inputs.mqh"
#include "Include/SRI_Buttons.mqh"
#include "Include/SRI_RangeGate.mqh"
#include "Include/SRI_Detector.mqh"
#include "Include/SRI_DrawCore.mqh"
#include "Include/SRI_Drawer.mqh"
#include "Include/SRI_Alert.mqh"

#define SRI_OBJ_EXPIRED_VLINE  SRI_PREFIX "expired_vline"
#define SRI_OBJ_EXPIRED_LABEL  SRI_PREFIX "expired_label"
#define SRI_OBJ_EXPIRED_BANNER SRI_PREFIX "expired_banner"

static datetime s_lastProcessedBar = 0;

//+------------------------------------------------------------------+
int OnInit()
{
   SRI_AlertInit();
   SRI_CreateButtons();

   datetime tStart = iTime(_Symbol, PERIOD_CURRENT, InpStartBarsAgo);
   datetime tEnd;

   if(InpAutoExtendEnd)
   {
      datetime curBar = iTime(_Symbol, PERIOD_CURRENT, 0);
      int sec = PeriodSeconds(PERIOD_CURRENT);
      tEnd = curBar + 2 * sec;  // 2봉 뒤
   }
   else
   {
      tEnd = iTime(_Symbol, PERIOD_CURRENT, InpEndBarsAgo);
   }

   if(tEnd == 0) tEnd = TimeCurrent();
   SRI_CreateRangeVLines(tStart, tEnd);

   PrintFormat("[SRI] SetRange 자동 생성: start=%s (%d봉 전), end=%s%s",
               TimeToString(tStart, TIME_MINUTES), InpStartBarsAgo,
               TimeToString(tEnd,   TIME_MINUTES),
               InpAutoExtendEnd ? " (자동확장, 2봉뒤)" : "");

   Comment("SRangeICT 로딩 중...");
   return INIT_SUCCEEDED;
}

//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   SRI_Cleanup(false);
   Comment("");
}

//+------------------------------------------------------------------+
void OnChartEvent(const int id,
                  const long &lparam,
                  const double &dparam,
                  const string &sparam)
{
   if(id != CHARTEVENT_OBJECT_CLICK) return;

   if(SRI_IsClearClick(sparam))
   {
      SRI_Cleanup(true);
      SRI_DeleteRangeVLines();
      ObjectSetInteger(0, SRI_BTN_CLEAR, OBJPROP_STATE, false);
      ChartRedraw();
      return;
   }

   if(SRI_HandleButtonClick(sparam))
   {
      g_forceRescan = true;
      ChartSetSymbolPeriod(0, _Symbol, _Period);
      ChartRedraw();
   }
}

//+------------------------------------------------------------------+
void _DrawExpiredMarker(const datetime rEnd)
{
   _DrawVLine(SRI_OBJ_EXPIRED_VLINE,
              rEnd,
              InpExpEndClr, InpExpEndWidth, InpExpEndStyle);

   if(!InpExpShowLabel) return;

   double pHi = ChartGetDouble(0, CHART_PRICE_MAX, 0);
   double pLo = ChartGetDouble(0, CHART_PRICE_MIN, 0);
   double pLabel;
   if(pHi > pLo)
      pLabel = pHi - (pHi - pLo) * 0.03;
   else
      pLabel = SymbolInfoDouble(_Symbol, SYMBOL_BID);

   _DrawText(SRI_OBJ_EXPIRED_LABEL,
             rEnd, pLabel,
             "RANGE END ▶",
             InpExpEndClr,
             SRI_ANCHOR_LT_UP,
             InpLblFontSize);
}

//+------------------------------------------------------------------+
int OnCalculate(const int      rates_total,
                const int      prev_calculated,
                const datetime &time[],
                const double   &open[],
                const double   &high[],
                const double   &low[],
                const double   &close[],
                const long     &tick_volume[],
                const long     &volume[],
                const int      &spread[])
{
   // 버튼이 없으면 재생성
   if(ObjectFind(0, SRI_BTN_REFRESH) < 0)
      SRI_CreateButtons();

   // 새 봉 감지 (자동 확장용)
   datetime curBar = time[rates_total - 1];
   bool isNewBar = (s_lastProcessedBar != 0 && curBar != s_lastProcessedBar);
   if(isNewBar)
   {
      s_lastProcessedBar = curBar;

      // 자동 확장: 새 봉이 형성될 때 종료선 업데이트
      if(g_autoExtend && SRI_HasRangeVLines())
      {
         datetime rStart = 0, rEnd = 0;
         if(SRI_ReadRange(rStart, rEnd))
         {
            // ★ 조건: curBar >= rEnd (>= 로 변경)
            if(curBar >= rEnd)
            {
               int sec = PeriodSeconds(InpScanTF);
               SRI_UpdateRangeEnd(curBar + 2 * sec);
               PrintFormat("[SRI] 자동 확장: 종료선 → %s (2봉 뒤)",
                           TimeToString(curBar + 2 * sec, TIME_MINUTES));
            }
         }
      }
   }
   else if(s_lastProcessedBar == 0)
   {
      s_lastProcessedBar = curBar;
   }

   // SetRange 수직선 읽기
   datetime rStart = 0, rEnd = 0;
   bool isRange = SRI_ReadRange(rStart, rEnd);

   // 봉 데이터 로드
   MqlRates R[];
   ArraySetAsSeries(R, false);

   int copied = isRange
      ? CopyRates(_Symbol, InpScanTF, rStart, rEnd, R)
      : CopyRates(_Symbol, InpScanTF, 0, InpLookback, R);

   if(copied < 3)
   {
      Comment("SRangeICT: 데이터 로딩 중... (", copied, "봉)");
      return rates_total;
   }

   // 마지막 미확정 봉 제거
   int rSize = ArraySize(R);
   if(rSize > 0 && R[rSize-1].time == curBar)
   {
      ArrayResize(R, rSize - 1);
      rSize--;
   }

   if(rSize < 3)
   {
      Comment("SRangeICT: 확정봉 부족 (", rSize, "봉)");
      return rates_total;
   }

   // 새 봉 또는 강제 재스캔이 아니면 리턴
   if(!g_forceRescan && !isNewBar && prev_calculated > 0)
      return rates_total;

   g_forceRescan = false;

   // 기존 객체 정리
   SRI_Cleanup(true);

   // 스캔
   FVGItem  fvgs[];
   IFVGItem ifvgs[];
   CISDItem cisds[];
   SRI_ScanAll(R, fvgs, ifvgs, cisds);

   // 만료 판정
   bool isExpired = isRange && SRI_IsRangeExpired(rEnd);

   // 박스 우측 끝
   datetime tRight = SRI_BoxRightTime();

   // 만료 마커
   if(isExpired)
      _DrawExpiredMarker(rEnd);

   // 그리기
   if(g_showFVG)  SRI_DrawFVG(fvgs,  tRight);
   if(g_showIFVG) SRI_DrawIFVG(ifvgs, tRight);
   if(g_showCISD) SRI_DrawCISD(cisds, tRight);

   // 범례
   SRI_DrawLegend(g_showFVG  ? ArraySize(fvgs)  : 0,
                  g_showIFVG ? ArraySize(ifvgs) : 0,
                  g_showCISD ? ArraySize(cisds) : 0,
                  isRange, rStart, rEnd);

   // 알람
   SRI_CheckAlerts(fvgs, ifvgs, cisds, isRange, rStart, rEnd);

   // 만료 알림
   static datetime s_expiredAlertedRange = 0;
   if(isExpired)
   {
      if(s_expiredAlertedRange != rEnd)
      {
         s_expiredAlertedRange = rEnd;
         string expMsg = StringFormat(
            "[%s %s] ⚠ Range 만료\n종료선: %s\n현재봉: %s",
            _Symbol, EnumToString(InpScanTF),
            TimeToString(rEnd,   TIME_DATE|TIME_MINUTES),
            TimeToString(curBar, TIME_DATE|TIME_MINUTES));

         if(_Period == PERIOD_M5 && InpAltRangeExpired)
         {
            if(InpAltPopup)  Alert(expMsg);
            if(InpAltMobile) SendNotification(expMsg);
         }
         Print("[SRI] ", expMsg);
      }

      _DrawCornerLabel(SRI_OBJ_EXPIRED_BANNER,
         InpLegendX, InpLegendY - 18,
         "⚠ RANGE EXPIRED — SetRange 버튼 클릭",
         clrRed, InpLegendFS+1);
   }

   // Comment
   string modeStr = isRange
      ? StringFormat("Range: %s~%s",
                     TimeToString(rStart, TIME_MINUTES),
                     TimeToString(rEnd,   TIME_MINUTES))
      : "범위 없음 (SetRange 버튼 클릭)";
   string extendStr = g_autoExtend ? "  ⚡AUTO" : "";

   Comment(StringFormat(
      "SRangeICT v1.12  [%s %s]\n"
      "모드: %s%s\n"
      "확정봉: %d봉  /  FVG: %d   IFVG: %d   CISD: %d\n"
      "마지막 스캔: %s",
      _Symbol, EnumToString(InpScanTF),
      modeStr, extendStr,
      rSize,
      g_showFVG  ? ArraySize(fvgs)  : 0,
      g_showIFVG ? ArraySize(ifvgs) : 0,
      g_showCISD ? ArraySize(cisds) : 0,
      TimeToString(TimeCurrent(), TIME_DATE|TIME_MINUTES)
   ));

   ChartRedraw();
   return rates_total;
}
//+------------------------------------------------------------------+
