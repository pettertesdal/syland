# Thunderbird's "drop a file in extensions/" sideloading technique
# (confirmed live: placed correctly, survived a restart, but never
# showed up in extensions.json at all -- no error, just silently
# ignored) no longer works on modern Thunderbird. Mozilla locked that
# down the same way Firefox did. The mechanism that's still actually
# supported is the Enterprise Policy Engine's ExtensionSettings,
# force-installing a real packaged .xpi via a file:// URL (confirmed
# against Mozilla's own enterprise policy docs) -- this is system-level
# (/etc), not something home-manager alone can place, so it lives here
# rather than in home/theme-apply.nix (which still owns building the
# actual .xpi itself -- see that file's own render_thunderbird).
{ ... }:

{
  environment.etc."thunderbird/policies/policies.json".text = builtins.toJSON {
    policies = {
      ExtensionSettings = {
        "syland-theme@tesdap.syland" = {
          installation_mode = "force_installed";
          install_url = "file:///home/tesdap/.config/syland/themes/thunderbird-theme.xpi";
        };
      };
    };
  };
}
