//+------------------------------------------------------------------+
//|                      SRI_SetRange.mq5                            |
//|        SRangeICT 스캔 범위 수직선 생성 스크립트                   |
//|                                                                   |
//|  - 현재 차트 TF 기준으로 수직선 위치 계산                         |
//|  - M3 / M5 등 단기봉에서도 정확하게 동작                          |
//|  - 생성된 수직선을 드래그해서 범위 미세 조정 가능                 |
//|  - 실행 시 기존 SRI 관련 수직선을 정리하여 항상 2개만 유지        |
//|  ★ v1.22: 수직선 클릭/드래그 감도 개선                           |
//|    - BACK=false (캔들 앞에 배치)                                  |
//|    - WIDTH 기본값 3 (히트박스 확대)                               |
//|    - 라벨 객체 추가 (선 위에 텍스트 → 클릭 영역 보완)            |
//+------------------------------------------------------------------+
#property copyright   "SRangeICT"
#property version     "1.22"
#property description "SRangeICT 스캔 범위 수직선 생성 (현재 TF 기준)"
//#property script_show_inputs

#define SRI_VLINE_START       "H4PD_RangeStart"
#define SRI_VLINE_END         "H4PD_RangeEnd"
#define SRI_VLINE_START_LABEL "H4PD_RangeStart_Lbl"
#define SRI_VLINE_END_LABEL   "H4PD_RangeEnd_Lbl"

input group "===== 범위 설정 (현재 차트 TF 기준) ====="
input int   InpStartBarsAgo = 10;
input int   InpEndBarsAgo   = 0;

input group "===== 수직선 스타일 ====="
input color InpStartColor         = clrDodgerBlue;
input color InpEndColor           = clrMagenta;
input int   InpLineWidth          = 3;         // ★ 2→3 (히트박스 확대)
input ENUM_LINE_STYLE InpLineStyle = STYLE_DASH;

input group "===== 클릭 감도 보완 ====="
// 선 위에 라벨을 붙여서 클릭 영역을 넓힘
// 라벨 자체를 드래그하면 수직선도 같이 이동 (MT5 특성)
input bool  InpShowLabel     = true;    // 수직선 상단 라벨 표시
input int   InpLabelFontSize = 9;       // 라벨 폰트 크기

input group "===== 정리 옵션 ====="
input bool  InpCleanupOldNames = true;

//+------------------------------------------------------------------+
datetime GetBarTime(const int barsAgo)
{
   int bars = MathMax(barsAgo, 0);
   datetime arr[];
   ArraySetAsSeries(arr, true);
   if(CopyTime(_Symbol, PERIOD_CURRENT, bars, 1, arr) <= 0)
   {
      PrintFormat("[SRI_SetRange] CopyTime 실패. barsAgo=%d err=%d",
                  bars, GetLastError());
      return TimeCurrent();
   }
   return arr[0];
}

//+------------------------------------------------------------------+
int CleanupExistingVLines()
{
   int removed = 0;

   //--- 정확한 이름 삭제
   string exact[] = {
      SRI_VLINE_START,
      SRI_VLINE_END,
      SRI_VLINE_START_LABEL,
      SRI_VLINE_END_LABEL
   };
   for(int i = 0; i < ArraySize(exact); i++)
   {
      if(ObjectFind(0, exact[i]) >= 0)
         if(ObjectDelete(0, exact[i])) removed++;
   }

   //--- 유사 이름 OBJ_VLINE 정리
   if(InpCleanupOldNames)
   {
      int total = ObjectsTotal(0, -1, -1);
      for(int i = total - 1; i >= 0; i--)
      {
         string nm = ObjectName(0, i, -1, -1);
         if(nm == "") continue;
         if(ObjectGetInteger(0, nm, OBJPROP_TYPE) != OBJ_VLINE) continue;

         bool match = false;
         if(StringFind(nm, "SRI")         >= 0) match = true;
         if(StringFind(nm, "sri")         >= 0) match = true;
         if(StringFind(nm, "H4PD")        >= 0) match = true;
         if(StringFind(nm, "h4pd")        >= 0) match = true;
         if(StringFind(nm, "RangeStart")  >= 0) match = true;
         if(StringFind(nm, "RangeEnd")    >= 0) match = true;
         if(StringFind(nm, "Range_Start") >= 0) match = true;
         if(StringFind(nm, "Range_End")   >= 0) match = true;

         if(match)
            if(ObjectDelete(0, nm)) removed++;
      }
   }
   return removed;
}

//+------------------------------------------------------------------+
//| 수직선 생성                                                        |
//| ★ BACK = false → 캔들 앞에 배치 → 클릭 우선순위 확보            |
//+------------------------------------------------------------------+
void CreateVLine(const string   name,
                 const datetime t,
                 const color    clr,
                 const string   tooltip)
{
   if(!ObjectCreate(0, name, OBJ_VLINE, 0, t, 0))
   {
      PrintFormat("[SRI_SetRange] ObjectCreate 실패. name=%s err=%d",
                  name, GetLastError());
      return;
   }

   ObjectSetInteger(0, name, OBJPROP_COLOR,      clr);
   ObjectSetInteger(0, name, OBJPROP_STYLE,      InpLineStyle);
   ObjectSetInteger(0, name, OBJPROP_WIDTH,      InpLineWidth);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, true);
   ObjectSetInteger(0, name, OBJPROP_SELECTED,   true);
   ObjectSetInteger(0, name, OBJPROP_BACK,       false);  // ★ 캔들 앞에
   ObjectSetInteger(0, name, OBJPROP_HIDDEN,     false);
   ObjectSetString (0, name, OBJPROP_TOOLTIP,    tooltip);
   ObjectSetString (0, name, OBJPROP_TEXT,       tooltip);
}

//+------------------------------------------------------------------+
//| 수직선 상단 라벨 생성                                             |
//| ★ OBJ_TEXT는 수직선과 같은 시간 좌표에 배치                      |
//|   → 라벨 클릭으로 수직선 선택 보완                               |
//+------------------------------------------------------------------+
void CreateVLineLabel(const string   labelName,
                      const string   vlineName,
                      const datetime t,
                      const color    clr,
                      const string   txt)
{
   if(!InpShowLabel) return;

   //--- 차트 상단 가격 가져오기
   double pHi = ChartGetDouble(0, CHART_PRICE_MAX, 0);
   double pLo = ChartGetDouble(0, CHART_PRICE_MIN, 0);
   double pLabel = (pHi > pLo)
                   ? pHi - (pHi - pLo) * 0.01   // 상단 1% 아래
                   : SymbolInfoDouble(_Symbol, SYMBOL_BID);

   if(ObjectFind(0, labelName) >= 0)
      ObjectDelete(0, labelName);

   if(!ObjectCreate(0, labelName, OBJ_TEXT, 0, t, pLabel))
      return;

   ObjectSetString (0, labelName, OBJPROP_TEXT,       txt);
   ObjectSetInteger(0, labelName, OBJPROP_COLOR,      clr);
   ObjectSetString (0, labelName, OBJPROP_FONT,       "Trebuchet MS");
   ObjectSetInteger(0, labelName, OBJPROP_FONTSIZE,   InpLabelFontSize);
   ObjectSetInteger(0, labelName, OBJPROP_ANCHOR,     ANCHOR_LEFT_UPPER);
   ObjectSetInteger(0, labelName, OBJPROP_SELECTABLE, true);   // ★ 클릭 가능
   ObjectSetInteger(0, labelName, OBJPROP_SELECTED,   false);
   ObjectSetInteger(0, labelName, OBJPROP_BACK,       false);
   ObjectSetInteger(0, labelName, OBJPROP_HIDDEN,     false);
   ObjectSetString (0, labelName, OBJPROP_TOOLTIP,
                    txt + "  [선을 드래그하거나 라벨을 참고하세요]");
}

//+------------------------------------------------------------------+
int CountVLines()
{
   int cnt   = 0;
   int total = ObjectsTotal(0, -1, -1);
   for(int i = 0; i < total; i++)
   {
      string nm = ObjectName(0, i, -1, -1);
      if(nm == "") continue;
      if(ObjectGetInteger(0, nm, OBJPROP_TYPE) == OBJ_VLINE)
         cnt++;
   }
   return cnt;
}

//+------------------------------------------------------------------+
void OnStart()
{
   ENUM_TIMEFRAMES tf    = PERIOD_CURRENT;
   string          tfStr = EnumToString(tf);

   //--- ① 기존 정리
   int removed = CleanupExistingVLines();
   PrintFormat("[SRI_SetRange] 기존 수직선 %d개 정리됨", removed);

   //--- ② 시간 계산
   datetime tStart = GetBarTime(InpStartBarsAgo);
   datetime tEnd   = GetBarTime(InpEndBarsAgo);

   if(tStart > tEnd)
   {
      datetime tmp = tStart; tStart = tEnd; tEnd = tmp;
   }

   //--- ③ 수직선 생성
   CreateVLine(SRI_VLINE_START, tStart, InpStartColor,
               "SRI 범위 시작  [드래그로 조정]");
   CreateVLine(SRI_VLINE_END,   tEnd,   InpEndColor,
               "SRI 범위 종료  [드래그로 조정]");

   //--- ④ 라벨 생성 (클릭 감도 보완)
   CreateVLineLabel(SRI_VLINE_START_LABEL, SRI_VLINE_START,
                    tStart, InpStartColor,
                    "◀ START");
   CreateVLineLabel(SRI_VLINE_END_LABEL, SRI_VLINE_END,
                    tEnd, InpEndColor,
                    "END ▶");

   ChartRedraw(0);

   //--- ⑤ 결과 안내
   string startStr = TimeToString(tStart, TIME_DATE|TIME_MINUTES);
   string endStr   = TimeToString(tEnd,   TIME_DATE|TIME_MINUTES);
   int    barCount = InpStartBarsAgo - InpEndBarsAgo;
   int    vlineCnt = CountVLines();

   Comment(StringFormat(
      "SRI_SetRange v1.22\n"
      "차트 TF       : %s\n"
      "시작          : %s  (%d봉 전)\n"
      "종료          : %s  (%d봉 전)\n"
      "구간          : 약 %d봉\n"
      "정리된 수직선  : %d개\n"
      "현재 수직선 총 : %d개  (정상 = 2)\n"
      "\n"
      "📌 드래그 팁:\n"
      "  - 선이 잘 안 잡히면 상단 라벨(◀ START / END ▶) 근처를 클릭\n"
      "  - 선 색상 부분을 정확히 클릭 후 드래그\n"
      "  - 차트 줌인하면 더 잡기 쉬움\n"
      "\n"
      "※ InpCleanupOldNames=true 로 유사 수직선 자동 정리",
      tfStr,
      startStr, InpStartBarsAgo,
      endStr,   InpEndBarsAgo,
      barCount,
      removed,
      vlineCnt
   ));

   PrintFormat("[SRI_SetRange] 완료. TF=%s  start=%s  end=%s  bars=%d  vlines_total=%d",
               tfStr, startStr, endStr, barCount, vlineCnt);

   if(vlineCnt > 2)
      PrintFormat("[SRI_SetRange] ⚠ OBJ_VLINE %d개 감지 — 다른 인디케이터 수직선 존재 가능",
                  vlineCnt);
}
//+------------------------------------------------------------------+
