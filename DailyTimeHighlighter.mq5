//+------------------------------------------------------------------+
//|                                          DailyTimeHighlighter.mq5 |
//| Highlights a configurable time period every day on the chart.    |
//| Attach to any chart, set start/end time, done.                   |
//+------------------------------------------------------------------+
#property copyright "Arena.ai"
#property link      ""
#property version   "1.00"
#property description "Highlights a daily time period (session) on the MT5 chart."
#property description "Set start/end time in inputs. Supports up to 3 sessions,"
#property description "weekday filter, overnight sessions, labels and vertical lines."
#property strict

#property indicator_chart_window
#property indicator_buffers 0
#property indicator_plots   0

//--- Session 1 (enabled by default: 08:00 - 17:00)
input bool   InpS1Enabled = true;                 // Session 1 enabled
input string InpS1Name    = "Session 1";          // Session 1 name (shown as label)
input string InpS1Start   = "08:00";              // Session 1 start time (HH:MM, server time)
input string InpS1End     = "17:00";              // Session 1 end time (HH:MM, server time)
input color  InpS1Color   = clrLightBlue;         // Session 1 color

//--- Session 2 (disabled by default - e.g. New York 13:00 - 22:00)
input bool   InpS2Enabled = false;                // Session 2 enabled
input string InpS2Name    = "Session 2";          // Session 2 name (shown as label)
input string InpS2Start   = "13:00";              // Session 2 start time (HH:MM, server time)
input string InpS2End     = "22:00";              // Session 2 end time (HH:MM, server time)
input color  InpS2Color   = clrLightYellow;       // Session 2 color

//--- Session 3 (disabled by default - e.g. Asian 00:00 - 08:00)
input bool   InpS3Enabled = false;                // Session 3 enabled
input string InpS3Name    = "Session 3";          // Session 3 name (shown as label)
input string InpS3Start   = "00:00";              // Session 3 start time (HH:MM, server time)
input string InpS3End     = "08:00";              // Session 3 end time (HH:MM, server time)
input color  InpS3Color   = clrLightPink;         // Session 3 color

//--- Display settings
input int            InpDaysBack          = 30;           // Days back to highlight
input int            InpDaysForward       = 3;            // Days forward to highlight (empty chart space)
input bool           InpHighlightTodayOnly = false;       // Highlight today only (ignore DaysBack/Forward)
input bool           InpShowBorder        = true;         // Show rectangle border
input ENUM_LINE_STYLE InpBorderStyle      = STYLE_SOLID;  // Border style
input int            InpBorderWidth       = 1;            // Border width (1-5)
input bool           InpShowLabel         = true;         // Show session name label on top of each block
input bool           InpDrawVerticalLines = false;        // Draw vertical lines at start/end
input color          InpLineColor         = clrGray;      // Vertical line color
input ENUM_LINE_STYLE InpLineStyle        = STYLE_DOT;    // Vertical line style
input bool           InpDeleteOnDeinit    = true;         // Delete highlights when indicator is removed

//--- Weekday filter (server time)
input bool InpMonday    = true;   // Monday
input bool InpTuesday   = true;   // Tuesday
input bool InpWednesday = true;   // Wednesday
input bool InpThursday  = true;   // Thursday
input bool InpFriday    = true;   // Friday
input bool InpSaturday  = false;  // Saturday
input bool InpSunday    = false;  // Sunday

//+------------------------------------------------------------------+
//| Helper: parse "HH:MM" -> hours, minutes                          |
//+------------------------------------------------------------------+
bool ParseTime(const string s, int &hours, int &minutes)
{
   string parts[];
   if(StringSplit(s, ':', parts) != 2)
      return false;
   hours  = (int)StringToInteger(parts[0]);
   minutes = (int)StringToInteger(parts[1]);
   if(hours < 0 || hours > 23 || minutes < 0 || minutes > 59)
      return false;
   return true;
}

//+------------------------------------------------------------------+
//| Helper: midnight (00:00) of the day containing t                 |
//+------------------------------------------------------------------+
datetime DayMidnight(const datetime t)
{
   MqlDateTime dt;
   TimeToStruct(t, dt);
   dt.hour = 0; dt.min = 0; dt.sec = 0;
   return StructToTime(dt);
}

//+------------------------------------------------------------------+
//| Helper: weekday filter                                           |
//+------------------------------------------------------------------+
bool IsDayEnabled(const int day_of_week)
{
   switch(day_of_week)
   {
      case 0: return InpSunday;
      case 1: return InpMonday;
      case 2: return InpTuesday;
      case 3: return InpWednesday;
      case 4: return InpThursday;
      case 5: return InpFriday;
      case 6: return InpSaturday;
   }
   return true;
}

//+------------------------------------------------------------------+
//| Delete all objects created by this indicator                     |
//+------------------------------------------------------------------+
void DeleteAllDTHObjects()
{
   int total = ObjectsTotal(0, -1, -1);
   for(int i = total - 1; i >= 0; i--)
   {
      string name = ObjectName(0, i, -1, -1);
      if(StringFind(name, "DTH_") == 0)
         ObjectDelete(0, name);
   }
}

//+------------------------------------------------------------------+
//| Draw (or update) one session rectangle for one day               |
//+------------------------------------------------------------------+
void DrawSession(const datetime dayStart,
                 const string   prefix,
                 const string   sessName,
                 const string   startStr,
                 const string   endStr,
                 const color    fillColor,
                 const double   priceMax,
                 const double   priceMin)
{
   int sh, sm, eh, em;
   if(!ParseTime(startStr, sh, sm)) return;
   if(!ParseTime(endStr,   eh, em)) return;

   datetime t1 = dayStart + sh * 3600 + sm * 60;
   datetime t2 = dayStart + eh * 3600 + em * 60;
   if(t2 <= t1)
      t2 += 86400; // overnight session (e.g. 22:00 - 02:00). start==end = 24h.

   string objName = prefix + "_" + IntegerToString((long)dayStart);

   //--- Rectangle (full chart height)
   if(ObjectFind(0, objName) < 0)
   {
      if(!ObjectCreate(0, objName, OBJ_RECTANGLE, 0, t1, priceMax, t2, priceMin))
         return;
   }
   ObjectSetInteger(0, objName, OBJPROP_TIME,  0, t1);
   ObjectSetInteger(0, objName, OBJPROP_TIME,  1, t2);
   ObjectSetDouble (0, objName, OBJPROP_PRICE, 0, priceMax);
   ObjectSetDouble (0, objName, OBJPROP_PRICE, 1, priceMin);
   ObjectSetInteger(0, objName, OBJPROP_COLOR, fillColor);
   ObjectSetInteger(0, objName, OBJPROP_BACK, true);        // behind candles
   ObjectSetInteger(0, objName, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, objName, OBJPROP_HIDDEN, true);
   ObjectSetInteger(0, objName, OBJPROP_ZORDER, 0);
   ObjectSetInteger(0, objName, OBJPROP_STYLE, InpBorderStyle);
   ObjectSetInteger(0, objName, OBJPROP_WIDTH, InpShowBorder ? InpBorderWidth : 0);

   //--- Label
   string labelName = objName + "_LBL";
   if(InpShowLabel)
   {
      if(ObjectFind(0, labelName) < 0)
         ObjectCreate(0, labelName, OBJ_TEXT, 0, t1, priceMax);
      ObjectSetInteger(0, labelName, OBJPROP_TIME,  0, t1);
      ObjectSetDouble (0, labelName, OBJPROP_PRICE, 0, priceMax);
      ObjectSetString (0, labelName, OBJPROP_TEXT, sessName + " " + startStr + "-" + endStr);
      ObjectSetInteger(0, labelName, OBJPROP_COLOR, fillColor);
      ObjectSetInteger(0, labelName, OBJPROP_BACK, true);
      ObjectSetInteger(0, labelName, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, labelName, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, labelName, OBJPROP_ANCHOR, ANCHOR_LEFT_UPPER);
      ObjectSetInteger(0, labelName, OBJPROP_FONTSIZE, 8);
   }
   else if(ObjectFind(0, labelName) >= 0)
      ObjectDelete(0, labelName);

   //--- Vertical lines
   string line1 = objName + "_L1";
   string line2 = objName + "_L2";
   if(InpDrawVerticalLines)
   {
      if(ObjectFind(0, line1) < 0)
         ObjectCreate(0, line1, OBJ_VLINE, 0, t1, 0);
      ObjectSetInteger(0, line1, OBJPROP_TIME, 0, t1);
      ObjectSetInteger(0, line1, OBJPROP_COLOR, InpLineColor);
      ObjectSetInteger(0, line1, OBJPROP_STYLE, InpLineStyle);
      ObjectSetInteger(0, line1, OBJPROP_WIDTH, 1);
      ObjectSetInteger(0, line1, OBJPROP_BACK, true);
      ObjectSetInteger(0, line1, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, line1, OBJPROP_HIDDEN, true);

      if(ObjectFind(0, line2) < 0)
         ObjectCreate(0, line2, OBJ_VLINE, 0, t2, 0);
      ObjectSetInteger(0, line2, OBJPROP_TIME, 0, t2);
      ObjectSetInteger(0, line2, OBJPROP_COLOR, InpLineColor);
      ObjectSetInteger(0, line2, OBJPROP_STYLE, InpLineStyle);
      ObjectSetInteger(0, line2, OBJPROP_WIDTH, 1);
      ObjectSetInteger(0, line2, OBJPROP_BACK, true);
      ObjectSetInteger(0, line2, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, line2, OBJPROP_HIDDEN, true);
   }
   else
   {
      if(ObjectFind(0, line1) >= 0) ObjectDelete(0, line1);
      if(ObjectFind(0, line2) >= 0) ObjectDelete(0, line2);
   }
}

//+------------------------------------------------------------------+
//| Custom indicator initialization                                  |
//+------------------------------------------------------------------+
int OnInit()
{
   int h, m;
   if(InpS1Enabled && (!ParseTime(InpS1Start, h, m) || !ParseTime(InpS1End, h, m)))
   {
      Print("DailyTimeHighlighter: Session 1 time format must be HH:MM (e.g. 08:00).");
      return INIT_PARAMETERS_INCORRECT;
   }
   if(InpS2Enabled && (!ParseTime(InpS2Start, h, m) || !ParseTime(InpS2End, h, m)))
   {
      Print("DailyTimeHighlighter: Session 2 time format must be HH:MM (e.g. 13:00).");
      return INIT_PARAMETERS_INCORRECT;
   }
   if(InpS3Enabled && (!ParseTime(InpS3Start, h, m) || !ParseTime(InpS3End, h, m)))
   {
      Print("DailyTimeHighlighter: Session 3 time format must be HH:MM (e.g. 00:00).");
      return INIT_PARAMETERS_INCORRECT;
   }
   if(InpDaysBack < 0)   InpDaysBack = 0;
   if(InpDaysBack > 365) InpDaysBack = 365;
   if(InpDaysForward < 0)   InpDaysForward = 0;
   if(InpDaysForward > 30)  InpDaysForward = 30;
   if(InpBorderWidth < 1) InpBorderWidth = 1;
   if(InpBorderWidth > 5) InpBorderWidth = 5;

   IndicatorSetString(INDICATOR_SHORTNAME, "Daily Time Highlighter");
   return INIT_SUCCEEDED;
}

//+------------------------------------------------------------------+
//| Custom indicator deinitialization                                |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   if(InpDeleteOnDeinit)
      DeleteAllDTHObjects();
   ChartRedraw();
}

//+------------------------------------------------------------------+
//| Main calculation                                                 |
//+------------------------------------------------------------------+
int OnCalculate(const int rates_total,
                const int prev_calculated,
                const datetime &time[],
                const double &open[],
                const double &high[],
                const double &low[],
                const double &close[],
                const long &tick_volume[],
                const long &volume[],
                const int &spread[])
{
   if(rates_total == 0)
      return 0;

   if(prev_calculated == 0)
      DeleteAllDTHObjects(); // full recalc -> start clean

   datetime lastTime = time[rates_total - 1];
   datetime todayMidnight = DayMidnight(lastTime);

   //--- Full-height range from the chart (fallback to last bar high/low)
   double priceMax = 0, priceMin = 0;
   ChartGetDouble(0, CHART_PRICE_MAX, 0, priceMax);
   ChartGetDouble(0, CHART_PRICE_MIN, 0, priceMin);
   if(priceMax == 0 || priceMin == 0)
   {
      priceMax = high[rates_total - 1];
      priceMin = low[rates_total - 1];
   }

   for(int offset = -InpDaysBack; offset <= InpDaysForward; offset++)
   {
      if(InpHighlightTodayOnly && offset != 0)
         continue;

      datetime dayStart = todayMidnight + offset * 86400;

      MqlDateTime dt;
      TimeToStruct(dayStart, dt);
      if(!IsDayEnabled(dt.day_of_week))
         continue;

      if(InpS1Enabled)
         DrawSession(dayStart, "DTH_S1", InpS1Name, InpS1Start, InpS1End, InpS1Color, priceMax, priceMin);
      if(InpS2Enabled)
         DrawSession(dayStart, "DTH_S2", InpS2Name, InpS2Start, InpS2End, InpS2Color, priceMax, priceMin);
      if(InpS3Enabled)
         DrawSession(dayStart, "DTH_S3", InpS3Name, InpS3Start, InpS3End, InpS3Color, priceMax, priceMin);
   }

   ChartRedraw();
   return rates_total;
}

//+------------------------------------------------------------------+
//| Keep rectangles full-height when scrolling / zooming             |
//+------------------------------------------------------------------+
void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
{
   if(id != CHARTEVENT_CHART_CHANGE)
      return;

   double priceMax = 0, priceMin = 0;
   ChartGetDouble(0, CHART_PRICE_MAX, 0, priceMax);
   ChartGetDouble(0, CHART_PRICE_MIN, 0, priceMin);
   if(priceMax == 0 || priceMin == 0)
      return;

   int total = ObjectsTotal(0, -1, -1);
   for(int i = 0; i < total; i++)
   {
      string name = ObjectName(0, i, -1, -1);
      if(StringFind(name, "DTH_") != 0)
         continue;
      if(StringFind(name, "_LBL") >= 0)
      {
         ObjectSetDouble(0, name, OBJPROP_PRICE, 0, priceMax);
      }
      else if(StringFind(name, "_L1") < 0 && StringFind(name, "_L2") < 0)
      {
         ObjectSetDouble(0, name, OBJPROP_PRICE, 0, priceMax);
         ObjectSetDouble(0, name, OBJPROP_PRICE, 1, priceMin);
      }
   }
   ChartRedraw();
}
//+------------------------------------------------------------------+
