//+------------------------------------------------------------------+
//|                        SRI_Detector.mqh                          |
//+------------------------------------------------------------------+
#ifndef SRI_DETECTOR_MQH
#define SRI_DETECTOR_MQH

#include "SRI_Types.mqh"
#include "SRI_Inputs.mqh"

//====================================================================
//  내부 헬퍼
//====================================================================
bool _IsSwingHigh(const MqlRates &R[], const int idx)
{
   int n = ArraySize(R);
   if(idx - InpCISDLeft  < 0)  return false;
   if(idx + InpCISDRight >= n) return false;
   double h = R[idx].high;
   for(int j = idx - InpCISDLeft; j <= idx + InpCISDRight; j++)
   {
      if(j == idx) continue;
      if(R[j].high >= h) return false;
   }
   return true;
}

bool _IsSwingLow(const MqlRates &R[], const int idx)
{
   int n = ArraySize(R);
   if(idx - InpCISDLeft  < 0)  return false;
   if(idx + InpCISDRight >= n) return false;
   double l = R[idx].low;
   for(int j = idx - InpCISDLeft; j <= idx + InpCISDRight; j++)
   {
      if(j == idx) continue;
      if(R[j].low <= l) return false;
   }
   return true;
}

int _FindBarIdx(const MqlRates &R[], const datetime t)
{
   int n = ArraySize(R);
   for(int i = n - 1; i >= 0; i--)
      if(R[i].time == t) return i;
   return -1;
}

//====================================================================
//  FVG 감지
//====================================================================
bool SRI_DetectFVG(const MqlRates &R[], const int i, FVGItem &out)
{
   if(i < 2) return false;

   double hL = R[i-2].high, lL = R[i-2].low;
   double hR = R[i].high,   lR = R[i].low;

   if(lR > hL)
   {
      double sz = lR - hL;
      if(InpFVGMinPts > 0 && sz < InpFVGMinPts * _Point) return false;
      out.tStartBar   = R[i-2].time;
      out.tBar        = R[i-1].time;
      out.top         = lR;
      out.bot         = hL;
      out.isBull      = true;
      out.mitigated   = false;
      out.invalidated = false;
      return true;
   }

   if(hR < lL)
   {
      double sz = lL - hR;
      if(InpFVGMinPts > 0 && sz < InpFVGMinPts * _Point) return false;
      out.tStartBar   = R[i-2].time;
      out.tBar        = R[i-1].time;
      out.top         = lL;
      out.bot         = hR;
      out.isBull      = false;
      out.mitigated   = false;
      out.invalidated = false;
      return true;
   }

   return false;
}

//====================================================================
//  FVG → IFVG 전환 판정
//  ★ 변경: FVG 완성봉(fvgEndIdx) 이후 InpIFVGMinBars봉 이상
//          지난 뒤에 채워져야 IFVG로 인정
//          → 생성 즉시 채워지는 노이즈성 FVG 필터링
//====================================================================
bool SRI_IsMitigated(const MqlRates &R[], const int fvgEndIdx,
                     const FVGItem &fvg, int &out_idx)
{
   int n = ArraySize(R);
   out_idx = -1;

   for(int k = fvgEndIdx + 1; k < n; k++)
   {
      if( fvg.isBull && R[k].close < fvg.bot)
      {
         // ★ FVG 완성봉으로부터 최소 InpIFVGMinBars봉 이상 경과해야 IFVG 인정
         if((k - fvgEndIdx) < InpIFVGMinBars) return false;
         out_idx = k;
         return true;
      }
      if(!fvg.isBull && R[k].close > fvg.top)
      {
         if((k - fvgEndIdx) < InpIFVGMinBars) return false;
         out_idx = k;
         return true;
      }
   }
   return false;
}

//====================================================================
//  무효화 판정 공통 함수
//====================================================================
bool _IsInvalidated(const MqlRates &R[],
                    const int startIdx,
                    const double top,
                    const double bot,
                    const bool isBull)
{
   int n          = ArraySize(R);
   int closeBreak = 0;

   for(int k = startIdx; k < n; k++)
   {
      if(isBull)
      {
         if(R[k].high < bot)  return true;   // 완전 돌파
         if(R[k].close < bot)
         {
            closeBreak++;
            if(InpInvalidCount > 0 && closeBreak >= InpInvalidCount)
               return true;
         }
      }
      else
      {
         if(R[k].low > top)   return true;   // 완전 돌파
         if(R[k].close > top)
         {
            closeBreak++;
            if(InpInvalidCount > 0 && closeBreak >= InpInvalidCount)
               return true;
         }
      }
   }
   return false;
}

//====================================================================
//  FVG 무효화 판정
//====================================================================
bool SRI_IsFVGInvalidated(const MqlRates &R[], const FVGItem &fvg)
{
   int startIdx = _FindBarIdx(R, fvg.tBar);
   if(startIdx < 0) return false;
   return _IsInvalidated(R, startIdx + 1, fvg.top, fvg.bot, fvg.isBull);
}

//====================================================================
//  IFVG 무효화 판정
//====================================================================
bool SRI_IsIFVGInvalidated(const MqlRates &R[], const IFVGItem &ifvg)
{
   int startIdx = _FindBarIdx(R, ifvg.tMitigatedBar);
   if(startIdx < 0) return false;
   return _IsInvalidated(R, startIdx + 1, ifvg.top, ifvg.bot, ifvg.isBull);
}

//====================================================================
//  CISD 무효화 판정
//====================================================================
bool SRI_IsCISDInvalidated(const MqlRates &R[], const CISDItem &cisd)
{
   int startIdx = _FindBarIdx(R, cisd.tBar);
   if(startIdx < 0) return false;
   return _IsInvalidated(R, startIdx + 1,
                         cisd.swingLevel, cisd.swingLevel,
                         cisd.isBull);
}

//====================================================================
//  CISD 감지
//====================================================================
bool SRI_DetectCISD(const MqlRates &R[], const int i, CISDItem &out)
{
   int minIdx = InpCISDLeft + InpCISDRight + 1;
   if(i < minIdx) return false;

   double closeNow  = R[i].close;
   double closePrev = R[i-1].close;

   int searchFrom = i - 1;
   int searchTo   = MathMax(InpCISDLeft, i - InpCISDLeft - InpCISDRight - 1);

   for(int j = searchFrom; j >= searchTo; j--)
   {
      if(_IsSwingHigh(R, j) && closeNow > R[j].high && closePrev <= R[j].high)
      {
         out.tBar        = R[i].time;
         out.swingLevel  = R[j].high;
         out.isBull      = true;
         out.invalidated = false;
         return true;
      }
      if(_IsSwingLow(R, j) && closeNow < R[j].low && closePrev >= R[j].low)
      {
         out.tBar        = R[i].time;
         out.swingLevel  = R[j].low;
         out.isBull      = false;
         out.invalidated = false;
         return true;
      }
   }
   return false;
}

//====================================================================
//  전체 스캔 — 1패스 수집 + 2패스 무력화 판정
//====================================================================
void SRI_ScanAll(const MqlRates &R[],
                 FVGItem  &outFVG[],
                 IFVGItem &outIFVG[],
                 CISDItem &outCISD[])
{
   ArrayResize(outFVG,  0);
   ArrayResize(outIFVG, 0);
   ArrayResize(outCISD, 0);

   int n = ArraySize(R);

   FVGItem  tmpFVG[];
   IFVGItem tmpIFVG[];
   CISDItem tmpCISD[];

   //--- 1패스: 패턴 수집
   for(int i = 2; i < n; i++)
   {
      FVGItem f;
      if(SRI_DetectFVG(R, i, f))
      {
         int mitIdx = -1;
         if(SRI_IsMitigated(R, i, f, mitIdx))
         {
            f.mitigated = true;

            IFVGItem ifvg;
            ifvg.tOriginBar    = f.tBar;
            ifvg.tMitigatedBar = R[mitIdx].time;
            ifvg.top           = f.top;
            ifvg.bot           = f.bot;
            ifvg.isBull        = !f.isBull;
            ifvg.invalidated   = false;

            int ki = ArraySize(tmpIFVG);
            ArrayResize(tmpIFVG, ki + 1);
            tmpIFVG[ki] = ifvg;
         }
         else
         {
            int kf = ArraySize(tmpFVG);
            ArrayResize(tmpFVG, kf + 1);
            tmpFVG[kf] = f;
         }
      }

      CISDItem c;
      if(SRI_DetectCISD(R, i, c))
      {
         int kc = ArraySize(tmpCISD);
         ArrayResize(tmpCISD, kc + 1);
         tmpCISD[kc] = c;
      }
   }

   //--- 2패스: 무력화 판정 후 출력
   int nf = ArraySize(tmpFVG);
   for(int i = 0; i < nf; i++)
      if(!SRI_IsFVGInvalidated(R, tmpFVG[i]))
      {
         int k = ArraySize(outFVG);
         ArrayResize(outFVG, k + 1);
         outFVG[k] = tmpFVG[i];
      }

   int ni = ArraySize(tmpIFVG);
   for(int i = 0; i < ni; i++)
      if(!SRI_IsIFVGInvalidated(R, tmpIFVG[i]))
      {
         int k = ArraySize(outIFVG);
         ArrayResize(outIFVG, k + 1);
         outIFVG[k] = tmpIFVG[i];
      }

   int nc = ArraySize(tmpCISD);
   for(int i = 0; i < nc; i++)
      if(!SRI_IsCISDInvalidated(R, tmpCISD[i]))
      {
         int k = ArraySize(outCISD);
         ArrayResize(outCISD, k + 1);
         outCISD[k] = tmpCISD[i];
      }
}

#endif // SRI_DETECTOR_MQH
