//+------------------------------------------------------------------+
//|                         SRI_Defines.mqh                          |
//|              SRangeICT — 상수, enum, 공유 객체 이름 정의          |
//+------------------------------------------------------------------+
#ifndef SRI_DEFINES_MQH
#define SRI_DEFINES_MQH

//--- SetRange 수직선 이름 (H4PDArray_SetRange.mq5 와 공유)
#define SRI_VLINE_START   "H4PD_RangeStart"
#define SRI_VLINE_END     "H4PD_RangeEnd"

//--- 차트 객체 접두사
#define SRI_PREFIX        "SRI_"

//--- 텍스트 라벨 앵커 방향
enum ENUM_SRI_ANCHOR
{
   SRI_ANCHOR_RT_UP  = 0,  // Right-Upper
   SRI_ANCHOR_RT_DN  = 1,  // Right-Lower
   SRI_ANCHOR_LT_UP  = 2,  // Left-Upper
   SRI_ANCHOR_LT_DN  = 3   // Left-Lower
};

//--- 패턴 타입 (알람 중복 방지 배열 인덱스용)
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
