# Bridge is intentionally a placeholder, not a live trading API.
# Do not expose MT5 terminals or trading credentials directly to the public internet.
# Production bridge requirements:
# - Windows VPS running MT5 and the EA
# - authenticated HTTPS API (short-lived tokens, TLS, rate limits)
# - read-only account/position endpoints initially
# - allowlisted settings commands; explicit pause/stop control
# - audit log, replay protection, and server-side risk limits
# - never accept broker passwords from the Android app
#
# This folder is a design note only. Live broker connectivity is not implemented.
