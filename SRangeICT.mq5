//+------------------------------------------------------------------+
//|                          SRangeICT.mq5                           |
//|   Set Range 구역 내 FVG / IFVG / CISD 실시간 감지 인디케이터     |
//+------------------------------------------------------------------+
#property copyright   "SRangeICT"
#property version     "1.08"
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

//+------------------------------------------------------------------+
int OnInit()
{
   SRI_AlertInit();
   SRI_CreateButtons();
   Comment("SRangeICT 로딩 중...");
   EventSetTimer(1);
   return INIT_SUCCEEDED;
}

//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   EventKillTimer();
   SRI_Cleanup(false);   // ← false: 버튼도 함께 삭제
   Comment("");
}

//+------------------------------------------------------------------+
void OnTimer()
{
   ChartSetInteger(0, CHART_BRING_TO_TOP, true);
   EventKillTimer();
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
      SRI_Cleanup(true);    // ← true: 버튼 보존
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
   //--- 버튼이 없으면 재생성
   if(ObjectFind(0, SRI_BTN_REFRESH) < 0)
      SRI_CreateButtons();

   //--- 새 봉 가드
   static datetime s_lastBar = 0;
   datetime curBar = iTime(_Symbol, InpScanTF, 0);
   if(curBar == 0) return rates_total;

   if(!g_forceRescan && curBar == s_lastBar && prev_calculated > 0)
      return rates_total;

   s_lastBar     = curBar;
   g_forceRescan = false;

   //--- SetRange 수직선 읽기
   datetime rStart = 0, rEnd = 0;
   bool isRange = SRI_ReadRange(rStart, rEnd);

   //--- 봉 데이터 로드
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

   //--- ★ 핵심: 마지막 봉이 현재 진행 중인 봉이면 제거
   //    R[]의 마지막 봉 시간 == curBar(현재 열린봉) 이면 미확정 봉 → 제거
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

   //--- 기존 객체 정리 (버튼 보존)
   SRI_Cleanup(true);

   //--- 스캔
   FVGItem  fvgs[];
   IFVGItem ifvgs[];
   CISDItem cisds[];
   SRI_ScanAll(R, fvgs, ifvgs, cisds);

   //--- 만료 판정
   bool isExpired = isRange && SRI_IsRangeExpired(rEnd);

   //--- 박스 우측 끝
   datetime tRight = SRI_BoxRightTime();

   //--- 만료 마커
   if(isExpired)
      _DrawExpiredMarker(rEnd);

   //--- 그리기
   if(g_showFVG)  SRI_DrawFVG(fvgs,  tRight);
   if(g_showIFVG) SRI_DrawIFVG(ifvgs, tRight);
   if(g_showCISD) SRI_DrawCISD(cisds, tRight);

   //--- 범례
   SRI_DrawLegend(g_showFVG  ? ArraySize(fvgs)  : 0,
                  g_showIFVG ? ArraySize(ifvgs) : 0,
                  g_showCISD ? ArraySize(cisds) : 0,
                  isRange, rStart, rEnd);

   //--- 알람
   SRI_CheckAlerts(fvgs, ifvgs, cisds, isRange, rStart, rEnd);

   //--- 만료 알림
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
         "⚠ RANGE EXPIRED — 새 SetRange 필요",
         clrRed, InpLegendFS+1);
   }

   //--- Comment
   Comment(StringFormat(
      "SRangeICT v1.08  [%s %s]\n"
      "모드: %s%s\n"
      "확정봉: %d봉  /  FVG: %d   IFVG: %d   CISD: %d  (표시 제한: %d/%d/%d)\n"
      "마지막 스캔: %s",
      _Symbol, EnumToString(InpScanTF),
      isRange
         ? StringFormat("RANGE %s~%s",
                        TimeToString(rStart, TIME_MINUTES),
                        TimeToString(rEnd,   TIME_MINUTES))
         : StringFormat("RECENT %d봉", InpLookback),
      isExpired ? "  ⚠ EXPIRED" : "",
      rSize,
      g_showFVG  ? ArraySize(fvgs)  : 0,
      g_showIFVG ? ArraySize(ifvgs) : 0,
      g_showCISD ? ArraySize(cisds) : 0,
      InpMaxFVG, InpMaxIFVG, InpMaxCISD,
      TimeToString(TimeCurrent(), TIME_DATE|TIME_MINUTES)
   ));

   ChartRedraw();
   return rates_total;
}
//+------------------------------------------------------------------+
