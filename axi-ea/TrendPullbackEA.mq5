//+------------------------------------------------------------------+
//|                                              TrendPullbackEA.mq5 |
//|  Suivi de tendance : entrée sur repli vers l'EMA, stop basé ATR,  |
//|  taille de position calculée sur un % de risque du compte.        |
//|  A TESTER EN STRATEGY TESTER PUIS EN DEMO AVANT TOUT USAGE REEL.  |
//+------------------------------------------------------------------+
#property copyright "Usage personnel"
#property version   "1.00"
#property description "Trend + pullback EMA, SL ATR, risque fixe en %, limites journalieres."

#include <Trade\Trade.mqh>

//--- Risque
input group "Risque"
input double InpRiskPercent      = 1.0;   // Risque par trade (% du solde)
input double InpRewardRisk       = 2.0;   // Ratio gain/risque (TP = SL x ratio)
input double InpMaxDailyLossPct  = 3.0;   // Perte max par jour (% du solde) -> arret du jour
input int    InpMaxTradesPerDay  = 2;     // Trades max par jour et par symbole
input double InpMinLotTolerance  = 1.5;   // Si lot min > risque x ce facteur -> pas de trade

//--- Strategie
input group "Strategie"
input ENUM_TIMEFRAMES InpSignalTF    = PERIOD_H1; // Unite de temps des signaux
input ENUM_TIMEFRAMES InpTrendTF     = PERIOD_H4; // Unite de temps du filtre de tendance
input int    InpTrendFastEMA = 50;                // EMA rapide (tendance)
input int    InpTrendSlowEMA = 200;               // EMA lente (tendance)
input int    InpPullbackEMA  = 20;                // EMA de repli (signal)
input int    InpRSIPeriod    = 14;                // RSI (confirmation)
input int    InpATRPeriod    = 14;                // ATR (stop loss)
input double InpATRMultSL    = 1.5;               // Stop loss = ATR x ce multiplicateur

//--- Filtres
input group "Filtres"
input int    InpStartHour         = 8;     // Heure de debut (heure serveur)
input int    InpEndHour           = 20;    // Heure de fin (heure serveur)
input int    InpMaxSpreadPoints   = 30;    // Spread max (points)
input bool   InpFridayCutoff      = true;  // Pas de nouveau trade le vendredi apres l'heure limite
input int    InpFridayCutoffHour  = 16;    // Heure limite du vendredi (heure serveur)

//--- Gestion
input group "Gestion"
input bool   InpUseBreakeven  = true;      // Stop au prix d'entree apres X R de gain
input double InpBreakevenAtR  = 1.0;       // Declenchement du break-even (en R)
input ulong  InpMagic         = 20261128;  // Numero magique
input string InpComment       = "TrendPullbackEA";

CTrade trade;
int hTrendFast = INVALID_HANDLE;
int hTrendSlow = INVALID_HANDLE;
int hPullEMA   = INVALID_HANDLE;
int hRSI       = INVALID_HANDLE;
int hATR       = INVALID_HANDLE;

//+------------------------------------------------------------------+
int OnInit()
{
   if(InpRiskPercent <= 0 || InpRiskPercent > 5)
   {
      Print("InpRiskPercent doit etre entre 0 et 5 %.");
      return INIT_PARAMETERS_INCORRECT;
   }
   if(InpRewardRisk <= 0 || InpATRMultSL <= 0 || InpStartHour >= InpEndHour)
   {
      Print("Parametres invalides.");
      return INIT_PARAMETERS_INCORRECT;
   }

   hTrendFast = iMA(_Symbol, InpTrendTF, InpTrendFastEMA, 0, MODE_EMA, PRICE_CLOSE);
   hTrendSlow = iMA(_Symbol, InpTrendTF, InpTrendSlowEMA, 0, MODE_EMA, PRICE_CLOSE);
   hPullEMA   = iMA(_Symbol, InpSignalTF, InpPullbackEMA, 0, MODE_EMA, PRICE_CLOSE);
   hRSI       = iRSI(_Symbol, InpSignalTF, InpRSIPeriod, PRICE_CLOSE);
   hATR       = iATR(_Symbol, InpSignalTF, InpATRPeriod);

   if(hTrendFast == INVALID_HANDLE || hTrendSlow == INVALID_HANDLE ||
      hPullEMA == INVALID_HANDLE || hRSI == INVALID_HANDLE || hATR == INVALID_HANDLE)
   {
      Print("Erreur de creation des indicateurs : ", GetLastError());
      return INIT_FAILED;
   }

   trade.SetExpertMagicNumber(InpMagic);
   trade.SetDeviationInPoints(10);
   trade.SetTypeFillingBySymbol(_Symbol);
   return INIT_SUCCEEDED;
}

//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   IndicatorRelease(hTrendFast);
   IndicatorRelease(hTrendSlow);
   IndicatorRelease(hPullEMA);
   IndicatorRelease(hRSI);
   IndicatorRelease(hATR);
}

//+------------------------------------------------------------------+
void OnTick()
{
   if(InpUseBreakeven)
      ManageBreakeven();

   if(!IsNewBar())
      return;

   if(HasOpenPosition())
      return;

   int    tradesToday = 0;
   double pnlToday    = 0.0;
   GetTodayStats(tradesToday, pnlToday);

   double balance = AccountInfoDouble(ACCOUNT_BALANCE);
   if(pnlToday <= -balance * InpMaxDailyLossPct / 100.0)
   {
      Print("Perte journaliere max atteinte (", DoubleToString(pnlToday, 2), "). Plus de trade aujourd'hui.");
      return;
   }
   if(tradesToday >= InpMaxTradesPerDay)
      return;

   if(!TimeFilterOk())
      return;

   if(SymbolInfoInteger(_Symbol, SYMBOL_SPREAD) > InpMaxSpreadPoints)
      return;

   CheckForEntry();
}

//+------------------------------------------------------------------+
bool IsNewBar()
{
   static datetime lastBar = 0;
   datetime t = iTime(_Symbol, InpSignalTF, 0);
   if(t == 0 || t == lastBar)
      return false;
   lastBar = t;
   return true;
}

//+------------------------------------------------------------------+
bool TimeFilterOk()
{
   MqlDateTime dt;
   TimeToStruct(TimeCurrent(), dt);
   if(dt.hour < InpStartHour || dt.hour >= InpEndHour)
      return false;
   if(InpFridayCutoff && dt.day_of_week == 5 && dt.hour >= InpFridayCutoffHour)
      return false;
   return true;
}

//+------------------------------------------------------------------+
bool GetBuffer(int handle, double &buf[], int count)
{
   ArraySetAsSeries(buf, true);
   return CopyBuffer(handle, 0, 0, count, buf) == count;
}

//+------------------------------------------------------------------+
void CheckForEntry()
{
   double fast[], slow[], ema[], rsi[], atr[];
   if(!GetBuffer(hTrendFast, fast, 3) || !GetBuffer(hTrendSlow, slow, 3) ||
      !GetBuffer(hPullEMA, ema, 3) || !GetBuffer(hRSI, rsi, 3) || !GetBuffer(hATR, atr, 3))
      return;

   MqlRates r[];
   ArraySetAsSeries(r, true);
   if(CopyRates(_Symbol, InpSignalTF, 0, 3, r) != 3)
      return;

   // Index 1 = derniere bougie cloturee
   bool trendUp   = fast[1] > slow[1];
   bool trendDown = fast[1] < slow[1];

   bool longSignal  = trendUp &&
                      r[1].low <= ema[1] && r[1].close > ema[1] &&
                      r[1].close > r[1].open && rsi[1] > 50.0;

   bool shortSignal = trendDown &&
                      r[1].high >= ema[1] && r[1].close < ema[1] &&
                      r[1].close < r[1].open && rsi[1] < 50.0;

   if(!longSignal && !shortSignal)
      return;

   double slDist  = atr[1] * InpATRMultSL;
   double minStop = (double)SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL) * _Point;
   if(slDist <= minStop)
      return;

   double lots = CalcLots(slDist);
   if(lots <= 0)
      return;

   int digits = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);

   if(longSignal)
   {
      double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
      double sl  = NormalizeDouble(ask - slDist, digits);
      double tp  = NormalizeDouble(ask + slDist * InpRewardRisk, digits);
      if(!trade.Buy(lots, _Symbol, 0.0, sl, tp, InpComment))
         Print("Echec achat : ", trade.ResultRetcode(), " ", trade.ResultRetcodeDescription());
   }
   else
   {
      double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
      double sl  = NormalizeDouble(bid + slDist, digits);
      double tp  = NormalizeDouble(bid - slDist * InpRewardRisk, digits);
      if(!trade.Sell(lots, _Symbol, 0.0, sl, tp, InpComment))
         Print("Echec vente : ", trade.ResultRetcode(), " ", trade.ResultRetcodeDescription());
   }
}

//+------------------------------------------------------------------+
//| Taille de position pour risquer InpRiskPercent du solde           |
//+------------------------------------------------------------------+
double CalcLots(double slDist)
{
   double tickSize  = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   double tickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE_LOSS);
   if(tickValue <= 0)
      tickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
   if(tickSize <= 0 || tickValue <= 0)
      return 0.0;

   double riskMoney  = AccountInfoDouble(ACCOUNT_BALANCE) * InpRiskPercent / 100.0;
   double lossPerLot = slDist / tickSize * tickValue;
   if(lossPerLot <= 0)
      return 0.0;

   double minLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double maxLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
   double step   = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);

   double lots = MathFloor((riskMoney / lossPerLot) / step) * step;

   if(lots < minLot)
   {
      // Le lot minimum depasse le risque voulu : on ne trade que si l'ecart reste tolerable
      if(minLot * lossPerLot > riskMoney * InpMinLotTolerance)
      {
         Print("Stop trop large pour le capital (risque au lot min : ",
               DoubleToString(minLot * lossPerLot, 2), "). Trade ignore.");
         return 0.0;
      }
      lots = minLot;
   }
   lots = MathMin(lots, maxLot);

   int volDigits = (int)MathMax(0, MathCeil(-MathLog10(step)));
   return NormalizeDouble(lots, volDigits);
}

//+------------------------------------------------------------------+
bool HasOpenPosition()
{
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0)
         continue;
      if(PositionGetString(POSITION_SYMBOL) == _Symbol &&
         (ulong)PositionGetInteger(POSITION_MAGIC) == InpMagic)
         return true;
   }
   return false;
}

//+------------------------------------------------------------------+
//| Trades ouverts aujourd'hui (ce symbole) et P&L du jour (tous les  |
//| symboles de cet EA, positions flottantes incluses)                |
//+------------------------------------------------------------------+
void GetTodayStats(int &tradesToday, double &pnlToday)
{
   tradesToday = 0;
   pnlToday    = 0.0;

   datetime dayStart = iTime(_Symbol, PERIOD_D1, 0);
   if(!HistorySelect(dayStart, TimeCurrent() + 60))
      return;

   int total = HistoryDealsTotal();
   for(int i = 0; i < total; i++)
   {
      ulong deal = HistoryDealGetTicket(i);
      if(deal == 0)
         continue;
      if((ulong)HistoryDealGetInteger(deal, DEAL_MAGIC) != InpMagic)
         continue;

      long entry = HistoryDealGetInteger(deal, DEAL_ENTRY);
      if(entry == DEAL_ENTRY_IN && HistoryDealGetString(deal, DEAL_SYMBOL) == _Symbol)
         tradesToday++;
      if(entry == DEAL_ENTRY_OUT || entry == DEAL_ENTRY_INOUT || entry == DEAL_ENTRY_OUT_BY)
         pnlToday += HistoryDealGetDouble(deal, DEAL_PROFIT) +
                     HistoryDealGetDouble(deal, DEAL_SWAP) +
                     HistoryDealGetDouble(deal, DEAL_COMMISSION);
   }

   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0)
         continue;
      if((ulong)PositionGetInteger(POSITION_MAGIC) == InpMagic)
         pnlToday += PositionGetDouble(POSITION_PROFIT) + PositionGetDouble(POSITION_SWAP);
   }
}

//+------------------------------------------------------------------+
//| Remonte le stop au prix d'entree quand le gain atteint X R        |
//+------------------------------------------------------------------+
void ManageBreakeven()
{
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0)
         continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol ||
         (ulong)PositionGetInteger(POSITION_MAGIC) != InpMagic)
         continue;

      double open = PositionGetDouble(POSITION_PRICE_OPEN);
      double sl   = PositionGetDouble(POSITION_SL);
      double tp   = PositionGetDouble(POSITION_TP);
      if(tp == 0.0)
         continue;

      // Le TP n'est jamais modifie : il sert a retrouver le risque initial (1 R)
      double riskDist = MathAbs(tp - open) / InpRewardRisk;
      double trigger  = riskDist * InpBreakevenAtR;
      double minStop  = (double)SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL) * _Point;
      long   type     = PositionGetInteger(POSITION_TYPE);

      if(type == POSITION_TYPE_BUY)
      {
         double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
         if(bid - open >= trigger && sl < open && bid - open > minStop)
            trade.PositionModify(ticket, open, tp);
      }
      else if(type == POSITION_TYPE_SELL)
      {
         double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
         if(open - ask >= trigger && (sl > open || sl == 0.0) && open - ask > minStop)
            trade.PositionModify(ticket, open, tp);
      }
   }
}
//+------------------------------------------------------------------+
