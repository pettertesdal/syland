-- hl.env() must run before the display server initializes (per Hyprland's
-- own docs) so the value propagates to everything Hyprland subsequently
-- launches — including exec-once/hl.on("hyprland.start", ...) processes.
-- This is the actual fix for "qs works when I run it manually from a
-- terminal, but not on autostart after reboot": .zshrc's PATH export only
-- applies to interactive shells, never to autostart-launched processes.
--
-- If you use uwsm to launch Hyprland, put this in ~/.config/uwsm/env
-- instead (export PATH=...) — uwsm users are advised against setting
-- environment variables directly in hyprland.lua.
hl.env("PATH", os.getenv("HOME") .. "/.local/share/syland/bin:" .. (os.getenv("PATH") or ""))

-- Border colors come from syland-theme-apply, which writes this file and
-- then runs `hyprctl reload config-only` (the only live-reload primitive
-- that actually works here — `hyprctl keyword` errors with "can't work
-- with non-legacy parsers" on this Lua-config setup, confirmed live).
-- Loaded into the single hl.config() call below rather than a second call
-- from a separate file: unverified whether hl.config merges keys across
-- calls or replaces the whole `general` table, and a second call risks
-- silently wiping gaps_in/gaps_out/border_size.
local themeOk, theme = pcall(dofile, os.getenv("HOME") .. "/.config/syland/themes/hyprland.generated.lua")
if not themeOk then
    theme = { ["col.active_border"] = "rgba(89b4faff)", ["col.inactive_border"] = "rgba(313244ff)" }
end

-- CONFIRMED patterns (hl.config nested tables, hl.on autostart) — verified
-- against Hyprland's official example config and wiki as of this writing.
hl.config({
    general = {
        gaps_in = 4,
        gaps_out = 36,
        border_size = 1,
        ["col.active_border"] = theme["col.active_border"],
        ["col.inactive_border"] = theme["col.inactive_border"],
    },
    decoration = {
        rounding = 0,
	inactive_opacity = 0.7,
    },
    input = {
        kb_layout = "no",
        follow_mouse = 1,
    },
    -- Confirmed real on this installed Hyprland version via
    -- `hyprctl getoption cursor:hide_on_key_press` before adding this --
    -- hides the cursor the instant a key is pressed, showing it again
    -- on the next mouse move.
    cursor = {
        hide_on_key_press = true,
    },
})

-- CONFIRMED: field is `output` (a string), not `name` — fixed after your
-- real error output. Run `hyprctl monitors` to get your actual output name
-- (e.g. "eDP-1") and use that instead of a wildcard once you know it —
-- explicit is safer than guessing at wildcard syntax.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
-- Matched by desc, not connector name -- DP-6/DP-7 are MST-assigned and
-- swap which physical monitor they refer to between reconnects.
-- Both externals capped (test): Hyprland's own log showed "failed to
-- commit: No space left on device" on the atomic DRM request -- real
-- MST link bandwidth exhaustion, not a mode/firmware issue. Capping
-- just the Odyssey wasn't enough on its own; cutting the ultrawide's
-- mode too to see if the combined budget then fits.
hl.monitor({ output = "desc:Samsung Electric Company LC27G7xT", mode = "2560x1440@60", position = "auto", scale = 1 })
hl.monitor({ output = "desc:Samsung Electric Company LC34G55T", mode = "preferred", position = "auto", scale = 1 })

hl.on("hyprland.start", function()
    -- config/hyprland-session.nix's own reason for existing. tesdap's own
    -- session now starts unauthenticated (autologin, no greeter/PAM
    -- gate), so the lock has to be the very first thing to engage,
    -- ahead of awww/qs/mako below, to keep the window where the
    -- compositor is up but unlocked as close to zero as possible.
    -- `systemctl --user start` on an already-active unit is a no-op, so
    -- this is always safe to call unconditionally.
    hl.exec_cmd("systemctl --user start syland-lock.service")
    -- The actual Plymouth splash teardown -- deliberately issued here,
    -- not any earlier: config/hyprland-session.nix's own ExecStartPre
    -- only `plymouth deactivate`s (stops the splash repainting, doesn't
    -- release the display) right as Hyprland starts, and is `Before=`
    -- the real plymouth-quit(-wait).service units so those can't race
    -- ahead of Hyprland even existing -- but neither of those control
    -- the fine-grained timing of *this* moment, right after the lock
    -- surface is confirmed up, which is what actually keeps the splash
    -- up until there's nothing unlocked left to see under it. --wait,
    -- not bare "quit" -- confirmed live (journalctl -b -1 +
    -- systemd-coredump) that bare "plymouth quit" is non-blocking and
    -- can race whatever runs right after it for the display.
    hl.exec_cmd("plymouth quit --wait")
    -- Started here rather than via home-manager's services.awww systemd
    -- unit -- see home/wallpaper.nix for why that never actually fires
    -- on this system. Before qs/quickshell so the daemon is already up
    -- if anything ends up calling `awww img` early.
    hl.exec_cmd("awww-daemon")
    -- Redirected to a persistent (~/.cache, not tmpfs) log file, appended
    -- across restarts -- the main shell isn't systemd-managed (unlike
    -- syland-lock.service, whose own stdout/stderr already lands in
    -- journalctl for free), so its own console.log output previously had
    -- nowhere durable to go at all. Confirmed live this is a real gap,
    -- not a hypothetical one: diagnosing a stuck-lock-overlay bug needed
    -- exactly this output, and by the time recovery required a reboot,
    -- it was gone for good (only living in /run/user, tmpfs). A leading
    -- timestamp marker per start, not per line -- good enough to
    -- correlate against journalctl's own timestamped syland-lock.service
    -- output by sequence, without needing a per-line `ts`-style wrapper.
    hl.exec_cmd("bash -c 'echo \"--- $(date -Is) ---\" >> ~/.cache/qs.log; exec qs >> ~/.cache/qs.log 2>&1'")
    hl.exec_cmd("mako")
    -- hypridle.service exists (home/hypridle.nix generates its config
    -- and unit file) but isn't auto-started -- same
    -- graphical-session.target-never-activates issue as awww above, see
    -- home/hypridle.nix's own comment. `systemctl --user start` on an
    -- already-running unit is a no-op, so this is safe to run every
    -- Hyprland start regardless of whether it's already up.
    hl.exec_cmd("systemctl --user start hypridle.service")
    -- Hidden on its own special workspace (home/hypr/layerrules.lua's
    -- own window rule) until SUPER+E -- runs the whole session so
    -- new-mail notifications fire regardless of whether the window is
    -- ever shown, same reasoning as the dev terminal's own
    -- always-running-in-the-background special workspace.
    --
    -- A short delay first, not immediate like the other hooks above --
    -- confirmed live that launching immediately at hyprland.start sent
    -- Thunderbird to the normal default workspace instead of
    -- special:mail, even though the exact same window rule (class is
    -- really "thunderbird", confirmed live) correctly routes it once
    -- Hyprland's already been running a while. Reads as a cold-start
    -- race between this hook firing and window rules being fully
    -- registered, not a rule-matching problem -- not root-caused
    -- further than that, so if this still races on some boots, the
    -- delay may need to grow rather than something here being wrong.
    hl.exec_cmd("bash -c 'sleep 2 && exec thunderbird'")
end)
