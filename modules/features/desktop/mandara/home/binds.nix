_: {
  wayland.windowManager.niri.settings.binds = {
    # Shell & UI
    "Mod+A".spawn = [
      "mandara"
      "msg"
      "launcher"
      "toggle"
    ];
    "Mod+X".spawn = [
      "mandara"
      "msg"
      "panel"
      "toggle"
      "clipboard"
    ];
    "Mod+Semicolon".spawn = [
      "mandara"
      "studio"
    ];
    "Mod+F1".spawn = [
      "mandara"
      "msg"
      "keybinds"
      "toggle"
    ];

    # Session
    "Mod+Shift+L".spawn = [
      "mandara"
      "msg"
      "lock"
    ];
    "Ctrl+Alt+Delete".spawn = [
      "mandara"
      "msg"
      "session"
      "menu"
      "toggle"
    ];

    # Screenshots
    "Print".spawn = [
      "mandara"
      "msg"
      "screenshot"
      "region"
    ];
    "Shift+Print".spawn = [
      "mandara"
      "msg"
      "screenshot"
      "pick-window"
    ];
    "Mod+Print".spawn = [
      "mandara"
      "msg"
      "screenshot"
      "screen"
    ];

    # Audio & media
    "XF86AudioRaiseVolume".spawn = [
      "mandara"
      "msg"
      "audio"
      "volume"
      "up"
    ];
    "XF86AudioLowerVolume".spawn = [
      "mandara"
      "msg"
      "audio"
      "volume"
      "down"
    ];
    "XF86AudioMute".spawn = [
      "mandara"
      "msg"
      "audio"
      "mute"
    ];
    "XF86AudioMicMute".spawn = [
      "mandara"
      "msg"
      "audio"
      "mic"
      "mute"
    ];
    "XF86AudioPlay".spawn = [
      "mandara"
      "msg"
      "media"
      "play-pause"
    ];
    "XF86AudioPause".spawn = [
      "mandara"
      "msg"
      "media"
      "play-pause"
    ];
    "XF86AudioNext".spawn = [
      "mandara"
      "msg"
      "media"
      "next"
    ];
    "XF86AudioPrev".spawn = [
      "mandara"
      "msg"
      "media"
      "previous"
    ];
  };
}
