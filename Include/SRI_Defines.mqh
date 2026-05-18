//+------------------------------------------------------------------+
//|                         SRI_Defines.mqh                          |
//|              SRangeICT — 상수, enum, 공유 객체 이름 정의          |
//+------------------------------------------------------------------+
#ifndef SRI_DEFINES_MQH
#define SRI_DEFINES_MQH

//--- SetRange 수직선 이름
#define SRI_VLINE_START       "H4PD_RangeStart"
#define SRI_VLINE_END         "H4PD_RangeEnd"
#define SRI_VLINE_START_LABEL "H4PD_RangeStart_Lbl"
#define SRI_VLINE_END_LABEL   "H4PD_RangeEnd_Lbl"

//--- 차트 객체 접두사
#define SRI_PREFIX            "SRI_"

//--- 텍스트 라벨 앵커 방향
enum ENUM_SRI_ANCHOR
{
   SRI_ANCHOR_RT_UP  = 0,
   SRI_ANCHOR_RT_DN  = 1,
   SRI_ANCHOR_LT_UP  = 2,
   SRI_ANCHOR_LT_DN  = 3
};

//--- 패턴 타입
enum ENUM_SRI_PATTERN
{
   SRI_PAT_FVG_BULL  = 0,
   SRI_PAT_FVG_BEAR  = 1,
   SRI_PAT_IFVG_BULL = 2,
   SRI_PAT_IFVG_BEAR = 3,
   SRI_PAT_CISD_BULL = 4,
   SRI_PAT_CISD_BEAR = 5,
   SRI_PAT_COUNT     = 6
};

#endif // SRI_DEFINES_MQH
