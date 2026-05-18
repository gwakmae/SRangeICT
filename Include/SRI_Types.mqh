//+------------------------------------------------------------------+
//|                          SRI_Types.mqh                           |
//|          SRangeICT — FVGItem / IFVGItem / CISDItem 구조체        |
//+------------------------------------------------------------------+
#ifndef SRI_TYPES_MQH
#define SRI_TYPES_MQH

//+------------------------------------------------------------------+
//| FVG (Fair Value Gap)                                             |
//| 3봉 패턴: candle[i-2], candle[i-1], candle[i]                    |
//|  Bull: low[i]  > high[i-2]  → 갭 = [high[i-2] .. low[i]]        |
//|  Bear: high[i] < low[i-2]   → 갭 = [high[i]   .. low[i-2]]      |
//+------------------------------------------------------------------+
struct FVGItem
{
   datetime tStartBar;  // 1번봉(i-2) 시간 → 박스 좌측 시작점
   datetime tBar;       // 가운데 봉(impulse, i-1) 시간
   double   top;
   double   bot;
   bool     isBull;
   bool     mitigated;
   bool     invalidated;

   FVGItem() : tStartBar(0), tBar(0), top(0), bot(0),
               isBull(true), mitigated(false), invalidated(false) {}
};

//+------------------------------------------------------------------+
//| IFVG (Inverse Fair Value Gap)                                    |
//+------------------------------------------------------------------+
struct IFVGItem
{
   datetime tOriginBar;
   datetime tMitigatedBar;
   double   top;
   double   bot;
   bool     isBull;
   bool     invalidated;

   IFVGItem() : tOriginBar(0), tMitigatedBar(0), top(0), bot(0),
                isBull(true), invalidated(false) {}
};

//+------------------------------------------------------------------+
//| CISD (Change In State Of Delivery)                               |
//+------------------------------------------------------------------+
struct CISDItem
{
   datetime tBar;
   double   swingLevel;
   bool     isBull;
   bool     invalidated;

   CISDItem() : tBar(0), swingLevel(0), isBull(true), invalidated(false) {}
};

#endif // SRI_TYPES_MQH
