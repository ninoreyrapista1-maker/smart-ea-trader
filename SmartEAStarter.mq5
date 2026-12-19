//+------------------------------------------------------------------+
//| SmartEAStarter.mq5                                               |
//| Educational starter EA. Demo-test before any live use.           |
//+------------------------------------------------------------------+
#property strict
#property version   "1.01"
#property description "Multi-symbol EMA crossover EA starter with risk controls."

#include <Trade/Trade.mqh>
CTrade trade;

enum LOT_MODE { LOT_MANUAL=0, LOT_RISK_PERCENT=1 };
input string          InpSymbols = "EURUSD,GBPUSD,USDJPY,AUDUSD,NZDUSD,USDCAD,USDCHF";
input ENUM_TIMEFRAMES InpTimeframe = PERIOD_M15;
input int             InpFastEMA = 9;
input int             InpSlowEMA = 21;
input LOT_MODE        InpLotMode = LOT_MANUAL;
input double          InpManualLots = 0.01;
input double          InpRiskPercent = 1.0;
input double          InpStopLossPoints = 500;
input double          InpTakeProfitPoints = 1000;
input int             InpMaxPositionsPerSymbol = 1;
input double          InpMaxDailyLossPercent = 3.0;
input ulong           InpMagic = 26121901;
input int             InpDeviationPoints = 20;

string symbols[];
int fastHandles[], slowHandles[];
datetime lastBar[];

int OnInit()
{
   int n=StringSplit(InpSymbols,',',symbols);
   if(n<=0) return INIT_FAILED;
   ArrayResize(fastHandles,n); ArrayResize(slowHandles,n); ArrayResize(lastBar,n);
   for(int i=0;i<n;i++)
   {
      StringTrimLeft(symbols[i]); StringTrimRight(symbols[i]);
      if(!SymbolSelect(symbols[i],true))
         Print("Could not select symbol: ",symbols[i]," (check broker symbol suffix)");
      fastHandles[i]=iMA(symbols[i],InpTimeframe,InpFastEMA,0,MODE_EMA,PRICE_CLOSE);
      slowHandles[i]=iMA(symbols[i],InpTimeframe,InpSlowEMA,0,MODE_EMA,PRICE_CLOSE);
      lastBar[i]=0;
      if(fastHandles[i]==INVALID_HANDLE || slowHandles[i]==INVALID_HANDLE)
         Print("Indicator handle unavailable for ",symbols[i]);
   }
   trade.SetExpertMagicNumber(InpMagic);
   trade.SetDeviationInPoints(InpDeviationPoints);
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   for(int i=0;i<ArraySize(symbols);i++)
   { if(fastHandles[i]!=INVALID_HANDLE) IndicatorRelease(fastHandles[i]);
     if(slowHandles[i]!=INVALID_HANDLE) IndicatorRelease(slowHandles[i]); }
}

void OnTick()
{
   if(DailyLossLimitReached()) return;
   for(int i=0;i<ArraySize(symbols);i++) CheckSymbol(i);
}

bool DailyLossLimitReached()
{
   if(InpMaxDailyLossPercent<=0) return false;
   datetime now=TimeCurrent();
   MqlDateTime dt; TimeToStruct(now,dt); dt.hour=0; dt.min=0; dt.sec=0;
   datetime dayStart=StructToTime(dt);
   if(!HistorySelect(dayStart,now)) return false;
   double closedPnl=0;
   for(int i=0;i<HistoryDealsTotal();i++)
   {
      ulong ticket=HistoryDealGetTicket(i);
      if(ticket==0) continue;
      if((ulong)HistoryDealGetInteger(ticket,DEAL_MAGIC)!=InpMagic) continue;
      closedPnl += HistoryDealGetDouble(ticket,DEAL_PROFIT)
                 + HistoryDealGetDouble(ticket,DEAL_SWAP)
                 + HistoryDealGetDouble(ticket,DEAL_COMMISSION);
   }
   double base=AccountInfoDouble(ACCOUNT_BALANCE)-closedPnl;
   if(base<=0) return false;
   return (closedPnl <= -(base*InpMaxDailyLossPercent/100.0));
}

void CheckSymbol(const int idx)
{
   string sym=symbols[idx];
   if(fastHandles[idx]==INVALID_HANDLE || slowHandles[idx]==INVALID_HANDLE) return;
   MqlRates rates[3]; ArraySetAsSeries(rates,true);
   if(CopyRates(sym,InpTimeframe,0,3,rates)<3) return;
   if(rates[0].time==lastBar[idx]) return;
   lastBar[idx]=rates[0].time;

   double f[3],s[3]; ArraySetAsSeries(f,true); ArraySetAsSeries(s,true);
   if(CopyBuffer(fastHandles[idx],0,0,3,f)<3 || CopyBuffer(slowHandles[idx],0,0,3,s)<3) return;
   bool buy=(f[2]<=s[2] && f[1]>s[1]);
   bool sell=(f[2]>=s[2] && f[1]<s[1]);
   if(!buy && !sell) return;
   if(CountPositions(sym)>=InpMaxPositionsPerSymbol) return;

   double lots=CalculateLots(sym);
   if(lots<=0) { Print("Lot size invalid for ",sym); return; }
   MqlTick tick; if(!SymbolInfoTick(sym,tick)) return;
   double point=SymbolInfoDouble(sym,SYMBOL_POINT);
   int digits=(int)SymbolInfoInteger(sym,SYMBOL_DIGITS);
   double sl=0,tp=0,price=buy?tick.ask:tick.bid;
   if(InpStopLossPoints>0) sl=NormalizeDouble(buy?price-InpStopLossPoints*point:price+InpStopLossPoints*point,digits);
   if(InpTakeProfitPoints>0) tp=NormalizeDouble(buy?price+InpTakeProfitPoints*point:price-InpTakeProfitPoints*point,digits);

   bool ok=false;
   if(buy) ok=trade.Buy(lots,sym,0,sl,tp,"SmartEA EMA buy");
   if(sell) ok=trade.Sell(lots,sym,0,sl,tp,"SmartEA EMA sell");
   if(!ok) Print("Order failed ",sym," retcode=",trade.ResultRetcode()," ",trade.ResultRetcodeDescription());
}

int CountPositions(const string sym)
{
   int count=0;
   for(int i=0;i<PositionsTotal();i++)
   {
      ulong ticket=PositionGetTicket(i);
      if(ticket>0 && PositionGetString(POSITION_SYMBOL)==sym &&
         (ulong)PositionGetInteger(POSITION_MAGIC)==InpMagic) count++;
   }
   return count;
}

double CalculateLots(const string sym)
{
   double lots=InpManualLots;
   if(InpLotMode==LOT_RISK_PERCENT)
   {
      if(InpStopLossPoints<=0 || InpRiskPercent<=0) return 0;
      double riskMoney=AccountInfoDouble(ACCOUNT_EQUITY)*InpRiskPercent/100.0;
      double tickVal=SymbolInfoDouble(sym,SYMBOL_TRADE_TICK_VALUE);
      double tickSize=SymbolInfoDouble(sym,SYMBOL_TRADE_TICK_SIZE);
      double point=SymbolInfoDouble(sym,SYMBOL_POINT);
      if(tickVal<=0 || tickSize<=0 || point<=0) return 0;
      double lossPerLot=(InpStopLossPoints*point/tickSize)*tickVal;
      if(lossPerLot<=0) return 0;
      lots=riskMoney/lossPerLot;
   }
   double minLot=SymbolInfoDouble(sym,SYMBOL_VOLUME_MIN);
   double maxLot=SymbolInfoDouble(sym,SYMBOL_VOLUME_MAX);
   double step=SymbolInfoDouble(sym,SYMBOL_VOLUME_STEP);
   if(step<=0) return 0;
   lots=MathMax(minLot,MathMin(maxLot,lots));
   lots=MathFloor(lots/step)*step;
   int volDigits=(int)MathMax(0,MathRound(-MathLog10(step)));
   lots=NormalizeDouble(lots,volDigits);
   double margin=0;
   MqlTick tick; if(!SymbolInfoTick(sym,tick)) return 0;
   ENUM_ORDER_TYPE type=ORDER_TYPE_BUY;
   if(!OrderCalcMargin(type,sym,lots,tick.ask,margin)) return 0;
   if(margin>AccountInfoDouble(ACCOUNT_MARGIN_FREE)) return 0;
   return lots;
}
