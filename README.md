# Gold Trading — Chart Executor

Execution service for the gold-trading desk: one MT5 Expert Advisor, no extra process. It does not listen to Telegram and does not build reports.

| Service | Role |
|---|---|
| [Telegram Group Listener](https://github.com/aryOZby/gold-signal-listener) | Listen to groups by chat id and hand off each recognized signal |
| **Chart Executor** (this repo) | Read those signals on the MT5 chart and trade them |
| [Monthly Reports](https://github.com/aryOZby/gold-trading-reports) | Build monthly Excel tables per group and email them |

The EA sits on a gold chart (`XAUUSD`, `XAUUSD.s`, …) and trades the chart symbol. Its Inputs are the operator controls for each group:

- **Trade** — on/off for opening positions
- **Lot** — volume per position
- **Strategy** — playbook `1`–`6`
- **Chat id** — the Telegram group feeding that slot
- **Max open trades** — how many of that group's trades may run at once; `0` means unlimited

Changes apply as soon as you press OK in Inputs.

A trade is one signal opened with one strategy; all of its positions count as that one trade while any of them is still open or pending.

## Order comment

Every position and order carries the comment `S<strategy>|G<group>|N<number>|tp<row>`, for example `S1|G2|N14|tp5`: strategy 1, slot 2 (Technical Pips), the 14th trade of that group this month, and the leg aimed at the 5th TP row of the signal. All legs of a trade share S, G, and N. Numbering is per group and restarts at `N1` on the first of each month (Israel time). Counters live in `Common\Files\gt_count\<account>\`.

## Hand-off

The listener writes each signal to MT5 `Common\Files\gt_signals\<chat_id>_<message_id>.json`. The EA picks it up within a fraction of a second and records what it did under its own account number: a copy in `gt_signals\done\<account>\` (opened, or logged in dry run) or `gt_signals\skipped\<account>\` (Trade off, stale, weekend, invalid). The signal itself stays in `gt_signals\` for a day, so every terminal on the machine — for example a demo and a live account side by side — trades it with its own Inputs. A signal already recorded for this account is never handled twice.

Counters (`gt_count\<account>\`), breakeven tracking (`gt_state\<account>\`), and the journal (`gt_journal\<account>\`) are kept per account as well.

## Follow-up messages

When the group writes about a signal it already posted, the listener sends an update file (`"type": "update"`) naming that signal, and the EA applies it to that signal's positions and orders only:

| Group message (examples) | Action | What the EA does |
|---|---|---|
| `Mistake SL 3557`, `SL MOVE 3563`, `New TP3 3530`, an edited signal | `levels` | Moves the SL of every leg and the TP of the matching `tp<row>` legs. The breakeven trigger follows its TP row. Max SL distance applies, measured from each leg's entry. An SL already at entry or in profit is never moved back into a loss. If price is already past the new SL or TP, the leg is closed. |
| `Move SL to entry`, `SL to BE` | `breakeven` | Same as the strategy breakeven, right away. |
| `Close now`, `Close all trades` | `close` | Closes the positions and deletes the waiting orders. |
| `Cancel the limit`, `Delete pending orders` | `cancel` | Deletes the waiting orders; open positions stay. |

Status lines such as `TP1 HIT 30+ PIPS` or `I'M STILL HOLDING` are not updates. An update for a signal this account did not open is recorded in `skipped\<account>\`.

## Strategies

| # | Entry | Positions | Take-profits | Move SL to entry |
|---|---|---|---|---|
| 1 | Market | 3 | Last 3 TP rows | After the 3rd TP from the end |
| 2 | Limit at first header price | One per TP row | Every TP row | After the first TP |
| 3 | Always pending at first header price | One per TP row | Every TP row | After the first TP |
| 4 | Market | 3 | Last 3 TP rows | After the 3rd TP from the end |
| 5 | Market | 3 | Last 3 TP rows | After the 3rd TP from the end |
| 6 | Market | 1 | The TP row (last row if there are several) | — (single position) |
| 8 | Market | 2 | Last 2 TP rows (`XAUUSD SELL 3630 OR 3633`, `TP¹`…`TP⁶`, `SL_3642`) | After the 2nd TP from the end |
| 9 | Market | 2 | Last 2 TP rows (strategy 1 with 2 positions instead of 3, to compare the two) | After the 2nd TP from the end |

All legs share the signal SL. In strategy 2 a limit leg becomes a market order when price is already at or past the entry. Strategy 3 never does: it places a limit when price still has to come to the entry, and a stop order at the entry when price is already better, so every leg opens at the signal price. Only when price is within the broker's minimum stop distance of the entry does it open at market.

## Chart slots

| Slot | Group | Chat id | Magic |
|---|---|---|---|
| 1 | VIP SIGNALS ROOM (LIFETIME) | -1002001216034 | 270101 |
| 2 | Technical Pips | -1001569906975 | 270102 |
| 3 | profit__kings | -1002984909577 | 270103 |
| 4 | GOLD SNIPER | -1001754381715 | 270104 |
| 5 | Trade With Samder | -1002366136201 | 270105 |
| 6 | GOLD BULLET SIGNALS | -1003186082440 | 270106 |
| 7 | Alphabet Free (@AlphabetForex) | -1002192816520 | 270107 |
| 9 | Professional Traders Paid | -1001176502669 | 270109 |
| 10 | Trading Master | -1001343378575 | 270110 |

Slot 8 is not used: it has no Inputs and receives no signals; slots 9 and 10 keep their numbers and magics.

## Trade journal

For the reporting service the EA keeps three CSV files in `Common\Files\gt_journal\<account>\`, all times in Israel time:

| File | Content |
|---|---|
| `closed.csv` | One row per closing deal: comment, group, side, lot, placed / opened / closed time, open and close price, initial SL/TP, SL at close, profit, commission, swap, broker close reason. Rebuilt from the broker history every minute (40-day look-back), so closes that happened while MT5 was down are added later. |
| `open.csv` | Snapshot of running positions and pending orders, rewritten every minute. |
| `unfilled.csv` | Pending orders deleted without filling, with the reason. |

## Protections

They only touch positions and orders with this EA's magics.

| Protection | Behaviour |
|---|---|
| TP1 before fill | If price reaches the signal's TP1 while any of its pending orders is still waiting, every pending order of that signal is deleted and recorded as not executed. A signal posted with price already past TP1 only counts once price has been back on the entry side of TP1. |
| Breakeven | Once at least one leg has filled, when price touches the strategy's breakeven TP, every open leg of that signal gets SL = its entry price and any unfilled order is deleted. If the broker refuses the stop, the leg is closed. Tracking survives EA restarts (`gt_state\<account>\`). |
| SL too far | A signal SL more than `Max SL distance` (default 300 pips, 30.00 on XAUUSD) from where the order opens — the market price for market entries, the order price for pending ones — is capped to that distance, or the signal is skipped when `Beyond max SL` is set to skip. Guards against a mistyped SL (3657 for 3557). `0` turns it off. |
| Duplicate signal | A signal from the same group with the same side and entry zone (each end within `Duplicate pips`, default 50 = 5.00 on XAUUSD; `0` = exact) as one this account opened within `Duplicate hours` (default 24) is never opened again, even when its SL or TPs differ or the first trade has already closed. Groups often delete a mistyped signal and post it again within seconds, so while the first trade is still open the re-post's SL and TPs are applied to it, the same way as a follow-up `levels` update (max SL distance applies; an SL at entry or in profit is not moved back). The same happens, whatever the entry zone, when the listener saw the group delete the first signal (`replaces` in the signal file). Follow-ups that reply to the re-post act on the first trade's legs. Other signals of that group and other groups open as usual. Opened signals are listed in `gt_state\<account>\opened.csv`. `0` turns it off. |
| Same chat id twice | Signals of a chat go to the first slot with that Chat id. A later slot with the same Chat id receives nothing; the EA raises an alert when it starts and the chart line of that slot says so until its Chat id is fixed in Inputs. |
| Missing SL/TP | A position without SL or TP for more than 5 seconds gets SL and TP 50 pips (5.00 on XAUUSD) from its open price. If price is already beyond that stop, the position is closed. |
| Friday close | From Friday 23:30 Israel time until Monday 00:00 Israel, all positions are closed, pending orders deleted, and new signals are refused. Israel summer/winter time is calculated in the EA. |
| Stale signals | Signals older than 5 minutes are not opened. |
| Unfilled orders | A pending order still waiting after 12 hours is deleted. Every deleted pending order — expired, TP1 before fill, removed at breakeven, or removed at the Friday close — is recorded as not executed in `Common\Files\gt_journal\<account>\unfilled.csv` with its comment, prices, lot, and reason. |
| Dry run | Signals are logged in the Experts tab and no orders are sent. The guard and Friday close still run. |

Distances, times, and the age limit are EA Inputs.

## Setup

1. In the listener `config.yaml`, set `paths.outbox_dir` to `C:\Users\Administrator\AppData\Roaming\MetaQuotes\Terminal\Common\Files\gt_signals` and restart the listener.
2. Copy `mt5/GoldChartExecutor.mq5` to the terminal's `MQL5\Experts`, compile with F7, and attach it to a gold chart with Algo Trading allowed.
3. Enable Trade for the groups you want in Inputs.
