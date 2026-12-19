# Smart EA Trader — Exness Forex Demo Starter

## Current configuration
- Broker target: Exness (broker connection is not implemented in this starter)
- Intended account: Demo, example balance $500
- Default symbols: EURUSD, GBPUSD, USDJPY, AUDUSD, NZDUSD, USDCAD, USDCHF
- Timeframe: M15
- Signal placeholder: 9/21 EMA crossover
- Lot sizing: manual or risk-percent calculation
- Default risk input: 1% per trade (configurable)
- Stop Loss / Take Profit inputs, one-position-per-symbol default, daily closed-loss entry guard, and margin check.

## Included
- `ea/SmartEAStarter.mq5`: MQL5 Expert Advisor source.
- `app/`: dark Android-friendly installable-web-app prototype. Settings are local only.
- `bridge/README.txt`: secure bridge design requirements.

## Important limitations
1. This EMA crossover is a starter strategy, not a recreation of the uploaded video. The video did not establish exact entry/exit rules.
2. This is not a compiled `.ex5`, APK, live broker connection, or connected VPS service.
3. Exness account types and symbol names can differ. Check Market Watch and replace the input symbols with the exact names available in your account. Do not assume every pair is enabled on every account.
4. The daily loss guard blocks new entries after its threshold; it does not automatically close existing positions.
5. Risk-based lot sizing estimates loss using broker-provided tick values and the configured stop distance. Validate symbol specifications and order sizes in Strategy Tester and demo.
6. A 1% risk setting is only a configurable test starting point, not a guarantee or recommendation. Leverage magnifies exposure and does not cap losses.
7. Custom MQL5 EAs run in desktop MT5 on Windows or a Windows VPS, not directly inside MT5 Android.
8. The phone dashboard does not connect to MT5 or place/control trades yet. Never enter broker passwords into this prototype.

## Install and test on Windows later (demo only)
1. Install MT5 from Exness on Windows and log in to your Exness demo account.
2. In MT5 press F4 to open MetaEditor.
3. Put `SmartEAStarter.mq5` in `MQL5/Experts/` (use File > Open Data Folder to locate it).
4. Compile in MetaEditor. Resolve any compiler errors before use.
5. In MT5, refresh Navigator > Expert Advisors, open a demo chart, attach the EA, and enable Algo Trading.
6. Confirm exact symbol names in Market Watch. Edit `InpSymbols` as needed.
7. Run Strategy Tester and then forward-test on demo. Inspect Experts and Journal logs.

## Android dashboard prototype
Host the `app` folder on a trusted HTTPS static host, open its URL in Android Chrome, then choose Add to Home screen. This creates a home-screen web app, not an APK. Local settings are not synchronized with MT5.

## Next engineering milestone
Build and security-test a Windows VPS bridge with authenticated HTTPS, read-only account/position reporting first, then carefully allowlisted controls. Never expose MT5 credentials or an unauthenticated trading API to the internet.
