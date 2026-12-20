{ ... }:
{
  # xdg.portal.enable is required by this (asserted by the flatpak module
  # itself) -- already true unconditionally via config/graphical.nix's
  # programs.hyprland.enable, so nothing to add here for that.
  services.flatpak.enable = true;
}
