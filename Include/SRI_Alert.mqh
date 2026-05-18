//+------------------------------------------------------------------+
//|  Include/SRI_Alert.mqh                                           |
//|  알림 로직 – KST 변환 + 3캔들 근거 + 패턴 상세 설명            |
//+------------------------------------------------------------------+
#ifndef SRI_ALERT_MQH
#define SRI_ALERT_MQH

#include "SRI_Types.mqh"
#include "SRI_Inputs.mqh"

//--------------------------------------------------------------------
// 전역 변수
//--------------------------------------------------------------------
static long     g_brokerUtcOffsetSec = 0;
static bool     g_offsetDetected     = false;
static datetime g_lastAlertBar[3]    = {0, 0, 0}; // 0=FVG, 1=IFVG, 2=CISD

//--------------------------------------------------------------------
// 브로커 UTC 오프셋 감지 (최초 1회)
//--------------------------------------------------------------------
void _DetectBrokerOffset()
{
   if(g_offsetDetected) return;
   datetime tCur = TimeCurrent();
   datetime tGMT = TimeGMT();
   long diff     = (long)(tCur - tGMT);
   long halfHour = 1800;
   g_brokerUtcOffsetSec = (long)MathRound((double)diff / halfHour) * halfHour;
   g_offsetDetected = true;
}

//--------------------------------------------------------------------
// 브로커 시간 → KST 변환
//--------------------------------------------------------------------
datetime _ToKST(datetime brokerTime)
{
   long kstSec = (long)brokerTime - g_brokerUtcOffsetSec + (long)(9 * 3600);
   return (datetime)kstSec;
}

string _TimeKST(datetime brokerTime)
{
   datetime kst = _ToKST(brokerTime);
   return TimeToString(kst, TIME_DATE | TIME_MINUTES) + " KST";
}

//--------------------------------------------------------------------
// 타임프레임 문자열 변환
//--------------------------------------------------------------------
string _TFLabel(ENUM_TIMEFRAMES tf)
{
   switch(tf)
   {
      case PERIOD_M1:  return "M1 (1분봉)";
      case PERIOD_M2:  return "M2 (2분봉)";
      case PERIOD_M3:  return "M3 (3분봉)";
      case PERIOD_M4:  return "M4 (4분봉)";
      case PERIOD_M5:  return "M5 (5분봉)";
      case PERIOD_M6:  return "M6 (6분봉)";
      case PERIOD_M10: return "M10 (10분봉)";
      case PERIOD_M12: return "M12 (12분봉)";
      case PERIOD_M15: return "M15 (15분봉)";
      case PERIOD_M20: return "M20 (20분봉)";
      case PERIOD_M30: return "M30 (30분봉)";
      case PERIOD_H1:  return "H1 (1시간봉)";
      case PERIOD_H2:  return "H2 (2시간봉)";
      case PERIOD_H3:  return "H3 (3시간봉)";
      case PERIOD_H4:  return "H4 (4시간봉)";
      case PERIOD_H6:  return "H6 (6시간봉)";
      case PERIOD_H8:  return "H8 (8시간봉)";
      case PERIOD_H12: return "H12 (12시간봉)";
      case PERIOD_D1:  return "D1 (일봉)";
      case PERIOD_W1:  return "W1 (주봉)";
      case PERIOD_MN1: return "MN1 (월봉)";
      default:         return "Unknown TF";
   }
}

//--------------------------------------------------------------------
// ★ _TFShort → _AlertTFShort 로 이름 변경
//    SRI_Drawer.mqh 의 _TFShort 와 중복 방지
//--------------------------------------------------------------------
string _AlertTFShort(ENUM_TIMEFRAMES tf)
{
   string full = _TFLabel(tf);
   int sp = StringFind(full, " ");
   if(sp > 0) return StringSubstr(full, 0, sp);
   return full;
}

//--------------------------------------------------------------------
// 가격 포맷
//--------------------------------------------------------------------
string _PriceFmt(double price)
{
   return DoubleToString(price, _Digits);
}

//--------------------------------------------------------------------
// OHLC 한 줄 포맷
// ★ MqlRates 는 참조만 가능 → const 참조로 선언
//--------------------------------------------------------------------
string _OHLCLine(string label, const MqlRates &r)
{
   return StringFormat("  [%s] O:%s H:%s L:%s C:%s",
      label,
      _PriceFmt(r.open),
      _PriceFmt(r.high),
      _PriceFmt(r.low),
      _PriceFmt(r.close));
}

//--------------------------------------------------------------------
// 구분선
//--------------------------------------------------------------------
string _Sep() { return "────────────────────────────────"; }

//--------------------------------------------------------------------
// 초기화
//--------------------------------------------------------------------
void SRI_AlertInit()
{
   _DetectBrokerOffset();
   ArrayInitialize(g_lastAlertBar, 0);
}

//--------------------------------------------------------------------
// 단일 봉 OHLC 로드 헬퍼
//--------------------------------------------------------------------
bool _LoadBar(const string sym, ENUM_TIMEFRAMES tf,
              datetime t, MqlRates &out)
{
   MqlRates buf[];
   if(CopyRates(sym, tf, t, 1, buf) > 0)
   {
      out = buf[0];
      return true;
   }
   ZeroMemory(out);
   return false;
}

//====================================================================
//  FVG 알림
//  근거: tStartBar(1봉) / tStartBar+TF(2봉 갭) / tStartBar+2*TF(3봉)
//====================================================================
void _SendFVGAlert(FVGItem &item, ENUM_TIMEFRAMES tf)
{
   string sym     = _Symbol;
   string dir     = item.isBull ? "🔵 상승" : "🔴 하락";
   string tfLabel = _TFLabel(tf);
   string tfShort = _AlertTFShort(tf);
   int    sec     = PeriodSeconds(tf);

   MqlRates R1, R2, R3;
   bool ok1 = _LoadBar(sym, tf, item.tStartBar,          R1);
   bool ok2 = _LoadBar(sym, tf, item.tStartBar + sec,     R2);
   bool ok3 = _LoadBar(sym, tf, item.tStartBar + sec * 2, R3);

   string kst1 = _TimeKST(item.tStartBar);
   string kst2 = _TimeKST(item.tStartBar + sec);
   string kst3 = _TimeKST(item.tStartBar + sec * 2);

   string price1 = ok1 ? _PriceFmt(item.isBull ? R1.high : R1.low)  : "N/A";
   string price3 = ok3 ? _PriceFmt(item.isBull ? R3.low  : R3.high) : "N/A";

   string reason = item.isBull
      ? StringFormat("  1봉 고가(%s) > 3봉 저가(%s)\n  → 사이 미체결 구간 = 상승 FVG", price1, price3)
      : StringFormat("  1봉 저가(%s) < 3봉 고가(%s)\n  → 사이 미체결 구간 = 하락 FVG", price1, price3);

   string r1line = ok1 ? _OHLCLine("1봉 "+kst1, R1) : "  [1봉] 데이터 없음";
   string r2line = ok2 ? _OHLCLine("2봉 "+kst2, R2) : "  [2봉] 데이터 없음";
   string r3line = ok3 ? _OHLCLine("3봉 "+kst3, R3) : "  [3봉] 데이터 없음";

   string msg = StringFormat(
      "[%s %s] ✅ FVG 확정 %s\n"
      "%s\n"
      "KST    : %s\n"
      "TF     : %s\n"
      "패턴   : FVG (Fair Value Gap)\n"
      "%s\n"
      "구간   : %s ~ %s\n"
      "%s\n"
      "감지 근거 (3캔들):\n"
      "%s\n"
      "%s  ← 갭 캔들\n"
      "%s\n"
      "%s",
      sym, tfShort, dir,
      _Sep(),
      kst1, tfLabel,
      _Sep(),
      _PriceFmt(item.bot), _PriceFmt(item.top),
      _Sep(),
      r1line, r2line, r3line,
      reason
   );

   if(InpAltPopup)  Alert(msg);
   if(InpAltMobile) SendNotification(msg);
}

//====================================================================
//  IFVG 알림
//  근거: 원본 FVG 3캔들 (tOriginBar 기준) + 무력화봉 (tMitigatedBar)
//====================================================================
void _SendIFVGAlert(IFVGItem &item, ENUM_TIMEFRAMES tf)
{
   string sym     = _Symbol;
   string dir     = item.isBull ? "🔵 상승" : "🔴 하락";
   string tfLabel = _TFLabel(tf);
   string tfShort = _AlertTFShort(tf);
   int    sec     = PeriodSeconds(tf);

   // tOriginBar = 원본 FVG 가운데봉(2봉) 시간
   datetime t1Fvg = item.tOriginBar - sec;
   datetime t2Fvg = item.tOriginBar;
   datetime t3Fvg = item.tOriginBar + sec;

   MqlRates RF1, RF2, RF3, Rinv;
   bool okF1  = _LoadBar(sym, tf, t1Fvg,              RF1);
   bool okF2  = _LoadBar(sym, tf, t2Fvg,              RF2);
   bool okF3  = _LoadBar(sym, tf, t3Fvg,              RF3);
   bool okInv = _LoadBar(sym, tf, item.tMitigatedBar, Rinv);

   string kstFVG1 = _TimeKST(t1Fvg);
   string kstFVG2 = _TimeKST(t2Fvg);
   string kstFVG3 = _TimeKST(t3Fvg);
   string kstInv  = _TimeKST(item.tMitigatedBar);

   string rf1line  = okF1  ? _OHLCLine("원본1봉 "+kstFVG1, RF1)  : "  [원본1봉] 데이터 없음";
   string rf2line  = okF2  ? _OHLCLine("원본2봉 "+kstFVG2, RF2)  : "  [원본2봉] 데이터 없음";
   string rf3line  = okF3  ? _OHLCLine("원본3봉 "+kstFVG3, RF3)  : "  [원본3봉] 데이터 없음";
   string rinvline = okInv ? _OHLCLine("무력화봉 "+kstInv,  Rinv) : "  [무력화봉] 데이터 없음";

   // item.isBull = IFVG 방향 (원본 FVG 의 반대)
   string invReason = !item.isBull
      ? StringFormat("  무력화봉 종가(%s) → 하단(%s) 하향 돌파\n  원본 상승FVG → iFVG(저항) 전환",
           okInv ? _PriceFmt(Rinv.close) : "N/A", _PriceFmt(item.bot))
      : StringFormat("  무력화봉 종가(%s) → 상단(%s) 상향 돌파\n  원본 하락FVG → iFVG(지지) 전환",
           okInv ? _PriceFmt(Rinv.close) : "N/A", _PriceFmt(item.top));

   string msg = StringFormat(
      "[%s %s] ✅ iFVG 확정 %s\n"
      "%s\n"
      "KST    : %s\n"
      "TF     : %s\n"
      "패턴   : iFVG (Inverse Fair Value Gap)\n"
      "%s\n"
      "구간   : %s ~ %s\n"
      "%s\n"
      "감지 근거:\n"
      "  [원본 FVG 3캔들]\n"
      "%s\n"
      "%s  ← 원본 갭 캔들\n"
      "%s\n"
      "  원본 FVG 구간: %s ~ %s\n"
      "%s\n"
      "  [무력화봉]\n"
      "%s\n"
      "%s",
      sym, tfShort, dir,
      _Sep(),
      kstInv, tfLabel,
      _Sep(),
      _PriceFmt(item.bot), _PriceFmt(item.top),
      _Sep(),
      rf1line, rf2line, rf3line,
      _PriceFmt(item.bot), _PriceFmt(item.top),
      _Sep(),
      rinvline, invReason
   );

   if(InpAltPopup)  Alert(msg);
   if(InpAltMobile) SendNotification(msg);
}

//====================================================================
//  CISD 알림
//  근거: 돌파봉(tBar) + swingLevel
//====================================================================
void _SendCISDAlert(CISDItem &item, ENUM_TIMEFRAMES tf)
{
   string sym     = _Symbol;
   string dir     = item.isBull ? "🔵 상승" : "🔴 하락";
   string tfLabel = _TFLabel(tf);
   string tfShort = _AlertTFShort(tf);

   MqlRates Rbreak;
   bool okBreak = _LoadBar(sym, tf, item.tBar, Rbreak);

   string kstBreak   = _TimeKST(item.tBar);
   string rbreakline = okBreak
      ? _OHLCLine("돌파봉 "+kstBreak, Rbreak)
      : "  [돌파봉] 데이터 없음";

   string breakReason = item.isBull
      ? StringFormat("  돌파봉 종가(%s) → 스윙저점(%s) 상향 돌파\n  → 하락 공급 → 상승 수요 전환",
           okBreak ? _PriceFmt(Rbreak.close) : "N/A",
           _PriceFmt(item.swingLevel))
      : StringFormat("  돌파봉 종가(%s) → 스윙고점(%s) 하향 돌파\n  → 상승 수요 → 하락 공급 전환",
           okBreak ? _PriceFmt(Rbreak.close) : "N/A",
           _PriceFmt(item.swingLevel));

   string msg = StringFormat(
      "[%s %s] ✅ CISD 확정 %s\n"
      "%s\n"
      "KST    : %s\n"
      "TF     : %s\n"
      "패턴   : CISD (Change In State of Delivery)\n"
      "%s\n"
      "레벨   : %s\n"
      "기준   : %s\n"
      "%s\n"
      "감지 근거:\n"
      "%s\n"
      "%s",
      
      _Sep(),
      kstBreak, tfLabel,
      _Sep(),
      _PriceFmt(item.swingLevel),
      item.isBull ? "스윙 저점 상향 돌파" : "스윙 고점 하향 돌파",
      _Sep(),
      rbreakline, breakReason
   );

   if(InpAltPopup)  Alert(msg);
   if(InpAltMobile) SendNotification(msg);
}

//====================================================================
//  패턴별 알림 체크 – 확정봉(index 1) 기준
//====================================================================
void _CheckFVG(FVGItem &items[], int n, ENUM_TIMEFRAMES tf)
{
   if(n == 0) return;
   _DetectBrokerOffset();

   datetime refBar = iTime(_Symbol, tf, 1);
   if(refBar == 0) return;
   if(g_lastAlertBar[0] == refBar) return;

   FVGItem item = items[n-1];
   if(item.tBar != refBar) return;

   g_lastAlertBar[0] = refBar;
   _SendFVGAlert(item, tf);
}

void _CheckIFVG(IFVGItem &items[], int n, ENUM_TIMEFRAMES tf)
{
   if(n == 0) return;
   _DetectBrokerOffset();

   datetime refBar = iTime(_Symbol, tf, 1);
   if(refBar == 0) return;
   if(g_lastAlertBar[1] == refBar) return;

   IFVGItem item = items[n-1];
   if(item.tMitigatedBar != refBar) return;

   g_lastAlertBar[1] = refBar;
   _SendIFVGAlert(item, tf);
}

void _CheckCISD(CISDItem &items[], int n, ENUM_TIMEFRAMES tf)
{
   if(n == 0) return;
   _DetectBrokerOffset();

   datetime refBar = iTime(_Symbol, tf, 1);
   if(refBar == 0) return;
   if(g_lastAlertBar[2] == refBar) return;

   CISDItem item = items[n-1];
   if(item.tBar != refBar) return;

   g_lastAlertBar[2] = refBar;
   _SendCISDAlert(item, tf);
}

//====================================================================
//  메인 알림 진입점
//  SRangeICT.mq5 호출: SRI_CheckAlerts(fvgs, ifvgs, cisds, isRange, rStart, rEnd)
//====================================================================
void SRI_CheckAlerts(
   FVGItem  &fvgArr[],
   IFVGItem &ifvgArr[],
   CISDItem &cisdArr[],
   bool      isRange,
   datetime  rStart,
   datetime  rEnd)
{
   if(!InpAltPopup && !InpAltMobile) return;
   if(InpAltRangeOnly && !isRange)   return;

   if(InpAltFVG)  _CheckFVG (fvgArr,  ArraySize(fvgArr),  InpScanTF);
   if(InpAltIFVG) _CheckIFVG(ifvgArr, ArraySize(ifvgArr), InpScanTF);
   if(InpAltCISD) _CheckCISD(cisdArr, ArraySize(cisdArr), InpScanTF);
}

#endif // SRI_ALERT_MQH
