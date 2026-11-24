# JOVX Admin v0.12.11 — Push Ready

- Registers Admin FCM tokens with a dedicated `admin` app scope.
- New grocery/store orders can now target Admin devices without leaking to Member/Courier installs.
- Foreground operational alerts use high-priority local channels.
- Logout invalidates the Admin device token.
- Firebase configuration is package-gated; missing config cannot block Admin startup.

Static source/ZIP checks only in the assistant environment; Android/Flutter build still needs a Flutter SDK/device.
