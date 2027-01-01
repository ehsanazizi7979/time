# Daily Time Highlighter — MT5 Indicator

Highlights a **time period every day** on your MetaTrader 5 chart.
Attach it once, set a start/end time (e.g. `08:00 – 17:00`), and every day gets a colored block — past days, today, and a few days ahead.

Default: **Session 1 = 08:00–17:00, light blue, Monday–Friday.**

## Features

- **Up to 3 sessions** per chart (e.g. Asian / London / New York) — each with its own name, time and color
- **Overnight sessions** supported (e.g. `22:00 – 02:00`); `start == end` = full 24h
- **Weekday filter** — highlight only Mon–Fri, or any combination
- **Days back / forward** — how far into the past and future to draw
- **Today-only mode**, optional **border**, **session label**, and **vertical start/end lines**
- Full-height blocks that stay behind the candles and follow chart zoom/scroll
- Cleans up after itself when removed (optional)

> Times use **MT5 server time** (the time shown on your chart), not your local PC time.
> Check your broker's server time in the Market Watch / chart clock before setting hours.

## Install (2 minutes)

1. In MT5: **File → Open Data Folder**
2. Go to `MQL5/Indicators/` and copy **`DailyTimeHighlighter.mq5`** there
3. Open **MetaEditor** (F4) → Navigator → `Indicators` → right-click the file → **Compile** (F7)
   - You should see `0 errors, 0 warnings`
4. Back in MT5: drag **DailyTimeHighlighter** from the Navigator onto any chart
   - Or right-click chart → *Indicators List* → *Daily Time Highlighter* → OK
5. To change the time period: right-click chart → **Indicators List** → select it → **Properties (F7)** → *Inputs* tab → set `InpS1Start` / `InpS1End` → OK

No DLLs, no extra files. Works on any symbol and timeframe.

## Inputs

| Input | Default | Meaning |
|---|---|---|
| `InpS1Enabled` / `InpS2Enabled` / `InpS3Enabled` | `true` / `false` / `false` | Enable each session |
| `InpS1Name` … | `Session 1` … | Label text shown on top of each block |
| `InpS1Start` / `InpS1End` … | `08:00` / `17:00` | Start/end time, format `HH:MM` (server time) |
| `InpS1Color` … | light blue / yellow / pink | Block color |
| `InpDaysBack` | `30` | How many past days to highlight |
| `InpDaysForward` | `3` | How many future days to highlight (empty chart space) |
| `InpHighlightTodayOnly` | `false` | If `true`, only today is highlighted |
| `InpShowBorder` / `InpBorderStyle` / `InpBorderWidth` | `true` / Solid / `1` | Rectangle border |
| `InpShowLabel` | `true` | Show `Name HH:MM-HH:MM` on each block |
| `InpDrawVerticalLines` / `InpLineColor` / `InpLineStyle` | `false` / Gray / Dot | Vertical lines at start/end |
| `InpDeleteOnDeinit` | `true` | Delete blocks when indicator is removed |
| `InpMonday` … `InpSunday` | Mon–Fri `true`, Sat–Sun `false` | Weekday filter |

## Examples

**London session only (default):**
```
InpS1Enabled = true,  InpS1Start = 08:00, InpS1End = 17:00
InpS2Enabled = false, InpS3Enabled = false
```

**London + New York:**
```
Session 1: 08:00 – 17:00  (light blue)
Session 2: 13:00 – 22:00  (light yellow)  -> enable InpS2Enabled
```

**Asian + London + New York:**
```
Session 1: 00:00 – 08:00  (light pink)
Session 2: 08:00 – 17:00  (light blue)
Session 3: 13:00 – 22:00  (light yellow)
```

**Overnight (e.g. US night session):**
```
InpS1Start = 22:00, InpS1End = 02:00
```

**Only today, no label:**
```
InpHighlightTodayOnly = true, InpShowLabel = false
```

## Troubleshooting

- **No blocks visible?** Check: indicator is attached (F7 → Inputs), `InpDaysBack` ≥ 0, and at least one session is enabled with a valid `HH:MM` time. Look in the *Experts* tab for a time-format warning.
- **Wrong hours?** You're probably thinking in local time. Convert to **server time** (chart time). E.g. Frankfurt 08:00 local ≠ server 08:00 if your broker is GMT+2/GMT+3.
- **Blocks look pale / hard to see?** Change the session color to a stronger one (e.g. `clrLightBlue` → `clrDodgerBlue`). MT5 rectangle fill uses the same color for fill + border.
- **Too many objects?** Lower `InpDaysBack` (e.g. 30 → 10). Each day × session creates 1 rectangle (+ label/lines if enabled).

## Files

- `DailyTimeHighlighter.mq5` — the indicator (single file, copy to `MQL5/Indicators/` and compile)

## License

MIT — free to use and modify.
