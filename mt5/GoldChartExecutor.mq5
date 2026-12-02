#property copyright "Gold Trading"
#property version   "4.04"
#property description "Chart Executor: reads listener signals, strategies 1-6, 8 and 9, breakeven, 50-pip guard, Friday close"

#include <Trade/Trade.mqh>

input bool   InpTrade1 = false; // Trade VIP SIGNALS ROOM
input double InpLot1   = 0.01;  // Lot VIP SIGNALS ROOM
input int    InpStrat1 = 1;     // Strategy VIP SIGNALS ROOM (1-9)
input long   InpChat1  = -1002001216034; // Chat id VIP SIGNALS ROOM
input int    InpMax1   = 0;     // Max open trades VIP SIGNALS ROOM (0 = unlimited)

input bool   InpTrade2 = false; // Trade Technical Pips
input double InpLot2   = 0.01;  // Lot Technical Pips
input int    InpStrat2 = 1;     // Strategy Technical Pips (1-9)
input long   InpChat2  = -1001569906975; // Chat id Technical Pips
input int    InpMax2   = 0;     // Max open trades Technical Pips (0 = unlimited)

input bool   InpTrade3 = false; // Trade profit__kings
input double InpLot3   = 0.01;  // Lot profit__kings
input int    InpStrat3 = 2;     // Strategy profit__kings (1-9)
input long   InpChat3  = -1002984909577; // Chat id profit__kings
input int    InpMax3   = 0;     // Max open trades profit__kings (0 = unlimited)

input bool   InpTrade4 = false; // Trade GOLD SNIPER
input double InpLot4   = 0.01;  // Lot GOLD SNIPER
input int    InpStrat4 = 3;     // Strategy GOLD SNIPER (1-9)
input long   InpChat4  = -1001754381715; // Chat id GOLD SNIPER
input int    InpMax4   = 0;     // Max open trades GOLD SNIPER (0 = unlimited)

input bool   InpTrade5 = false; // Trade Trade With Samder
input double InpLot5   = 0.01;  // Lot Trade With Samder
input int    InpStrat5 = 1;     // Strategy Trade With Samder (1-9)
input long   InpChat5  = -1002366136201; // Chat id Trade With Samder
input int    InpMax5   = 0;     // Max open trades Trade With Samder (0 = unlimited)

input bool   InpTrade6 = false; // Trade GOLD BULLET SIGNALS
input double InpLot6   = 0.01;  // Lot GOLD BULLET SIGNALS
input int    InpStrat6 = 1;     // Strategy GOLD BULLET SIGNALS (1-9)
input long   InpChat6  = -1003186082440; // Chat id GOLD BULLET SIGNALS
input int    InpMax6   = 0;     // Max open trades GOLD BULLET SIGNALS (0 = unlimited)

input bool   InpTrade7 = false; // Trade Alphabet Free
input double InpLot7   = 0.01;  // Lot Alphabet Free
input int    InpStrat7 = 6;     // Strategy Alphabet Free (1-9)
input long   InpChat7  = -1002192816520; // Chat id Alphabet Free
input int    InpMax7   = 0;     // Max open trades Alphabet Free (0 = unlimited)

input bool   InpTrade8 = false; // Trade Alphabet Feedback & Statistical
input double InpLot8   = 0.01;  // Lot Alphabet Feedback & Statistical
input int    InpStrat8 = 6;     // Strategy Alphabet Feedback & Statistical (1-9)
input long   InpChat8  = -1002288229309; // Chat id Alphabet Feedback & Statistical
input int    InpMax8   = 0;     // Max open trades Alphabet Feedback & Statistical (0 = unlimited)

input bool   InpTrade9 = false; // Trade Professional Traders Paid
input double InpLot9   = 0.01;  // Lot Professional Traders Paid
input int    InpStrat9 = 1;     // Strategy Professional Traders Paid (1-9)
input long   InpChat9  = -1001176502669; // Chat id Professional Traders Paid
input int    InpMax9   = 0;     // Max open trades Professional Traders Paid (0 = unlimited)

input bool   InpTrade10 = false; // Trade Trading Master
input double InpLot10   = 0.01;  // Lot Trading Master
input int    InpStrat10 = 1;     // Strategy Trading Master (1-9)
input long   InpChat10  = -1001343378575; // Chat id Trading Master
input int    InpMax10   = 0;     // Max open trades Trading Master (0 = unlimited)

input bool   InpDryRun            = true; // Dry run (log only, no orders)
input double InpPipSize           = 0.1;  // Pip size (XAUUSD = 0.1)
input int    InpSafetyPips        = 50;   // Emergency SL/TP distance (pips)
input int    InpSafetyDelaySec    = 5;    // Seconds before emergency SL/TP
input int    InpMaxSlPips         = 300;  // Max SL distance from entry (pips, 0 = no limit)
input bool   InpMaxSlSkip         = false; // Beyond max SL: true = skip signal, false = cap SL
input int    InpDuplicateHours    = 24;   // Same group + side + entry zone again within (hours) = not opened
input int    InpDuplicatePips     = 50;   // Entry zone counts as the same within (pips, 0 = exact)
input int    InpFridayCloseHour   = 23;   // Friday close hour (Israel time)
input int    InpFridayCloseMinute = 30;   // Friday close minute (Israel time)
input int    InpMaxSignalAgeSec   = 300;  // Ignore signals older than (seconds)
input int    InpPendingExpiryHours = 12;  // Delete unfilled pending orders after (hours, 0 = never)
input int    InpDeviation         = 30;   // Deviation (points)
input int    InpTimerMs           = 200;  // Timer ms

#define MAGIC_BASE 270100
#define SLOTS      10
#define MAX_LEGS   12
#define SIG_DIR    "gt_signals\\"
#define LEGACY_STATE_DIR    "gt_state\\"
#define LEGACY_COUNT_DIR    "gt_count\\"
#define LEGACY_UNFILLED_LOG "gt_journal\\unfilled.csv"
#define SIGNAL_KEEP_SEC 86400
#define JOURNAL_LOOKBACK_DAYS 40
#define JOURNAL_EVERY_SEC 60
#define STATE_GRACE_SEC 60

CTrade trade;

// Several terminals (demo and live) can run this EA on one machine and share Common\Files.
// Every terminal reads every signal; what it did with it, its counters, state, and journal
// live under its own account number.
string ACCOUNT;
string DONE_DIR;
string SKIP_DIR;
string STATE_DIR;
string COUNT_DIR;
string JOURNAL_DIR;
string UNFILLED_LOG;
string CLOSED_LOG;
string OPEN_LOG;

// One entry per signal that opened orders: needed to move SL to entry later.
string   sKey[];
int      sSide[];
double   sTrigger[];
double   sFirstTp[];
bool     sArmed[];
datetime sArmedAt[];
bool     sBe[];
int      sCount[];
datetime sCreated[];
ulong    sTickets[][MAX_LEGS];

datetime lastGuardLog = 0;
datetime lastWeekendLog = 0;
datetime lastExpireLog = 0;
datetime lastJournalSync = 0;
long     jDeals[];   // closing deals already in closed.csv, sorted

// ---------------------------------------------------------------- Inputs

bool SlotTrade(const int slot)
{
   switch(slot)
   {
      case 1: return InpTrade1;
      case 2: return InpTrade2;
      case 3: return InpTrade3;
      case 4: return InpTrade4;
      case 5: return InpTrade5;
      case 6: return InpTrade6;
      case 7: return InpTrade7;
      case 8: return InpTrade8;
      case 9: return InpTrade9;
      case 10: return InpTrade10;
   }
   return false;
}

double SlotLot(const int slot)
{
   switch(slot)
   {
      case 1: return InpLot1;
      case 2: return InpLot2;
      case 3: return InpLot3;
      case 4: return InpLot4;
      case 5: return InpLot5;
      case 6: return InpLot6;
      case 7: return InpLot7;
      case 8: return InpLot8;
      case 9: return InpLot9;
      case 10: return InpLot10;
   }
   return 0.0;
}

int SlotStrategy(const int slot)
{
   switch(slot)
   {
      case 1: return InpStrat1;
      case 2: return InpStrat2;
      case 3: return InpStrat3;
      case 4: return InpStrat4;
      case 5: return InpStrat5;
      case 6: return InpStrat6;
      case 7: return InpStrat7;
      case 8: return InpStrat8;
      case 9: return InpStrat9;
      case 10: return InpStrat10;
   }
   return 0;
}

long SlotChat(const int slot)
{
   switch(slot)
   {
      case 1: return InpChat1;
      case 2: return InpChat2;
      case 3: return InpChat3;
      case 4: return InpChat4;
      case 5: return InpChat5;
      case 6: return InpChat6;
      case 7: return InpChat7;
      case 8: return InpChat8;
      case 9: return InpChat9;
      case 10: return InpChat10;
   }
   return 0;
}

int SlotMax(const int slot)
{
   switch(slot)
   {
      case 1: return InpMax1;
      case 2: return InpMax2;
      case 3: return InpMax3;
      case 4: return InpMax4;
      case 5: return InpMax5;
      case 6: return InpMax6;
      case 7: return InpMax7;
      case 8: return InpMax8;
      case 9: return InpMax9;
      case 10: return InpMax10;
   }
   return 0;
}

int SlotForChat(const long chatId)
{
   for(int slot = 1; slot <= SLOTS; slot++)
      if(SlotChat(slot) == chatId)
         return slot;
   return 0;
}

int ClampStrategy(const int value)
{
   if(value < 1)
      return 1;
   if(value > 9)
      return 9;
   return value;
}

bool IsOurMagic(const long magic)
{
   return magic > MAGIC_BASE && magic <= MAGIC_BASE + SLOTS;
}

// ---------------------------------------------------------------- Israel time

datetime MakeDate(const int y, const int m, const int d)
{
   MqlDateTime t;
   ZeroMemory(t);
   t.year = y;
   t.mon  = m;
   t.day  = d;
   return StructToTime(t);
}

datetime LastSunday(const int y, const int m)
{
   int ny = (m == 12) ? y + 1 : y;
   int nm = (m == 12) ? 1 : m + 1;
   datetime last = MakeDate(ny, nm, 1) - 86400;
   MqlDateTime t;
   TimeToStruct(last, t);
   return last - t.day_of_week * 86400;
}

// Israel: UTC+3 from the Friday before the last Sunday of March 02:00
// until the last Sunday of October 02:00, otherwise UTC+2.
int IsraelOffsetHours(const datetime gmt)
{
   MqlDateTime t;
   TimeToStruct(gmt, t);
   datetime start = LastSunday(t.year, 3) - 2 * 86400;
   datetime end   = LastSunday(t.year, 10) - 3600;
   if(gmt >= start && gmt < end)
      return 3;
   return 2;
}

datetime IsraelNow()
{
   datetime gmt = TimeGMT();
   return gmt + IsraelOffsetHours(gmt) * 3600;
}

// From Friday close until Monday 00:00 Israel: no new trades, everything closed.
bool InWeekendBlock()
{
   MqlDateTime t;
   TimeToStruct(IsraelNow(), t);
   int minutes = t.hour * 60 + t.min;
   if(t.day_of_week == 5 && minutes >= InpFridayCloseHour * 60 + InpFridayCloseMinute)
      return true;
   return t.day_of_week == 6 || t.day_of_week == 0;
}

// ---------------------------------------------------------------- Lifecycle

int OnInit()
{
   trade.SetDeviationInPoints(InpDeviation);
   // Re-init also follows a change of account; start from that account's own files.
   ACCOUNT = "";
   while(ArraySize(sKey) > 0)
      RemoveState(0);
   ArrayResize(jDeals, 0);
   if(!EventSetMillisecondTimer(InpTimerMs))
      EventSetTimer(1);
   if(!SetupAccount())
      Print("GoldChartExecutor: waiting for the trading account to connect");
   return INIT_SUCCEEDED;
}

// Runs once the terminal knows its account number; until then the EA does nothing.
bool SetupAccount()
{
   if(ACCOUNT != "")
      return true;
   long login = AccountInfoInteger(ACCOUNT_LOGIN);
   if(login == 0)
      return false;
   ACCOUNT = IntegerToString(login);
   DONE_DIR     = "gt_signals\\done\\" + ACCOUNT + "\\";
   SKIP_DIR     = "gt_signals\\skipped\\" + ACCOUNT + "\\";
   STATE_DIR    = "gt_state\\" + ACCOUNT + "\\";
   COUNT_DIR    = "gt_count\\" + ACCOUNT + "\\";
   JOURNAL_DIR  = "gt_journal\\" + ACCOUNT + "\\";
   UNFILLED_LOG = JOURNAL_DIR + "unfilled.csv";
   CLOSED_LOG   = JOURNAL_DIR + "closed.csv";
   OPEN_LOG     = JOURNAL_DIR + "open.csv";
   FolderCreate("gt_signals", FILE_COMMON);
   FolderCreate("gt_signals\\done", FILE_COMMON);
   FolderCreate("gt_signals\\skipped", FILE_COMMON);
   FolderCreate("gt_signals\\done\\" + ACCOUNT, FILE_COMMON);
   FolderCreate("gt_signals\\skipped\\" + ACCOUNT, FILE_COMMON);
   FolderCreate("gt_state", FILE_COMMON);
   FolderCreate("gt_state\\" + ACCOUNT, FILE_COMMON);
   FolderCreate("gt_count", FILE_COMMON);
   FolderCreate("gt_count\\" + ACCOUNT, FILE_COMMON);
   FolderCreate("gt_journal", FILE_COMMON);
   FolderCreate("gt_journal\\" + ACCOUNT, FILE_COMMON);
   LoadStates(STATE_DIR, false);
   LoadStates(LEGACY_STATE_DIR, true);
   AdoptLegacyUnfilled();
   CancelPendingAtFirstTp(true);
   LoadJournaledDeals();
   SyncJournal();
   PrintFormat("GoldChartExecutor started: account=%s symbol=%s mode=%s tracked=%d",
               ACCOUNT, _Symbol, (InpDryRun ? "DRY RUN" : "LIVE"), ArraySize(sKey));
   ShowStatus();
   return true;
}

void OnDeinit(const int reason)
{
   EventKillTimer();
   Comment("");
}

void OnTick()
{
   if(ACCOUNT == "")
      return;
   CancelPendingAtFirstTp(false);
   ManageBreakeven();
}

void OnTimer()
{
   if(!SetupAccount())
      return;
   WeekendClose();
   ExpirePending();
   ProcessSignals();
   CancelPendingAtFirstTp(false);
   ManageBreakeven();
   SafetyGuard();
   CleanupStates();
   if(TimeCurrent() - lastJournalSync >= JOURNAL_EVERY_SEC)
      SyncJournal();
   ShowStatus();
}

// ---------------------------------------------------------------- Helpers

double NormalizeVolume(const string symbol, double volume)
{
   double vmin  = SymbolInfoDouble(symbol, SYMBOL_VOLUME_MIN);
   double vmax  = SymbolInfoDouble(symbol, SYMBOL_VOLUME_MAX);
   double vstep = SymbolInfoDouble(symbol, SYMBOL_VOLUME_STEP);
   if(vstep > 0.0)
      volume = MathFloor(volume / vstep + 0.0000001) * vstep;
   if(vmin > 0.0 && volume < vmin)
      volume = vmin;
   if(vmax > 0.0 && volume > vmax)
      volume = vmax;
   return NormalizeDouble(volume, 2);
}

// A stop can only sit on the losing side of the current price, beyond the broker minimum.
bool CanPlaceStop(const bool isBuy, const double stop)
{
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   double minDist = (double)SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL) * _Point;
   if(isBuy)
      return bid - stop > minDist;
   return stop - ask > minDist;
}

bool SelectPositionById(const ulong id)
{
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0)
         continue;
      if((ulong)PositionGetInteger(POSITION_IDENTIFIER) == id)
         return true;
   }
   return false;
}

void ClosePosition(const ulong ticket, const string reason)
{
   if(!PositionSelectByTicket(ticket))
   {
      PrintFormat("Ticket=%I64u already closed by the broker (TP or SL) — nothing to do", ticket);
      return;
   }
   if(trade.PositionClose(ticket, InpDeviation))
      PrintFormat("Closed ticket=%I64u (%s)", ticket, reason);
   else if(trade.ResultRetcode() == TRADE_RETCODE_POSITION_CLOSED)
      PrintFormat("Ticket=%I64u already closed by the broker (TP or SL) — nothing to do", ticket);
   else
      PrintFormat("Close FAILED ticket=%I64u (%s): %u %s", ticket, reason,
                  trade.ResultRetcode(), trade.ResultRetcodeDescription());
}

bool ReadLines(const string path, string &lines[])
{
   int h = FileOpen(path, FILE_READ|FILE_TXT|FILE_ANSI|FILE_COMMON);
   if(h == INVALID_HANDLE)
      return false;
   ArrayResize(lines, 0);
   while(!FileIsEnding(h))
   {
      string line = FileReadString(h);
      StringTrimLeft(line);
      StringTrimRight(line);
      if(StringLen(line) == 0)
         continue;
      int n = ArraySize(lines);
      ArrayResize(lines, n + 1);
      lines[n] = line;
   }
   FileClose(h);
   return true;
}

bool SplitKV(const string line, string &key, string &value)
{
   int pos = StringFind(line, "=");
   if(pos <= 0)
      return false;
   key = StringSubstr(line, 0, pos);
   value = StringSubstr(line, pos + 1);
   return true;
}

void WriteTextFile(const string name, const string body, const bool common)
{
   int flags = FILE_WRITE|FILE_TXT|FILE_ANSI;
   if(common)
      flags |= FILE_COMMON;
   int h = FileOpen(name, flags);
   if(h == INVALID_HANDLE)
      return;
   FileWriteString(h, body);
   FileClose(h);
}

// ---------------------------------------------------------------- Signal state

int StateIndex(const string key)
{
   for(int i = 0; i < ArraySize(sKey); i++)
      if(sKey[i] == key)
         return i;
   return -1;
}

int AddState(const string key, const int side, const double trigger, const bool be)
{
   int n = ArraySize(sKey);
   ArrayResize(sKey, n + 1);
   ArrayResize(sSide, n + 1);
   ArrayResize(sTrigger, n + 1);
   ArrayResize(sFirstTp, n + 1);
   ArrayResize(sArmed, n + 1);
   ArrayResize(sArmedAt, n + 1);
   ArrayResize(sBe, n + 1);
   ArrayResize(sCount, n + 1);
   ArrayResize(sCreated, n + 1);
   ArrayResize(sTickets, n + 1);
   sKey[n] = key;
   sSide[n] = side;
   sTrigger[n] = trigger;
   sFirstTp[n] = 0.0;
   sArmed[n] = false;
   sArmedAt[n] = 0;
   sBe[n] = be;
   sCount[n] = 0;
   sCreated[n] = TimeCurrent();
   for(int k = 0; k < MAX_LEGS; k++)
      sTickets[n][k] = 0;
   return n;
}

void AddTicket(const int i, const ulong ticket)
{
   if(sCount[i] >= MAX_LEGS)
      return;
   sTickets[i][sCount[i]] = ticket;
   sCount[i]++;
}

void RemoveState(const int i)
{
   int n = ArraySize(sKey);
   for(int j = i; j < n - 1; j++)
   {
      sKey[j] = sKey[j + 1];
      sSide[j] = sSide[j + 1];
      sTrigger[j] = sTrigger[j + 1];
      sFirstTp[j] = sFirstTp[j + 1];
      sArmed[j] = sArmed[j + 1];
      sArmedAt[j] = sArmedAt[j + 1];
      sBe[j] = sBe[j + 1];
      sCount[j] = sCount[j + 1];
      sCreated[j] = sCreated[j + 1];
      for(int k = 0; k < MAX_LEGS; k++)
         sTickets[j][k] = sTickets[j + 1][k];
   }
   ArrayResize(sKey, n - 1);
   ArrayResize(sSide, n - 1);
   ArrayResize(sTrigger, n - 1);
   ArrayResize(sFirstTp, n - 1);
   ArrayResize(sArmed, n - 1);
   ArrayResize(sArmedAt, n - 1);
   ArrayResize(sBe, n - 1);
   ArrayResize(sCount, n - 1);
   ArrayResize(sCreated, n - 1);
   ArrayResize(sTickets, n - 1);
}

// Saved to disk so changing Inputs (which restarts the EA) keeps breakeven tracking.
void SaveState(const int i)
{
   string body = "side=" + IntegerToString(sSide[i]) + "\n" +
                 "trigger=" + DoubleToString(sTrigger[i], _Digits) + "\n" +
                 "first_tp=" + DoubleToString(sFirstTp[i], _Digits) + "\n" +
                 "armed=" + (sArmed[i] ? "1" : "0") + "\n" +
                 "armed_at=" + IntegerToString((long)sArmedAt[i]) + "\n" +
                 "be=" + (sBe[i] ? "1" : "0") + "\n";
   for(int k = 0; k < sCount[i]; k++)
      body += "ticket=" + IntegerToString((long)sTickets[i][k]) + "\n";
   WriteTextFile(STATE_DIR + sKey[i] + ".txt", body, true);
}

// legacy: gt_state\ from before the per-account folders. A file is taken over only when one of
// its tickets exists in this account; the other terminal takes the rest.
void LoadStates(const string dir, const bool legacy)
{
   string names[];
   string name;
   long h = FileFindFirst(dir + "*.txt", name, FILE_COMMON);
   if(h == INVALID_HANDLE)
      return;
   do
   {
      int n = ArraySize(names);
      ArrayResize(names, n + 1);
      names[n] = name;
   }
   while(FileFindNext(h, name));
   FileFindClose(h);

   for(int f = 0; f < ArraySize(names); f++)
   {
      string lines[];
      if(!ReadLines(dir + names[f], lines))
         continue;
      string key = StringSubstr(names[f], 0, StringLen(names[f]) - 4);
      if(legacy && StateIndex(key) >= 0)
         continue;
      int side = 0;
      double trigger = 0.0;
      bool be = false;
      int i = AddState(key, 0, 0.0, false);
      for(int l = 0; l < ArraySize(lines); l++)
      {
         string k, v;
         if(!SplitKV(lines[l], k, v))
            continue;
         if(k == "side")
            side = (int)StringToInteger(v);
         else if(k == "trigger")
            trigger = StringToDouble(v);
         else if(k == "be")
            be = (v == "1");
         else if(k == "first_tp")
            sFirstTp[i] = StringToDouble(v);
         else if(k == "armed")
            sArmed[i] = (v == "1");
         else if(k == "armed_at")
            sArmedAt[i] = (datetime)StringToInteger(v);
         else if(k == "ticket")
            AddTicket(i, (ulong)StringToInteger(v));
      }
      sSide[i] = side;
      sTrigger[i] = trigger;
      sBe[i] = be;
      if(!legacy)
         continue;
      if(StateAlive(i))
      {
         SaveState(i);
         FileDelete(dir + names[f], FILE_COMMON);
         PrintFormat("Took over %s from the shared state folder", key);
      }
      else
         RemoveState(i);
   }
}

// unfilled.csv rows from before the per-account journal, kept for the orders of this account.
void AdoptLegacyUnfilled()
{
   if(FileIsExist(UNFILLED_LOG, FILE_COMMON))
      return;
   string lines[];
   if(!ReadLines(LEGACY_UNFILLED_LOG, lines) || ArraySize(lines) < 2)
      return;
   HistorySelect(TimeCurrent() - 60 * 86400, TimeCurrent() + 86400);
   int kept = 0;
   for(int l = 1; l < ArraySize(lines); l++)
   {
      string cols[];
      if(StringSplit(lines[l], ',', cols) < 6)
         continue;
      ulong ticket = (ulong)StringToInteger(cols[5]);
      if(ticket == 0 || !HistoryOrderSelect(ticket))
         continue;
      AppendCsv(UNFILLED_LOG, lines[0], lines[l]);
      kept++;
   }
   if(kept > 0)
      PrintFormat("Copied %d not-executed orders of account %s into %s", kept, ACCOUNT, UNFILLED_LOG);
}

bool StateAlive(const int i)
{
   for(int k = 0; k < sCount[i]; k++)
   {
      ulong id = sTickets[i][k];
      if(OrderSelect(id) || SelectPositionById(id))
         return true;
   }
   return false;
}

void CleanupStates()
{
   for(int i = ArraySize(sKey) - 1; i >= 0; i--)
   {
      if(TimeCurrent() - sCreated[i] < STATE_GRACE_SEC)
         continue;
      if(StateAlive(i))
         continue;
      FileDelete(STATE_DIR + sKey[i] + ".txt", FILE_COMMON);
      RemoveState(i);
   }
}

bool StateHasPosition(const int i)
{
   for(int k = 0; k < sCount[i]; k++)
      if(SelectPositionById(sTickets[i][k]))
         return true;
   return false;
}

// A trade is one signal: it counts while at least one of its positions is open. Pending orders
// that have not filled yet do not count.
int OpenTrades(const int slot)
{
   string prefix = IntegerToString(slot) + "-";
   int n = 0;
   for(int i = 0; i < ArraySize(sKey); i++)
      if(StringFind(sKey[i], prefix) == 0 && StateHasPosition(i))
         n++;
   return n;
}

// ---------------------------------------------------------------- Monthly trade number

// Per group, per Israel calendar month: the first trade of the month is N1.
string CounterName(const int slot)
{
   MqlDateTime t;
   TimeToStruct(IsraelNow(), t);
   return StringFormat("G%d_%04d%02d.txt", slot, t.year, t.mon);
}

string CounterFile(const int slot)
{
   return COUNT_DIR + CounterName(slot);
}

int LastTradeNumber(const int slot)
{
   string lines[];
   if(ReadLines(CounterFile(slot), lines) && ArraySize(lines) > 0)
      return (int)StringToInteger(lines[0]);
   // This month's number from before counters were kept per account.
   if(ReadLines(LEGACY_COUNT_DIR + CounterName(slot), lines) && ArraySize(lines) > 0)
      return (int)StringToInteger(lines[0]);
   return 0;
}

void SaveTradeNumber(const int slot, const int number)
{
   WriteTextFile(CounterFile(slot), IntegerToString(number) + "\n", true);
}

// ---------------------------------------------------------------- Strategies 1-6

// entry: 0 market, 1 limit at the first header price (market when price is already past it),
//        2 always a pending order at the first header price.
// take: 0 every TP row, 1 last <count> rows, 2 <count> rows farthest from the zone middle.
// be: 0 first TP row, 1 the <beIdx>-th TP row from the end. All legs share the signal SL.
bool GetStrategy(const int id, int &entry, int &take, int &count, int &be, int &beIdx)
{
   switch(id)
   {
      case 1: entry = 0; take = 1; count = 3; be = 1; beIdx = 3; return true; // #XAUUSD SELL 4315-4318
      case 2: entry = 0; take = 0; count = 0; be = 0; beIdx = 1; return true; // XAUUSD SELL PLAN @4365_4368, at market
      case 3: entry = 2; take = 0; count = 0; be = 0; beIdx = 1; return true; // XAUUSD SELL PLAN @4365_4368, always pending
      case 4: entry = 0; take = 1; count = 3; be = 1; beIdx = 3; return true; // GOLD SELL 4146/4150
      case 5: entry = 0; take = 1; count = 3; be = 1; beIdx = 3; return true; // double #XAUUSD header
      case 6: entry = 0; take = 1; count = 1; be = 0; beIdx = 1; return true; // XAUUSD Sell : 4070.40 / single TP
      case 8: entry = 0; take = 1; count = 2; be = 1; beIdx = 2; return true; // XAUUSD SELL 3630 OR 3633, TP¹-TP⁶
      case 9: entry = 0; take = 1; count = 2; be = 1; beIdx = 2; return true; // strategy 1 with the last 2 TPs, to compare with 1
   }
   return false;
}

double TpDistance(const double &tps[], const int row, const bool isBuy, const double mid)
{
   return isBuy ? tps[row - 1] - mid : mid - tps[row - 1];
}

// Fills chosen[] with 1-based TP rows and returns the breakeven TP row.
int PlanLegs(const double &tps[], const bool isBuy, const double mid, const int take,
             const int count, const int be, const int beIdx, int &chosen[])
{
   int n = ArraySize(tps);
   ArrayResize(chosen, 0);
   if(n == 0)
      return 0;
   int k = (count > 0 && count < n) ? count : n;
   if(take == 0)
   {
      ArrayResize(chosen, n);
      for(int i = 0; i < n; i++)
         chosen[i] = i + 1;
   }
   else if(take == 1)
   {
      ArrayResize(chosen, k);
      for(int i = 0; i < k; i++)
         chosen[i] = n - k + 1 + i;
   }
   else
   {
      int order[];
      ArrayResize(order, n);
      for(int i = 0; i < n; i++)
         order[i] = i + 1;
      // Farthest first; on equal distance the later row wins.
      for(int i = 0; i < n - 1; i++)
         for(int j = i + 1; j < n; j++)
         {
            double dj = TpDistance(tps, order[j], isBuy, mid);
            double di = TpDistance(tps, order[i], isBuy, mid);
            if(dj > di || (dj == di && order[j] > order[i]))
            {
               int tmp = order[i];
               order[i] = order[j];
               order[j] = tmp;
            }
         }
      ArrayResize(chosen, k);
      for(int i = 0; i < k; i++)
         chosen[i] = order[i];
      ArraySort(chosen);
   }
   if(be == 0 || beIdx <= 0 || beIdx > n)
      return 1;
   return n - beIdx + 1;
}

// ---------------------------------------------------------------- Signals from the listener

string ReadAll(const string path)
{
   int h = FileOpen(path, FILE_READ|FILE_TXT|FILE_ANSI|FILE_COMMON|FILE_SHARE_READ, 0, CP_UTF8);
   if(h == INVALID_HANDLE)
      return "";
   string text = "";
   while(!FileIsEnding(h))
      text += FileReadString(h) + "\n";
   FileClose(h);
   return text;
}

bool IsBlank(const ushort c)
{
   return c == ' ' || c == '\n' || c == '\r' || c == '\t';
}

// Minimal reader for the listener's flat JSON: first occurrence of "key", as raw text.
// Strings come back without quotes, arrays without brackets.
string JsonValue(const string &js, const string key)
{
   int pos = StringFind(js, "\"" + key + "\"");
   if(pos < 0)
      return "";
   pos = StringFind(js, ":", pos);
   if(pos < 0)
      return "";
   int len = StringLen(js);
   pos++;
   while(pos < len && IsBlank(StringGetCharacter(js, pos)))
      pos++;
   if(pos >= len)
      return "";
   ushort c = StringGetCharacter(js, pos);
   int end;
   if(c == '"')
   {
      end = StringFind(js, "\"", pos + 1);
      return end < 0 ? "" : StringSubstr(js, pos + 1, end - pos - 1);
   }
   if(c == '[')
   {
      end = StringFind(js, "]", pos);
      return end < 0 ? "" : StringSubstr(js, pos + 1, end - pos - 1);
   }
   end = pos;
   while(end < len)
   {
      ushort d = StringGetCharacter(js, end);
      if(d == ',' || d == '}' || d == '\n' || d == '\r')
         break;
      end++;
   }
   string v = StringSubstr(js, pos, end - pos);
   StringTrimLeft(v);
   StringTrimRight(v);
   return v;
}

// "2026-11-05T13:16:19.699123+00:00" -> GMT seconds.
long ParseIsoUtc(const string iso)
{
   if(StringLen(iso) < 19)
      return 0;
   string s = StringSubstr(iso, 0, 19);
   StringReplace(s, "T", " ");
   StringReplace(s, "-", ".");
   long t = (long)StringToTime(s);
   int len = StringLen(iso);
   for(int i = 19; i < len; i++)
   {
      ushort c = StringGetCharacter(iso, i);
      if(c != '+' && c != '-')
         continue;
      if(len >= i + 6)
      {
         int sign = (c == '-') ? -1 : 1;
         int hh = (int)StringToInteger(StringSubstr(iso, i + 1, 2));
         int mm = (int)StringToInteger(StringSubstr(iso, i + 4, 2));
         t -= sign * (hh * 3600 + mm * 60);
      }
      break;
   }
   return t;
}

// "4312, 4309, 4305" -> prices.
void ParsePrices(const string list, double &out[])
{
   ArrayResize(out, 0);
   string parts[];
   int np = StringSplit(list, ',', parts);
   for(int i = 0; i < np; i++)
   {
      string p = parts[i];
      StringTrimLeft(p);
      StringTrimRight(p);
      if(StringLen(p) == 0)
         continue;
      int n = ArraySize(out);
      ArrayResize(out, n + 1);
      out[n] = StringToDouble(p);
   }
}

// Copies, never moves: the other terminals still have to read the same signal.
void Archive(const string name, const string dir)
{
   if(!FileCopy(SIG_DIR + name, FILE_COMMON, dir + name, FILE_COMMON|FILE_REWRITE))
      WriteTextFile(dir + name, "{}", true);
}

void ProcessSignals()
{
   string names[];
   string name;
   long h = FileFindFirst(SIG_DIR + "*.json", name, FILE_COMMON);
   if(h == INVALID_HANDLE)
      return;
   do
   {
      if(StringFind(name, ".tmp") >= 0)
         continue;
      int n = ArraySize(names);
      ArrayResize(names, n + 1);
      names[n] = name;
   }
   while(FileFindNext(h, name));
   FileFindClose(h);
   for(int i = 0; i < ArraySize(names); i++)
      HandleSignal(names[i]);
}

void Skip(const string name, const string why)
{
   PrintFormat("Skip %s: %s", name, why);
   Archive(name, SKIP_DIR);
}

void HandleSignal(const string name)
{
   string path = SIG_DIR + name;
   if(FileIsExist(DONE_DIR + name, FILE_COMMON) || FileIsExist(SKIP_DIR + name, FILE_COMMON))
   {
      // Left in place for the other terminals; removed once it is a day old.
      datetime modified = (datetime)FileGetInteger(path, FILE_MODIFY_DATE, true);
      if(modified > 0 && TimeLocal() - modified > SIGNAL_KEEP_SEC)
         FileDelete(path, FILE_COMMON);
      return;
   }
   string js = ReadAll(path);
   if(StringLen(js) == 0)
      return;

   // File name is <chat_id>_<message_id>.json
   string base = StringSubstr(name, 0, StringLen(name) - 5);
   int us = -1;
   for(int i = StringLen(base) - 1; i >= 0; i--)
      if(StringGetCharacter(base, i) == '_')
      {
         us = i;
         break;
      }
   if(us <= 0)
   {
      Skip(name, "file name is not <chat_id>_<message_id>.json");
      return;
   }
   long chatId = StringToInteger(StringSubstr(base, 0, us));
   string msgId = StringSubstr(base, us + 1);
   if(JsonValue(js, "type") == "update")
   {
      HandleUpdate(name, js, chatId);
      return;
   }
   string title = JsonValue(js, "title");
   string side = JsonValue(js, "side");
   double entry = StringToDouble(JsonValue(js, "entry"));
   double zoneLow = StringToDouble(JsonValue(js, "zone_low"));
   double zoneHigh = StringToDouble(JsonValue(js, "zone_high"));
   double sl = StringToDouble(JsonValue(js, "sl"));
   long receivedAt = ParseIsoUtc(JsonValue(js, "received_at"));
   double tps[];
   ParsePrices(JsonValue(js, "tps"), tps);
   if(entry <= 0.0)
      entry = zoneLow;
   if(zoneHigh <= 0.0)
      zoneHigh = zoneLow;

   int slot = SlotForChat(chatId);
   if(slot == 0)
   {
      Skip(name, "chat " + IntegerToString(chatId) + " is not in any slot");
      return;
   }
   string key = IntegerToString(slot) + "-" + msgId;
   string who = title + " | slot " + IntegerToString(slot);
   bool isBuy = (side == "BUY");
   if((side != "BUY" && side != "SELL") || sl <= 0.0 || entry <= 0.0 || ArraySize(tps) == 0)
   {
      Skip(name, "incomplete signal from " + who);
      return;
   }
   if(InWeekendBlock())
   {
      Skip(name, "weekend block (Friday close until Monday 00:00 Israel)");
      return;
   }
   if(!SlotTrade(slot))
   {
      Skip(name, "Trade is off for " + who);
      return;
   }
   if(receivedAt > 0 && (long)TimeGMT() - receivedAt > InpMaxSignalAgeSec)
   {
      Skip(name, "signal from " + who + " is " +
           IntegerToString((long)TimeGMT() - receivedAt) + " seconds old");
      return;
   }
   if(StateIndex(key) >= 0)
   {
      Skip(name, "already opened");
      return;
   }
   // Groups delete a mistyped signal and post it again within seconds: the newest message
   // holds the right levels, so the trades already open take them over.
   string sameAs = "";
   string why = "";
   double prevSl = 0.0;
   double prevTps[];
   string replaces = JsonValue(js, "replaces");
   if(replaces != "")
   {
      string original = IntegerToString(slot) + "-" + replaces;
      if(StateIndex(original) >= 0)
      {
         OpenedLevels(original, prevSl, prevTps);
         sameAs = original;
         why = "the group deleted it and posted this instead";
      }
   }
   if(sameAs == "" && OpenedBefore(slot, isBuy, zoneLow, zoneHigh, sameAs, prevSl, prevTps))
      why = StringFormat("%s %.2f-%.2f within %d hours", side, zoneLow, zoneHigh, InpDuplicateHours);
   if(sameAs != "")
   {
      int prev = StateIndex(sameAs);
      if(prev < 0 || InpDryRun)
      {
         Skip(name, StringFormat("same signal as %s (%s, %s) — never traded twice", sameAs, who, why));
         return;
      }
      double newSl = sl;
      if((isBuy && sl >= entry) || (!isBuy && sl <= entry))
      {
         PrintFormat("Re-post %s: SL %.2f is on the wrong side of entry %.2f — SL left as it is", key, sl, entry);
         newSl = prevSl;
      }
      PrintFormat("Re-post %s from %s is the same signal as %s (%s) — not opened again; its trades take SL %.2f and the new TPs",
                  key, who, sameAs, why, newSl);
      ApplyLevels(prev, newSl, prevSl, tps, prevTps);
      RecordOpened(slot, isBuy, zoneLow, zoneHigh, sameAs, newSl, tps, key);
      Archive(name, DONE_DIR);
      return;
   }
   int maxOpen = SlotMax(slot);
   if(maxOpen > 0)
   {
      int running = OpenTrades(slot);
      if(running >= maxOpen)
      {
         Skip(name, StringFormat("%s already has %d open trades (max %d)", who, running, maxOpen));
         return;
      }
   }
   if((isBuy && sl >= entry) || (!isBuy && sl <= entry))
   {
      Skip(name, StringFormat("SL %.2f is on the wrong side of entry %.2f", sl, entry));
      return;
   }
   int strategy = SlotStrategy(slot);
   int sEntry, sTake, sCountN, sBeMode, sBeIdx;
   if(!GetStrategy(strategy, sEntry, sTake, sCountN, sBeMode, sBeIdx))
   {
      Skip(name, "unknown strategy " + IntegerToString(strategy) + " for " + who);
      return;
   }
   int rows[];
   // A mistyped SL (3657 for 3557) would risk most of the account; measured from where the
   // order will actually open.
   double maxSl = InpMaxSlPips * InpPipSize;
   if(maxSl > 0.0)
   {
      double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
      double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
      bool atMarket = (sEntry == 0) || (sEntry == 1 && (isBuy ? ask <= entry : bid >= entry));
      double ref = atMarket ? (isBuy ? ask : bid) : entry;
      double dist = isBuy ? ref - sl : sl - ref;
      if(dist > maxSl)
      {
         if(InpMaxSlSkip)
         {
            Skip(name, StringFormat("SL %.2f is %.0f pips from entry %.2f (max %d)",
                                    sl, dist / InpPipSize, ref, InpMaxSlPips));
            return;
         }
         double capped = NormalizeDouble(isBuy ? ref - maxSl : ref + maxSl, _Digits);
         PrintFormat("SL %.2f of %s is %.0f pips from entry %.2f — capped to %.2f (max %d pips)",
                     sl, key, dist / InpPipSize, ref, capped, InpMaxSlPips);
         sl = capped;
      }
   }
   int beRow = PlanLegs(tps, isBuy, (zoneLow + zoneHigh) / 2.0, sTake, sCountN, sBeMode, sBeIdx, rows);
   double trigger = tps[beRow - 1];
   string entryType = (sEntry == 2) ? "pending" : (sEntry == 1) ? "limit" : "market";
   double volume = NormalizeVolume(_Symbol, SlotLot(slot));

   int number = LastTradeNumber(slot) + 1;
   // Reads left to right as strategy, group, monthly trade number; each leg adds its TP row.
   string comment = StringFormat("S%d|G%d|N%d", strategy, slot, number);
   string plan = "";
   for(int l = 0; l < ArraySize(rows); l++)
      plan += StringFormat(" TP%d=%.2f", rows[l], tps[rows[l] - 1]);
   PrintFormat("%s [%s] %s from %s: %s %s lot=%.2f entry=%.2f sl=%.2f breakeven-at=%.2f |%s",
               (InpDryRun ? "DRY RUN" : "Signal"), comment, key, who, side, entryType,
               volume, entry, sl, trigger, plan);
   if(InpDryRun)
   {
      Archive(name, DONE_DIR);
      return;
   }

   trade.SetExpertMagicNumber(MAGIC_BASE + slot);
   int st = AddState(key, isBuy ? 1 : -1, trigger, false);
   sFirstTp[st] = tps[0];
   sArmed[st] = !FirstTpBeyond(isBuy ? 1 : -1, tps[0]);
   sArmedAt[st] = TimeCurrent();
   for(int l = 0; l < ArraySize(rows); l++)
   {
      string legComment = comment + "|tp" + IntegerToString(rows[l]);
      ulong ticket = OpenLeg(isBuy, entryType, volume, entry, sl, tps[rows[l] - 1], legComment);
      if(ticket > 0)
         AddTicket(st, ticket);
   }
   // Acted on once, even when the broker refused: a retry would open late.
   Archive(name, DONE_DIR);
   if(sCount[st] == 0)
   {
      PrintFormat("Open FAILED for every leg of %s [%s]", key, comment);
      RemoveState(st);
      return;
   }
   SaveTradeNumber(slot, number);
   RecordOpened(slot, isBuy, zoneLow, zoneHigh, key, sl, tps, "");
   SaveState(st);
   PrintFormat("Opened [%s] %s: %d/%d legs, lot=%.2f, breakeven-at=%.2f",
               comment, key, sCount[st], ArraySize(rows), volume, trigger);
}

// "limit": a limit when price has not reached entry yet, otherwise market, since the market is
// already at or better than entry.
ulong OpenLeg(const bool isBuy, const string entryType, const double volume,
              const double entry, const double sl, const double tp, const string comment)
{
   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double slN = NormalizeDouble(sl, _Digits);
   double tpN = NormalizeDouble(tp, _Digits);
   double entryN = NormalizeDouble(entry, _Digits);
   bool ok;
   double minDist = (double)SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL) * _Point;
   double now = isBuy ? ask : bid;
   // "pending" always waits at the signal price: limit from the losing side, stop from the
   // better side. Only a price already within the broker's minimum distance fills at market.
   bool pending = (entryType == "pending" && MathAbs(now - entryN) > MathMax(minDist, _Point / 2));
   if(entryType == "limit" && isBuy && ask > entryN)
      ok = trade.BuyLimit(volume, entryN, _Symbol, slN, tpN, ORDER_TIME_GTC, 0, comment);
   else if(entryType == "limit" && !isBuy && bid < entryN)
      ok = trade.SellLimit(volume, entryN, _Symbol, slN, tpN, ORDER_TIME_GTC, 0, comment);
   else if(pending && isBuy && ask > entryN)
      ok = trade.BuyLimit(volume, entryN, _Symbol, slN, tpN, ORDER_TIME_GTC, 0, comment);
   else if(pending && isBuy)
      ok = trade.BuyStop(volume, entryN, _Symbol, slN, tpN, ORDER_TIME_GTC, 0, comment);
   else if(pending && bid < entryN)
      ok = trade.SellLimit(volume, entryN, _Symbol, slN, tpN, ORDER_TIME_GTC, 0, comment);
   else if(pending)
      ok = trade.SellStop(volume, entryN, _Symbol, slN, tpN, ORDER_TIME_GTC, 0, comment);
   else if(isBuy)
      ok = trade.Buy(volume, _Symbol, 0.0, slN, tpN, comment);
   else
      ok = trade.Sell(volume, _Symbol, 0.0, slN, tpN, comment);
   uint rc = trade.ResultRetcode();
   if(!ok || (rc != TRADE_RETCODE_DONE && rc != TRADE_RETCODE_PLACED && rc != TRADE_RETCODE_DONE_PARTIAL))
   {
      PrintFormat("Open FAILED %s: %u %s", comment, rc, trade.ResultRetcodeDescription());
      return 0;
   }
   return trade.ResultOrder();
}

// ---------------------------------------------------------------- Duplicate signals

// Every signal this account opened. A group re-posting the same signal as a new message
// (same side and entry zone, e.g. with a corrected SL) must never open a second trade.
string OpenedLog()
{
   return STATE_DIR + "opened.csv";
}

// sl / tps are the levels the trades of `key` now have; `repost` is the message that set them
// when it was a re-post of `key`.
void RecordOpened(const int slot, const bool isBuy, const double zoneLow, const double zoneHigh,
                  const string key, const double sl, const double &tps[], const string repost)
{
   string list = "";
   for(int r = 0; r < ArraySize(tps); r++)
      list += (r > 0 ? ";" : "") + DoubleToString(tps[r], _Digits);
   AppendCsv(OpenedLog(), "gmt,slot,side,zone_low,zone_high,signal,sl,tps,repost",
             StringFormat("%I64d,%d,%s,%.2f,%.2f,%s,%.2f,%s,%s", (long)TimeGMT(), slot, (isBuy ? "BUY" : "SELL"),
                          zoneLow, zoneHigh, key, sl, list, repost));
}

void ReadLevels(const string &cols[], const int n, double &sl, double &tps[])
{
   sl = 0.0;
   ArrayResize(tps, 0);
   if(n < 8)
      return;
   sl = StringToDouble(cols[6]);
   string list = cols[7];
   StringReplace(list, ";", ",");
   ParsePrices(list, tps);
}

// The latest levels recorded for the trades of `key`.
bool OpenedLevels(const string key, double &sl, double &tps[])
{
   sl = 0.0;
   ArrayResize(tps, 0);
   string lines[];
   if(!ReadLines(OpenedLog(), lines))
      return false;
   for(int l = ArraySize(lines) - 1; l >= 1; l--)
   {
      string cols[];
      int n = StringSplit(lines[l], ',', cols);
      if(n >= 6 && cols[5] == key)
      {
         ReadLevels(cols, n, sl, tps);
         return true;
      }
   }
   return false;
}

// Follow-ups for a re-post (replies to it, edits of it) belong to the trades of the original.
string OriginalOf(const string repost)
{
   string lines[];
   if(!ReadLines(OpenedLog(), lines))
      return "";
   for(int l = ArraySize(lines) - 1; l >= 1; l--)
   {
      string cols[];
      if(StringSplit(lines[l], ',', cols) >= 9 && cols[8] == repost)
         return cols[5];
   }
   return "";
}

bool OpenedBefore(const int slot, const bool isBuy, const double zoneLow, const double zoneHigh,
                  string &sameAs, double &prevSl, double &prevTps[])
{
   prevSl = 0.0;
   ArrayResize(prevTps, 0);
   if(InpDuplicateHours <= 0)
      return false;
   string lines[];
   if(!ReadLines(OpenedLog(), lines))
      return false;
   long since = (long)TimeGMT() - (long)InpDuplicateHours * 3600;
   // A re-post often nudges the zone too (3580-3583 -> 3579-3582).
   double tolerance = MathMax(InpDuplicatePips * InpPipSize, 0.005);
   string side = isBuy ? "BUY" : "SELL";
   for(int l = ArraySize(lines) - 1; l >= 1; l--)
   {
      string cols[];
      int n = StringSplit(lines[l], ',', cols);
      if(n < 6)
         continue;
      if(StringToInteger(cols[0]) < since)
         break;
      if((int)StringToInteger(cols[1]) != slot || cols[2] != side)
         continue;
      if(MathAbs(StringToDouble(cols[3]) - zoneLow) <= tolerance &&
         MathAbs(StringToDouble(cols[4]) - zoneHigh) <= tolerance)
      {
         sameAs = cols[5];
         ReadLevels(cols, n, prevSl, prevTps);
         return true;
      }
   }
   return false;
}

// ---------------------------------------------------------------- Follow-up messages

// A follow-up message from the group about the trades of one earlier signal:
// "levels" (new SL / TPs), "breakeven", "close" or "cancel" (delete waiting orders).
void HandleUpdate(const string name, const string &js, const long chatId)
{
   string action = JsonValue(js, "action");
   string target = JsonValue(js, "target_msg_id");
   int slot = SlotForChat(chatId);
   if(slot == 0)
   {
      Skip(name, "chat " + IntegerToString(chatId) + " is not in any slot");
      return;
   }
   string key = IntegerToString(slot) + "-" + target;
   int i = StateIndex(key);
   if(i < 0)
   {
      string original = OriginalOf(key);
      if(original != "")
         i = StateIndex(original);
   }
   if(i < 0)
   {
      // The signal itself is still waiting in the folder; act once it has been opened.
      string signalName = IntegerToString(chatId) + "_" + target + ".json";
      if(FileIsExist(SIG_DIR + signalName, FILE_COMMON) &&
         !FileIsExist(DONE_DIR + signalName, FILE_COMMON) &&
         !FileIsExist(SKIP_DIR + signalName, FILE_COMMON))
         return;
      Skip(name, "no trades of signal " + key + " for update '" + action + "'");
      return;
   }
   PrintFormat("Update '%s' from the group for %s: %s", action, key, JsonValue(js, "raw_text"));
   if(action == "levels")
      UpdateLevels(i, js);
   else if(action == "breakeven")
      UpdateBreakeven(i);
   else if(action == "close")
      UpdateClose(i);
   else if(action == "cancel")
      UpdateCancel(i, "group_cancel");
   else
   {
      Skip(name, "unknown update '" + action + "'");
      return;
   }
   Archive(name, DONE_DIR);
}

// Leg comments end with "|tp<row>"; 0 when missing.
int LegRow(const string comment)
{
   int pos = StringFind(comment, "|tp");
   return pos < 0 ? 0 : (int)StringToInteger(StringSubstr(comment, pos + 3));
}

// The max SL distance applies to updates as well, measured from the leg's own entry.
double CapSl(const bool isBuy, const double open, const double sl, const string what)
{
   double maxSl = InpMaxSlPips * InpPipSize;
   double dist = isBuy ? open - sl : sl - open;
   if(maxSl <= 0.0 || dist <= maxSl)
      return NormalizeDouble(sl, _Digits);
   double capped = NormalizeDouble(isBuy ? open - maxSl : open + maxSl, _Digits);
   PrintFormat("Update SL %.2f of %s is %.0f pips from entry %.2f — capped to %.2f (max %d pips)",
               sl, what, dist / InpPipSize, open, capped, InpMaxSlPips);
   return capped;
}

bool Same(const double a, const double b)
{
   return MathAbs(a - b) < _Point / 2;
}

void UpdateLevels(const int i, const string &js)
{
   double tps[], oldTps[];
   ParsePrices(JsonValue(js, "tps"), tps);
   ParsePrices(JsonValue(js, "old_tps"), oldTps);
   ApplyLevels(i, StringToDouble(JsonValue(js, "sl")), StringToDouble(JsonValue(js, "old_sl")), tps, oldTps);
}

// Levels are row-aligned with the signal's TPs; old* are the levels the trades were given.
void ApplyLevels(const int i, const double sl, const double oldSl, const double &tps[], const double &oldTps[])
{
   bool isBuy = sSide[i] > 0;
   bool slChanged = sl > 0.0 && !Same(sl, oldSl);
   int rows = MathMin(ArraySize(tps), ArraySize(oldTps));

   // Breakeven trigger and TP1 follow their rows to the new prices.
   for(int r = 0; r < rows; r++)
      if(!Same(tps[r], oldTps[r]) && Same(sTrigger[i], oldTps[r]))
      {
         sTrigger[i] = tps[r];
         break;
      }
   if(rows > 0 && !Same(tps[0], oldTps[0]))
      sFirstTp[i] = tps[0];
   SaveState(i);

   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   for(int k = 0; k < sCount[i]; k++)
   {
      ulong id = sTickets[i][k];
      bool pending = OrderSelect(id);
      if(!pending && !SelectPositionById(id))
         continue;
      string comment = pending ? OrderGetString(ORDER_COMMENT) : PositionGetString(POSITION_COMMENT);
      double open = pending ? OrderGetDouble(ORDER_PRICE_OPEN) : PositionGetDouble(POSITION_PRICE_OPEN);
      double curSl = pending ? OrderGetDouble(ORDER_SL) : PositionGetDouble(POSITION_SL);
      double curTp = pending ? OrderGetDouble(ORDER_TP) : PositionGetDouble(POSITION_TP);
      int row = LegRow(comment);
      double newTp = curTp;
      if(row > 0 && row <= rows && !Same(tps[row - 1], oldTps[row - 1]))
         newTp = NormalizeDouble(tps[row - 1], _Digits);
      double newSl = curSl;
      if(slChanged)
      {
         // An SL already at entry or in profit is never moved back into a loss.
         bool locked = !pending && (sBe[i] || (curSl > 0.0 && (isBuy ? curSl >= open : curSl <= open)));
         bool worse = curSl > 0.0 && (isBuy ? sl < curSl : sl > curSl);
         if(locked && worse)
            PrintFormat("Update %s leg %I64u: SL stays %.2f (already protects entry), not %.2f",
                        sKey[i], id, curSl, sl);
         else
            newSl = CapSl(isBuy, open, sl, sKey[i]);
      }
      if(Same(newSl, curSl) && Same(newTp, curTp))
         continue;

      if(pending)
      {
         ENUM_ORDER_TYPE_TIME life = (ENUM_ORDER_TYPE_TIME)OrderGetInteger(ORDER_TYPE_TIME);
         datetime expires = (datetime)OrderGetInteger(ORDER_TIME_EXPIRATION);
         if(trade.OrderModify(id, open, newSl, newTp, life, expires))
            PrintFormat("Update %s order %I64u: SL %.2f -> %.2f, TP %.2f -> %.2f",
                        sKey[i], id, curSl, newSl, curTp, newTp);
         else
            PrintFormat("Update FAILED %s order %I64u: %u %s", sKey[i], id,
                        trade.ResultRetcode(), trade.ResultRetcodeDescription());
         continue;
      }

      ulong ticket = (ulong)PositionGetInteger(POSITION_TICKET);
      // Price already beyond the new level: the trade ends where the group says it ends.
      if(!Same(newSl, curSl) && !CanPlaceStop(isBuy, newSl))
      {
         ClosePosition(ticket, StringFormat("group SL %.2f already passed", newSl));
         continue;
      }
      if(!Same(newTp, curTp) && newTp > 0.0 && (isBuy ? bid >= newTp : ask <= newTp))
      {
         ClosePosition(ticket, StringFormat("group TP %.2f already reached", newTp));
         continue;
      }
      if(trade.PositionModify(ticket, newSl, newTp))
         PrintFormat("Update %s ticket=%I64u: SL %.2f -> %.2f, TP %.2f -> %.2f",
                     sKey[i], ticket, curSl, newSl, curTp, newTp);
      else
         PrintFormat("Update FAILED %s ticket=%I64u: %u %s", sKey[i], ticket,
                     trade.ResultRetcode(), trade.ResultRetcodeDescription());
   }
}

void UpdateBreakeven(const int i)
{
   if(!HasPosition(i))
   {
      PrintFormat("Update breakeven for %s: no filled position yet — nothing to move", sKey[i]);
      return;
   }
   ApplyBreakeven(i);
   sBe[i] = true;
   SaveState(i);
}

void UpdateCancel(const int i, const string reason)
{
   int deleted = 0;
   for(int k = 0; k < sCount[i]; k++)
      if(OrderSelect(sTickets[i][k]) && DeleteUnfilled(sTickets[i][k], reason))
         deleted++;
   PrintFormat("Update %s for %s: deleted %d waiting orders", reason, sKey[i], deleted);
}

void UpdateClose(const int i)
{
   UpdateCancel(i, "group_close");
   for(int k = 0; k < sCount[i]; k++)
      if(SelectPositionById(sTickets[i][k]))
         ClosePosition((ulong)PositionGetInteger(POSITION_TICKET), "group: close " + sKey[i]);
}

// ---------------------------------------------------------------- Breakeven

bool ClosedAtTpBeyond(const ulong id, const int side, const double trigger)
{
   if(OrderSelect(id) || SelectPositionById(id))
      return false;
   if(!HistorySelectByPosition(id))
      return false;
   double eps = _Point * 2;
   for(int d = HistoryDealsTotal() - 1; d >= 0; d--)
   {
      ulong deal = HistoryDealGetTicket(d);
      if(deal == 0)
         continue;
      if(HistoryDealGetInteger(deal, DEAL_ENTRY) != DEAL_ENTRY_OUT)
         continue;
      if(HistoryDealGetInteger(deal, DEAL_REASON) != DEAL_REASON_TP)
         continue;
      double price = HistoryDealGetDouble(deal, DEAL_PRICE);
      if(side > 0 && price >= trigger - eps)
         return true;
      if(side < 0 && price <= trigger + eps)
         return true;
   }
   return false;
}

bool HasPosition(const int i)
{
   for(int k = 0; k < sCount[i]; k++)
      if(SelectPositionById(sTickets[i][k]))
         return true;
   return false;
}

bool TriggerTouched(const int i)
{
   if(sTrigger[i] <= 0.0 || sSide[i] == 0)
      return false;
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   if(sSide[i] > 0 && bid > 0.0 && bid >= sTrigger[i])
      return true;
   if(sSide[i] < 0 && ask > 0.0 && ask <= sTrigger[i])
      return true;
   for(int k = 0; k < sCount[i]; k++)
      if(ClosedAtTpBeyond(sTickets[i][k], sSide[i], sTrigger[i]))
         return true;
   return false;
}

void ApplyBreakeven(const int i)
{
   for(int k = 0; k < sCount[i]; k++)
   {
      ulong id = sTickets[i][k];
      if(OrderSelect(id))
      {
         // Target already reached before this order filled: drop it.
         DeleteUnfilled(id, "breakeven");
         continue;
      }
      if(!SelectPositionById(id))
         continue;
      ulong ticket = (ulong)PositionGetInteger(POSITION_TICKET);
      double open = NormalizeDouble(PositionGetDouble(POSITION_PRICE_OPEN), _Digits);
      double sl = PositionGetDouble(POSITION_SL);
      double tp = PositionGetDouble(POSITION_TP);
      bool isBuy = (PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY);
      if(sl > 0.0 && ((isBuy && sl >= open) || (!isBuy && sl <= open)))
         continue;
      if(!CanPlaceStop(isBuy, open))
      {
         ClosePosition(ticket, "breakeven: price is back at entry");
         continue;
      }
      if(trade.PositionModify(ticket, open, tp))
         PrintFormat("Breakeven %s: ticket=%I64u SL moved to entry %.2f", sKey[i], ticket, open);
      else
         ClosePosition(ticket, "breakeven: SL modify failed");
   }
}

void ManageBreakeven()
{
   for(int i = 0; i < ArraySize(sKey); i++)
   {
      if(sBe[i])
      {
         // Retry deleting any limit that could not be removed on the first pass.
         for(int k = 0; k < sCount[i]; k++)
            if(OrderSelect(sTickets[i][k]))
               DeleteUnfilled(sTickets[i][k], "breakeven");
         continue;
      }
      // Nothing to protect until a leg has filled; unfilled orders are handled at TP1.
      if(!HasPosition(i) || !TriggerTouched(i))
         continue;
      PrintFormat("Breakeven trigger %.2f touched for %s", sTrigger[i], sKey[i]);
      ApplyBreakeven(i);
      sBe[i] = true;
      SaveState(i);
   }
}

// ---------------------------------------------------------------- First TP before fill

bool HasPending(const int i, datetime &oldest)
{
   bool any = false;
   oldest = 0;
   for(int k = 0; k < sCount[i]; k++)
   {
      if(!OrderSelect(sTickets[i][k]))
         continue;
      datetime setup = (datetime)OrderGetInteger(ORDER_TIME_SETUP);
      if(!any || setup < oldest)
         oldest = setup;
      any = true;
   }
   return any;
}

// True when price went as far as the signal's TP1 since `since`, judged from M1 bars.
bool FirstTpReachedSince(const int i, const datetime since)
{
   double values[];
   if(sSide[i] > 0)
   {
      if(CopyHigh(_Symbol, PERIOD_M1, since, TimeCurrent(), values) <= 0)
         return false;
      return values[ArrayMaximum(values)] >= sFirstTp[i];
   }
   if(CopyLow(_Symbol, PERIOD_M1, since, TimeCurrent(), values) <= 0)
      return false;
   return values[ArrayMinimum(values)] <= sFirstTp[i];
}

bool FirstTpBeyond(const int side, const double firstTp)
{
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   if(side > 0)
      return bid > 0.0 && bid >= firstTp;
   return ask > 0.0 && ask <= firstTp;
}

// A signal whose price reaches TP1 while its pending orders are still waiting has run away:
// every still-waiting order of that signal is deleted and recorded as not executed.
// A signal posted when price was already past TP1 only counts once price has come back to
// the entry side of TP1 (armed) and then reaches TP1 again. On start (catchUp) the M1
// history since arming is checked too, for moves that happened while MT5 was closed.
void CancelPendingAtFirstTp(const bool catchUp)
{
   for(int i = 0; i < ArraySize(sKey); i++)
   {
      if(sFirstTp[i] <= 0.0 || sSide[i] == 0)
         continue;
      datetime oldest;
      if(!HasPending(i, oldest))
         continue;
      bool beyond = FirstTpBeyond(sSide[i], sFirstTp[i]);
      if(!sArmed[i])
      {
         if(beyond)
            continue;
         sArmed[i] = true;
         sArmedAt[i] = TimeCurrent();
         SaveState(i);
         continue;
      }
      bool reached = beyond;
      if(!reached && catchUp)
         reached = FirstTpReachedSince(i, oldest > sArmedAt[i] ? oldest : sArmedAt[i]);
      if(!reached)
         continue;
      int deleted = 0;
      for(int k = 0; k < sCount[i]; k++)
         if(OrderSelect(sTickets[i][k]) && DeleteUnfilled(sTickets[i][k], "tp1_before_fill"))
            deleted++;
      if(deleted > 0)
         PrintFormat("TP1 %.2f reached before %s filled — deleted %d pending orders",
                     sFirstTp[i], sKey[i], deleted);
   }
}

// ---------------------------------------------------------------- 50-pip guard

// Runs on every position of this EA, whatever opened it, even in dry run.
void SafetyGuard()
{
   double dist = InpSafetyPips * InpPipSize;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0)
         continue;
      if(!IsOurMagic(PositionGetInteger(POSITION_MAGIC)))
         continue;
      double sl = PositionGetDouble(POSITION_SL);
      double tp = PositionGetDouble(POSITION_TP);
      if(sl > 0.0 && tp > 0.0)
         continue;
      if(TimeCurrent() - (datetime)PositionGetInteger(POSITION_TIME) < InpSafetyDelaySec)
         continue;
      bool isBuy = (PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY);
      double open = PositionGetDouble(POSITION_PRICE_OPEN);
      double newSl = sl > 0.0 ? sl : NormalizeDouble(isBuy ? open - dist : open + dist, _Digits);
      double newTp = tp > 0.0 ? tp : NormalizeDouble(isBuy ? open + dist : open - dist, _Digits);
      if(sl <= 0.0 && !CanPlaceStop(isBuy, newSl))
      {
         ClosePosition(ticket, "safety: price already past the 50-pip stop");
         continue;
      }
      if(trade.PositionModify(ticket, newSl, newTp))
         PrintFormat("Safety: ticket=%I64u had no SL/TP, set SL=%.2f TP=%.2f", ticket, newSl, newTp);
      else if(TimeCurrent() - lastGuardLog >= 10)
      {
         lastGuardLog = TimeCurrent();
         PrintFormat("Safety modify FAILED ticket=%I64u: %u %s — retrying", ticket,
                     trade.ResultRetcode(), trade.ResultRetcodeDescription());
      }
   }
}

// ---------------------------------------------------------------- Trade journal

// The reporting service reads three CSV files from Common\Files\gt_journal\<account>, all in Israel time:
// closed.csv (one row per closing deal), open.csv (snapshot of what is running now), and
// unfilled.csv (pending orders deleted without filling). closed.csv is rebuilt from the
// broker's history, so closes that happened while MT5 was down are added on the next sync.

void AppendCsv(const string path, const string header, const string line)
{
   int h = FileOpen(path, FILE_READ|FILE_WRITE|FILE_TXT|FILE_ANSI|FILE_COMMON|FILE_SHARE_READ);
   if(h == INVALID_HANDLE)
   {
      PrintFormat("Could not write %s: error %d", path, GetLastError());
      return;
   }
   if(FileSize(h) == 0)
      FileWriteString(h, header + "\n");
   FileSeek(h, 0, SEEK_END);
   FileWriteString(h, line + "\n");
   FileClose(h);
}

long ServerOffsetSec()
{
   long diff = (long)TimeTradeServer() - (long)TimeGMT();
   return (long)MathRound(diff / 900.0) * 900;
}

datetime ServerToIsrael(const datetime server)
{
   datetime gmt = (datetime)((long)server - ServerOffsetSec());
   return gmt + IsraelOffsetHours(gmt) * 3600;
}

string IsraelText(const datetime server)
{
   if(server <= 0)
      return "";
   return TimeToString(ServerToIsrael(server), TIME_DATE|TIME_SECONDS);
}

string CsvSafe(string text)
{
   StringReplace(text, ",", " ");
   StringReplace(text, "\n", " ");
   StringReplace(text, "\r", " ");
   return text;
}

string DealReasonText(const long reason)
{
   switch((int)reason)
   {
      case DEAL_REASON_TP:     return "TP";
      case DEAL_REASON_SL:     return "SL";
      case DEAL_REASON_EXPERT: return "EXPERT";
      case DEAL_REASON_CLIENT: return "CLIENT";
      case DEAL_REASON_MOBILE: return "MOBILE";
      case DEAL_REASON_WEB:    return "WEB";
      case DEAL_REASON_SO:     return "SO";
   }
   return "OTHER";
}

void LoadJournaledDeals()
{
   ArrayResize(jDeals, 0);
   string lines[];
   if(!ReadLines(CLOSED_LOG, lines))
      return;
   for(int i = 1; i < ArraySize(lines); i++)
   {
      int comma = StringFind(lines[i], ",");
      if(comma <= 0)
         continue;
      long deal = StringToInteger(StringSubstr(lines[i], 0, comma));
      if(deal <= 0)
         continue;
      int n = ArraySize(jDeals);
      ArrayResize(jDeals, n + 1);
      jDeals[n] = deal;
   }
   ArraySort(jDeals);
}

bool Journaled(const long deal)
{
   int n = ArraySize(jDeals);
   if(n == 0)
      return false;
   int idx = ArrayBsearch(jDeals, deal);
   return idx >= 0 && idx < n && jDeals[idx] == deal;
}

// Writes one closing deal of one of our positions. Returns false when it is not ours.
bool JournalClosedDeal(const ulong deal, const ulong position)
{
   if(!HistorySelectByPosition(position))
      return false;
   ulong in = 0;
   for(int d = 0; d < HistoryDealsTotal(); d++)
   {
      ulong t = HistoryDealGetTicket(d);
      if(t != 0 && HistoryDealGetInteger(t, DEAL_ENTRY) == DEAL_ENTRY_IN)
      {
         in = t;
         break;
      }
   }
   if(in == 0)
      return false;
   long magic = HistoryDealGetInteger(in, DEAL_MAGIC);
   if(!IsOurMagic(magic))
      return false;
   datetime placed = 0;
   for(int o = 0; o < HistoryOrdersTotal(); o++)
   {
      ulong t = HistoryOrderGetTicket(o);
      if(t == position)
      {
         placed = (datetime)HistoryOrderGetInteger(t, ORDER_TIME_SETUP);
         break;
      }
   }
   datetime opened = (datetime)HistoryDealGetInteger(in, DEAL_TIME);
   if(placed == 0)
      placed = opened;
   double inVolume = HistoryDealGetDouble(in, DEAL_VOLUME);
   double outVolume = HistoryDealGetDouble(deal, DEAL_VOLUME);
   double share = inVolume > 0.0 ? outVolume / inVolume : 1.0;
   double commission = HistoryDealGetDouble(deal, DEAL_COMMISSION) +
                       HistoryDealGetDouble(in, DEAL_COMMISSION) * share;
   double fee = HistoryDealGetDouble(deal, DEAL_FEE) + HistoryDealGetDouble(in, DEAL_FEE) * share;
   string side = (HistoryDealGetInteger(in, DEAL_TYPE) == DEAL_TYPE_BUY) ? "BUY" : "SELL";
   string line = StringFormat("%I64u,%I64u,%s,G%d,%s,%.2f,%s,%s,%s,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%s",
      deal, position, CsvSafe(HistoryDealGetString(in, DEAL_COMMENT)), (int)(magic - MAGIC_BASE), side,
      outVolume, IsraelText(placed), IsraelText(opened),
      IsraelText((datetime)HistoryDealGetInteger(deal, DEAL_TIME)),
      HistoryDealGetDouble(in, DEAL_PRICE), HistoryDealGetDouble(deal, DEAL_PRICE),
      HistoryDealGetDouble(in, DEAL_SL), HistoryDealGetDouble(in, DEAL_TP),
      HistoryDealGetDouble(deal, DEAL_SL), HistoryDealGetDouble(deal, DEAL_PROFIT),
      commission + fee, HistoryDealGetDouble(deal, DEAL_SWAP),
      DealReasonText(HistoryDealGetInteger(deal, DEAL_REASON)));
   AppendCsv(CLOSED_LOG,
             "deal,position,comment,group,side,lot,placed_israel,opened_israel,closed_israel," +
             "open_price,close_price,initial_sl,initial_tp,sl_at_close,profit,commission,swap,reason",
             line);
   return true;
}

void SyncClosedDeals()
{
   datetime now = TimeTradeServer();
   if(!HistorySelect(now - JOURNAL_LOOKBACK_DAYS * 86400, now + 86400))
      return;
   ulong deals[];
   ulong positions[];
   for(int d = 0; d < HistoryDealsTotal(); d++)
   {
      ulong t = HistoryDealGetTicket(d);
      if(t == 0)
         continue;
      long entry = HistoryDealGetInteger(t, DEAL_ENTRY);
      if(entry != DEAL_ENTRY_OUT && entry != DEAL_ENTRY_OUT_BY)
         continue;
      if(Journaled((long)t))
         continue;
      int n = ArraySize(deals);
      ArrayResize(deals, n + 1);
      ArrayResize(positions, n + 1);
      deals[n] = t;
      positions[n] = (ulong)HistoryDealGetInteger(t, DEAL_POSITION_ID);
   }
   int added = 0;
   for(int i = 0; i < ArraySize(deals); i++)
   {
      JournalClosedDeal(deals[i], positions[i]);
      // Remembered even when not ours, so other bots' deals are not re-read every minute.
      int n = ArraySize(jDeals);
      ArrayResize(jDeals, n + 1);
      jDeals[n] = (long)deals[i];
      added++;
   }
   if(added > 0)
      ArraySort(jDeals);
}

void WriteOpenSnapshot()
{
   string body = "kind,ticket,comment,group,side,lot,placed_israel,opened_israel,open_price,sl,tp,profit\n";
   for(int i = 0; i < PositionsTotal(); i++)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0)
         continue;
      long magic = PositionGetInteger(POSITION_MAGIC);
      if(!IsOurMagic(magic))
         continue;
      ulong id = (ulong)PositionGetInteger(POSITION_IDENTIFIER);
      datetime opened = (datetime)PositionGetInteger(POSITION_TIME);
      datetime placed = opened;
      if(HistoryOrderSelect(id))
         placed = (datetime)HistoryOrderGetInteger(id, ORDER_TIME_SETUP);
      body += StringFormat("position,%I64u,%s,G%d,%s,%.2f,%s,%s,%.2f,%.2f,%.2f,%.2f\n",
         id, CsvSafe(PositionGetString(POSITION_COMMENT)), (int)(magic - MAGIC_BASE),
         (PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY ? "BUY" : "SELL"),
         PositionGetDouble(POSITION_VOLUME), IsraelText(placed), IsraelText(opened),
         PositionGetDouble(POSITION_PRICE_OPEN), PositionGetDouble(POSITION_SL),
         PositionGetDouble(POSITION_TP), PositionGetDouble(POSITION_PROFIT) + PositionGetDouble(POSITION_SWAP));
   }
   for(int i = 0; i < OrdersTotal(); i++)
   {
      ulong ticket = OrderGetTicket(i);
      if(ticket == 0)
         continue;
      long magic = OrderGetInteger(ORDER_MAGIC);
      if(!IsOurMagic(magic))
         continue;
      long type = OrderGetInteger(ORDER_TYPE);
      bool isBuy = (type == ORDER_TYPE_BUY_LIMIT || type == ORDER_TYPE_BUY_STOP || type == ORDER_TYPE_BUY_STOP_LIMIT);
      body += StringFormat("order,%I64u,%s,G%d,%s,%.2f,%s,,%.2f,%.2f,%.2f,0\n",
         ticket, CsvSafe(OrderGetString(ORDER_COMMENT)), (int)(magic - MAGIC_BASE), (isBuy ? "BUY" : "SELL"),
         OrderGetDouble(ORDER_VOLUME_CURRENT), IsraelText((datetime)OrderGetInteger(ORDER_TIME_SETUP)),
         OrderGetDouble(ORDER_PRICE_OPEN), OrderGetDouble(ORDER_SL), OrderGetDouble(ORDER_TP));
   }
   WriteTextFile(JOURNAL_DIR + "open.tmp", body, true);
   FileMove(JOURNAL_DIR + "open.tmp", FILE_COMMON, OPEN_LOG, FILE_COMMON|FILE_REWRITE);
}

void SyncJournal()
{
   lastJournalSync = TimeCurrent();
   SyncClosedDeals();
   WriteOpenSnapshot();
}

// ---------------------------------------------------------------- Unfilled pending orders

void JournalUnfilled(const string line)
{
   AppendCsv(UNFILLED_LOG,
             "deleted_israel,placed_israel,age_hours,comment,group,ticket,type,entry,sl,tp,lot,reason", line);
}

// Deletes one of our unfilled pending orders and records it as a trade that was not executed.
bool DeleteUnfilled(const ulong ticket, const string reason)
{
   if(!OrderSelect(ticket))
      return false;
   long magic = OrderGetInteger(ORDER_MAGIC);
   datetime setup = (datetime)OrderGetInteger(ORDER_TIME_SETUP);
   long age = (long)TimeTradeServer() - (long)setup;
   string comment = OrderGetString(ORDER_COMMENT);
   string type = EnumToString((ENUM_ORDER_TYPE)OrderGetInteger(ORDER_TYPE));
   StringReplace(type, "ORDER_TYPE_", "");
   double price = OrderGetDouble(ORDER_PRICE_OPEN);
   double sl = OrderGetDouble(ORDER_SL);
   double tp = OrderGetDouble(ORDER_TP);
   double lot = OrderGetDouble(ORDER_VOLUME_CURRENT);
   if(!trade.OrderDelete(ticket))
   {
      if(TimeCurrent() - lastExpireLog >= 60)
      {
         lastExpireLog = TimeCurrent();
         PrintFormat("Unfilled order %I64u [%s] could not be deleted (%s): %u %s — retrying", ticket,
                     comment, reason, trade.ResultRetcode(), trade.ResultRetcodeDescription());
      }
      return false;
   }
   PrintFormat("Not executed (%s): deleted %s %I64u [%s] at %.2f after %.1f hours",
               reason, type, ticket, comment, price, age / 3600.0);
   JournalUnfilled(StringFormat("%s,%s,%.1f,%s,G%d,%I64u,%s,%.2f,%.2f,%.2f,%.2f,%s",
                                TimeToString(IsraelNow(), TIME_DATE|TIME_SECONDS),
                                IsraelText(setup),
                                age / 3600.0, comment, (int)(magic - MAGIC_BASE), ticket, type,
                                price, sl, tp, lot, reason));
   return true;
}

// A pending order that has not filled within InpPendingExpiryHours is a trade that never happened.
void ExpirePending()
{
   if(InpPendingExpiryHours <= 0)
      return;
   long limit = (long)InpPendingExpiryHours * 3600;
   for(int i = OrdersTotal() - 1; i >= 0; i--)
   {
      ulong ticket = OrderGetTicket(i);
      if(ticket == 0 || !IsOurMagic(OrderGetInteger(ORDER_MAGIC)))
         continue;
      if((long)TimeCurrent() - (long)OrderGetInteger(ORDER_TIME_SETUP) < limit)
         continue;
      DeleteUnfilled(ticket, "expired");
   }
}

// ---------------------------------------------------------------- Friday close

void WeekendClose()
{
   if(!InWeekendBlock())
      return;
   int closed = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0 || !IsOurMagic(PositionGetInteger(POSITION_MAGIC)))
         continue;
      if(trade.PositionClose(ticket, InpDeviation))
         closed++;
   }
   for(int i = OrdersTotal() - 1; i >= 0; i--)
   {
      ulong ticket = OrderGetTicket(i);
      if(ticket == 0 || !IsOurMagic(OrderGetInteger(ORDER_MAGIC)))
         continue;
      if(DeleteUnfilled(ticket, "friday_close"))
         closed++;
   }
   if(closed > 0 || TimeCurrent() - lastWeekendLog >= 600)
   {
      lastWeekendLog = TimeCurrent();
      PrintFormat("Weekend block: closed/deleted %d, no new trades until Monday 00:00 Israel", closed);
   }
}

// ---------------------------------------------------------------- Display

int OurPositions()
{
   int n = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket != 0 && IsOurMagic(PositionGetInteger(POSITION_MAGIC)))
         n++;
   }
   return n;
}

string OnOff(const bool value)
{
   return value ? "ON" : "off";
}

string SlotStatus(const int slot, const string label, const bool on, const double lot, const int strategy)
{
   int maxOpen = SlotMax(slot);
   return "G" + IntegerToString(slot) + " " + label + "  " + OnOff(on) +
          "  lot " + DoubleToString(lot, 2) +
          "  S" + IntegerToString(ClampStrategy(strategy)) +
          "  open " + IntegerToString(OpenTrades(slot)) + "/" +
          (maxOpen > 0 ? IntegerToString(maxOpen) : "unlimited") +
          "  next N" + IntegerToString(LastTradeNumber(slot) + 1) + "\n";
}

void ShowStatus()
{
   Comment(
      "Gold Trading — Chart Executor  [", (InpDryRun ? "DRY RUN" : "LIVE"), "]  account ", ACCOUNT, "\n",
      "Israel ", TimeToString(IsraelNow(), TIME_DATE|TIME_MINUTES),
      (InWeekendBlock() ? "  WEEKEND BLOCK" : ""), "\n",
      SlotStatus(1, "VIP   ", InpTrade1, InpLot1, InpStrat1),
      SlotStatus(2, "Pips  ", InpTrade2, InpLot2, InpStrat2),
      SlotStatus(3, "Kings ", InpTrade3, InpLot3, InpStrat3),
      SlotStatus(4, "Sniper", InpTrade4, InpLot4, InpStrat4),
      SlotStatus(5, "Samder", InpTrade5, InpLot5, InpStrat5),
      SlotStatus(6, "Bullet", InpTrade6, InpLot6, InpStrat6),
      SlotStatus(7, "Alpha ", InpTrade7, InpLot7, InpStrat7),
      SlotStatus(8, "AlphaF", InpTrade8, InpLot8, InpStrat8),
      SlotStatus(9, "ProTr ", InpTrade9, InpLot9, InpStrat9),
      SlotStatus(10, "Master", InpTrade10, InpLot10, InpStrat10),
      "open ", IntegerToString(OurPositions()), "  tracked ", IntegerToString(ArraySize(sKey)),
      "  guard ", IntegerToString(InpSafetyPips), " pips"
   );
}
