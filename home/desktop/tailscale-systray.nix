# Official Tailscale tray icon. home-manager's unit is wanted by
# graphical-session.target, so it starts with every graphical login.
_: {
  services.tailscale-systray = {
    enable = true;
    theme = "dark:nobg";
  };
}
