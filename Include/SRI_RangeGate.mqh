//+------------------------------------------------------------------+
//|                       SRI_RangeGate.mqh                          |
//|   SetRange 수직선 읽기 + 차트 우측 시간 계산 + 객체 정리         |
//|   + 범위 만료 / 진행률 유틸리티                                  |
//+------------------------------------------------------------------+
#ifndef SRI_RANGEGATE_MQH
#define SRI_RANGEGATE_MQH

#include "SRI_Defines.mqh"
#include "SRI_Inputs.mqh"

//+------------------------------------------------------------------+
//| 수직선 두 개에서 범위 읽기                                        |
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
//| 범위 만료 상태 확인                                               |
//+------------------------------------------------------------------+
bool SRI_IsRangeExpired(const datetime rEnd)
{
   if(rEnd == 0) return false;
   datetime curBar = iTime(_Symbol, InpScanTF, 0);
   if(curBar == 0) curBar = TimeCurrent();
   return (curBar > rEnd);
}

//+------------------------------------------------------------------+
//| 범위 진행률                                                        |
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
//| 차트 우측 가시 시간 (라벨/배너용 fallback)                        |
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
//| 박스/라인의 우측 끝 시간                                          |
//|  - InpBoxRightBars > 0 : 현재봉 + N봉                            |
//|  - InpBoxRightBars = 0 : SRI_RightTime() (차트 우측끝)           |
//|  → 박스 다발이 우측에서 자연스럽게 끝나도록 제한                  |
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
//| SRI_ 접두사 객체 일괄 삭제                                        |
//| keepButtons: true=버튼 보존, false=버튼도 삭제                    |
//+------------------------------------------------------------------+
void SRI_Cleanup(bool keepButtons = true)
{
   int total   = ObjectsTotal(0, -1, -1);
   int removed = 0;
   for(int i = total - 1; i >= 0; i--)
   {
      string nm = ObjectName(0, i, -1, -1);

      // 외부 객체(SetRange 수직선) 보존
      if(nm == SRI_VLINE_START || nm == SRI_VLINE_END) continue;

      // 버튼 보존 여부
      if(keepButtons && StringFind(nm, SRI_PREFIX "btn_") == 0) continue;

      // SRI_ 접두사 객체만 삭제
      if(StringFind(nm, SRI_PREFIX) == 0)
      {
         if(ObjectDelete(0, nm)) removed++;
      }
   }
   if(removed > 0)
      PrintFormat("[SRI] 기존 객체 %d개 정리", removed);
}

#endif // SRI_RANGEGATE_MQH
