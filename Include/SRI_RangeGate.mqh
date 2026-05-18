//+------------------------------------------------------------------+
//|                       SRI_RangeGate.mqh                          |
//|   SetRange 수직선 읽기 + 생성 + 자동 확장                        |
//+------------------------------------------------------------------+
#ifndef SRI_RANGEGATE_MQH
#define SRI_RANGEGATE_MQH

#include "SRI_Defines.mqh"
#include "SRI_Inputs.mqh"

//+------------------------------------------------------------------+
bool SRI_ReadRange(datetime &out_start, datetime &out_end)
{
   bool hasS = (ObjectFind(0, SRI_VLINE_START) >= 0);
   bool hasE = (ObjectFind(0, SRI_VLINE_END)   >= 0);
   if(!hasS || !hasE) return false;

   datetime t1 = (datetime)ObjectGetInteger(0, SRI_VLINE_START, OBJPROP_TIME, 0);
   datetime t2 = (datetime)ObjectGetInteger(0, SRI_VLINE_END,   OBJPROP_TIME, 0);
   if(t1 == 0 || t2 == 0) return false;

   out_start = (t1 < t2) ? t1 : t2;
   out_end   = (t1 < t2) ? t2 : t1;
   return true;
}

//+------------------------------------------------------------------+
bool SRI_IsRangeExpired(const datetime rEnd)
{
   if(rEnd == 0) return false;
   datetime curBar = iTime(_Symbol, InpScanTF, 0);
   if(curBar == 0) curBar = TimeCurrent();
   return (curBar > rEnd);
}

//+------------------------------------------------------------------+
double SRI_RangeProgress(const datetime rStart, const datetime rEnd)
{
   if(rStart == 0 || rEnd == 0 || rEnd <= rStart) return 0.0;
   datetime now = iTime(_Symbol, InpScanTF, 0);
   if(now == 0) now = TimeCurrent();
   if(now <= rStart) return 0.0;
   return (double)(now - rStart) / (double)(rEnd - rStart);
}

//+------------------------------------------------------------------+
datetime SRI_RightTime()
{
   int sec = PeriodSeconds(InpScanTF);
   if(sec <= 0) return TimeCurrent();

   datetime curBar = iTime(_Symbol, InpScanTF, 0);
   if(curBar <= 0) curBar = TimeCurrent();
   datetime maxRight = curBar + sec * InpLabelOffset;

   long   wpx = ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
   int    win = 0;
   double dp  = 0;
   datetime chartR = 0;
   if(wpx > 0 && ChartXYToTimePrice(0, (int)wpx - 5, 0, win, chartR, dp))
   {
      if(chartR > 0 && chartR <= maxRight)
      {
         int sh = iBarShift(_Symbol, InpScanTF, chartR, false);
         if(sh >= 0)
         {
            datetime snapped = iTime(_Symbol, InpScanTF, sh);
            return (snapped > 0) ? snapped : chartR;
         }
         return chartR;
      }
   }
   return maxRight;
}

//+------------------------------------------------------------------+
datetime SRI_BoxRightTime()
{
   if(InpBoxRightBars <= 0)
      return SRI_RightTime();

   int sec = PeriodSeconds(InpScanTF);
   if(sec <= 0) return TimeCurrent();

   datetime curBar = iTime(_Symbol, InpScanTF, 0);
   if(curBar <= 0) curBar = TimeCurrent();
   return curBar + sec * InpBoxRightBars;
}

//+------------------------------------------------------------------+
void SRI_Cleanup(bool keepButtons = true)
{
   int total   = ObjectsTotal(0, -1, -1);
   int removed = 0;
   for(int i = total - 1; i >= 0; i--)
   {
      string nm = ObjectName(0, i, -1, -1);

      if(nm == SRI_VLINE_START || nm == SRI_VLINE_END) continue;
      if(keepButtons && StringFind(nm, SRI_PREFIX "btn_") == 0) continue;
      if(StringFind(nm, SRI_PREFIX) == 0)
      {
         if(ObjectDelete(0, nm)) removed++;
      }
   }
   if(removed > 0)
      PrintFormat("[SRI] 기존 객체 %d개 정리", removed);
}

//+------------------------------------------------------------------+
//|  수직선 생성                                                      |
//+------------------------------------------------------------------+
void SRI_CreateRangeVLines(datetime tStart, datetime tEnd)
{
   // 기존 수직선 삭제
   if(ObjectFind(0, SRI_VLINE_START) >= 0)       ObjectDelete(0, SRI_VLINE_START);
   if(ObjectFind(0, SRI_VLINE_END) >= 0)         ObjectDelete(0, SRI_VLINE_END);
   if(ObjectFind(0, SRI_VLINE_START_LABEL) >= 0) ObjectDelete(0, SRI_VLINE_START_LABEL);
   if(ObjectFind(0, SRI_VLINE_END_LABEL) >= 0)   ObjectDelete(0, SRI_VLINE_END_LABEL);

   // 시작선
   if(!ObjectCreate(0, SRI_VLINE_START, OBJ_VLINE, 0, tStart, 0))
   {
      PrintFormat("[SRI] 시작선 생성 실패: %d", GetLastError());
      return;
   }
   ObjectSetInteger(0, SRI_VLINE_START, OBJPROP_COLOR,      InpStartColor);
   ObjectSetInteger(0, SRI_VLINE_START, OBJPROP_STYLE,      InpRangeStyle);
   ObjectSetInteger(0, SRI_VLINE_START, OBJPROP_WIDTH,      InpRangeLineWidth);
   ObjectSetInteger(0, SRI_VLINE_START, OBJPROP_SELECTABLE, true);
   ObjectSetInteger(0, SRI_VLINE_START, OBJPROP_SELECTED,   false);
   ObjectSetInteger(0, SRI_VLINE_START, OBJPROP_BACK,       false);
   ObjectSetString (0, SRI_VLINE_START, OBJPROP_TOOLTIP,    "SRI 범위 시작 [드래그로 조정]");

   // 종료선
   if(!ObjectCreate(0, SRI_VLINE_END, OBJ_VLINE, 0, tEnd, 0))
   {
      PrintFormat("[SRI] 종료선 생성 실패: %d", GetLastError());
      return;
   }
   ObjectSetInteger(0, SRI_VLINE_END, OBJPROP_COLOR,      InpEndColor);
   ObjectSetInteger(0, SRI_VLINE_END, OBJPROP_STYLE,      InpRangeStyle);
   ObjectSetInteger(0, SRI_VLINE_END, OBJPROP_WIDTH,      InpRangeLineWidth);
   ObjectSetInteger(0, SRI_VLINE_END, OBJPROP_SELECTABLE, true);
   ObjectSetInteger(0, SRI_VLINE_END, OBJPROP_SELECTED,   false);
   ObjectSetInteger(0, SRI_VLINE_END, OBJPROP_BACK,       false);
   ObjectSetString (0, SRI_VLINE_END, OBJPROP_TOOLTIP,    "SRI 범위 종료 [드래그로 조정]");

   // 라벨
   double pHi = ChartGetDouble(0, CHART_PRICE_MAX, 0);
   double pLo = ChartGetDouble(0, CHART_PRICE_MIN, 0);
   double pLabel = (pHi > pLo) ? pHi - (pHi - pLo) * 0.01
                                : SymbolInfoDouble(_Symbol, SYMBOL_BID);

   if(InpRangeShowLabel)
   {
      if(!ObjectCreate(0, SRI_VLINE_START_LABEL, OBJ_TEXT, 0, tStart, pLabel))
         PrintFormat("[SRI] 시작 라벨 생성 실패: %d", GetLastError());
      else
      {
         ObjectSetString (0, SRI_VLINE_START_LABEL, OBJPROP_TEXT,      "◀ START");
         ObjectSetInteger(0, SRI_VLINE_START_LABEL, OBJPROP_COLOR,     InpStartColor);
         ObjectSetString (0, SRI_VLINE_START_LABEL, OBJPROP_FONT,      "Trebuchet MS");
         ObjectSetInteger(0, SRI_VLINE_START_LABEL, OBJPROP_FONTSIZE,  InpRangeLabelSize);
         ObjectSetInteger(0, SRI_VLINE_START_LABEL, OBJPROP_ANCHOR,    ANCHOR_LEFT_UPPER);
         ObjectSetInteger(0, SRI_VLINE_START_LABEL, OBJPROP_SELECTABLE, true);
         ObjectSetInteger(0, SRI_VLINE_START_LABEL, OBJPROP_SELECTED,   false);
      }

      if(!ObjectCreate(0, SRI_VLINE_END_LABEL, OBJ_TEXT, 0, tEnd, pLabel))
         PrintFormat("[SRI] 종료 라벨 생성 실패: %d", GetLastError());
      else
      {
         ObjectSetString (0, SRI_VLINE_END_LABEL, OBJPROP_TEXT,      "END ▶");
         ObjectSetInteger(0, SRI_VLINE_END_LABEL, OBJPROP_COLOR,     InpEndColor);
         ObjectSetString (0, SRI_VLINE_END_LABEL, OBJPROP_FONT,      "Trebuchet MS");
         ObjectSetInteger(0, SRI_VLINE_END_LABEL, OBJPROP_FONTSIZE,  InpRangeLabelSize);
         ObjectSetInteger(0, SRI_VLINE_END_LABEL, OBJPROP_ANCHOR,    ANCHOR_LEFT_UPPER);
         ObjectSetInteger(0, SRI_VLINE_END_LABEL, OBJPROP_SELECTABLE, true);
         ObjectSetInteger(0, SRI_VLINE_END_LABEL, OBJPROP_SELECTED,   false);
      }
   }

   ChartRedraw(0);
}

//+------------------------------------------------------------------+
void SRI_DeleteRangeVLines()
{
   if(ObjectFind(0, SRI_VLINE_START) >= 0)       ObjectDelete(0, SRI_VLINE_START);
   if(ObjectFind(0, SRI_VLINE_END) >= 0)         ObjectDelete(0, SRI_VLINE_END);
   if(ObjectFind(0, SRI_VLINE_START_LABEL) >= 0) ObjectDelete(0, SRI_VLINE_START_LABEL);
   if(ObjectFind(0, SRI_VLINE_END_LABEL) >= 0)   ObjectDelete(0, SRI_VLINE_END_LABEL);
   ChartRedraw(0);
}

//+------------------------------------------------------------------+
void SRI_UpdateRangeEnd(datetime tNew)
{
   if(ObjectFind(0, SRI_VLINE_END) >= 0)
      ObjectSetInteger(0, SRI_VLINE_END, OBJPROP_TIME, 0, tNew);

   if(InpRangeShowLabel && ObjectFind(0, SRI_VLINE_END_LABEL) >= 0)
   {
      double pHi = ChartGetDouble(0, CHART_PRICE_MAX, 0);
      double pLo = ChartGetDouble(0, CHART_PRICE_MIN, 0);
      double pLabel = (pHi > pLo) ? pHi - (pHi - pLo) * 0.01
                                  : SymbolInfoDouble(_Symbol, SYMBOL_BID);
      ObjectSetInteger(0, SRI_VLINE_END_LABEL, OBJPROP_TIME,  0, tNew);
      ObjectSetDouble (0, SRI_VLINE_END_LABEL, OBJPROP_PRICE, 0, pLabel);
   }
}

//+------------------------------------------------------------------+
bool SRI_HasRangeVLines()
{
   return (ObjectFind(0, SRI_VLINE_START) >= 0 &&
           ObjectFind(0, SRI_VLINE_END) >= 0);
}

#endif // SRI_RANGEGATE_MQH
