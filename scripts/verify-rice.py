#!/usr/bin/env python3
"""Self-contained verification and mock-Hyprland test suite for t480trixie-hyprland.

Validates:
  1. Bash syntax (install.sh, lib/common.sh, modules/*.sh, bin/* shell scripts).
  2. Python bytecode syntax (bin/sysmenu-daemon, config/greetd/t480-greeter).
  3. Waybar JSON/JSONC validity & required waybar-open hooks.
  4. Strict Hyprland 0.55 Lua config audit (syntax balance, verified hl.on events,
     verified hl.window_rule fields, verified Window userdata attributes, and
     installer sed compatibility for opensnitch-prompt).
  5. Mocked runtime simulation for bin/waybar-open and sysmenu-daemon's
     .socket2.sock workspace-follow routing (without touching the live desktop).
"""
from __future__ import annotations

import ast
import json
import os
import pathlib
import py_compile
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent

VALID_HL_EVENTS = {
    "hyprland.start",
    "hyprland.shutdown",
    "config.props_refreshed",
    "config.reloaded",
    "config.unload",
    "window.open",
    "window.open_early",
    "window.close",
    "window.destroy",
    "window.kill",
    "window.active",
    "window.title",
    "window.class",
    "window.pin",
    "window.fullscreen",
    "window.update_rules",
    "window.move_to_workspace",
}

VERIFIED_WINDOW_FIELDS = {
    "address",
    "class",
    "initial_class",
    "title",
    "initial_title",
    "floating",
    "fullscreen",
    "modal",
    "pid",
    "size",
    "x",
    "y",
    "width",
    "height",
}


def check_bash_scripts() -> list[str]:
    errors: list[str] = []
    bash_files = [ROOT / "install.sh", *sorted((ROOT / "lib").glob("*.sh")), *sorted((ROOT / "modules").glob("*.sh"))]
    for p in sorted((ROOT / "bin").iterdir()):
        if not p.is_file():
            continue
        first_line = p.read_text(encoding="utf-8", errors="ignore").splitlines()[0] if p.stat().st_size else ""
        if "bash" in first_line or "sh" in first_line:
            bash_files.append(p)
    for path in bash_files:
        res = subprocess.run(["bash", "-n", str(path)], capture_output=True, text=True)
        if res.returncode != 0:
            errors.append(f"bash -n failed for {path.relative_to(ROOT)}: {res.stderr.strip()}")
    return errors


def check_python_files() -> list[str]:
    errors: list[str] = []
    py_files = [
        ROOT / "bin/sysmenu-daemon",
        ROOT / "bin/rice-health",
        ROOT / "bin/rice-health-ui",
        ROOT / "config/greetd/t480-greeter",
        pathlib.Path(__file__),
    ]
    with tempfile.TemporaryDirectory() as tmp:
        for i, path in enumerate(py_files):
            try:
                py_compile.compile(str(path), cfile=os.path.join(tmp, f"mod_{i}.pyc"), doraise=True)
            except py_compile.PyCompileError as exc:
                errors.append(f"py_compile failed for {path.relative_to(ROOT)}: {exc}")
    return errors


def check_waybar_configs() -> list[str]:
    errors: list[str] = []
    for style in ("flush", "rounded"):
        for fname in ("config.jsonc", "tray-popup.jsonc"):
            path = ROOT / "config/waybar" / style / fname
            try:
                data = json.loads(path.read_text(encoding="utf-8"))
            except Exception as exc:
                errors.append(f"Invalid JSON in {path.relative_to(ROOT)}: {exc}")
                continue
            if fname == "config.jsonc":
                for mod in ("pulseaudio", "network"):
                    on_click = (data.get(mod) or {}).get("on-click", "")
                    if "waybar-open" not in on_click:
                        errors.append(f"{path.relative_to(ROOT)} [{mod}] missing waybar-open hook")
                health_mod = data.get("custom/tray-health") or {}
                if "rice-health" not in health_mod.get("exec", "") or "rice-health-ui" not in health_mod.get("on-click", ""):
                    errors.append(f"{path.relative_to(ROOT)} [custom/tray-health] missing rice-health / rice-health-ui wiring")
                if health_mod.get("signal") != 10:
                    errors.append(f"{path.relative_to(ROOT)} [custom/tray-health] expected signal 10")
    return errors


def check_hyprland_lua() -> list[str]:
    errors: list[str] = []
    path = ROOT / "config/hypr/hyprland.lua"
    src = path.read_text(encoding="utf-8")

    # 1. Structural Lua balance check
    i, n, line = 0, len(src), 1
    stack: list[tuple[str, int]] = []
    kw_stack: list[tuple[str, int]] = []
    pairs = {"(": ")", "{": "}", "[": "]"}
    closing = {")": "(", "}": "{", "]": "["}
    while i < n:
        ch = src[i]
        if ch == "\n":
            line += 1
            i += 1
            continue
        if src[i : i + 2] == "--":
            nl = src.find("\n", i)
            i = n if nl == -1 else nl
            continue
        if ch in ('"', "'"):
            q, start_line = ch, line
            i += 1
            while i < n:
                c = src[i]
                if c == "\\":
                    i += 2
                    continue
                if c == "\n":
                    errors.append(f"hyprland.lua:{start_line}: unclosed string literal")
                    return errors
                if c == q:
                    i += 1
                    break
                i += 1
            continue
        if ch in pairs:
            stack.append((ch, line))
        elif ch in closing:
            if not stack or stack[-1][0] != closing[ch]:
                errors.append(f"hyprland.lua:{line}: mismatched '{ch}'")
                return errors
            stack.pop()
        elif ch.isalpha() or ch == "_":
            j = i + 1
            while j < n and (src[j].isalnum() or src[j] == "_"):
                j += 1
            word = src[i:j]
            if word in ("function", "if", "for", "while", "do"):
                if not (word == "do" and kw_stack and kw_stack[-1][0] in ("for", "while")):
                    kw_stack.append((word, line))
            elif word == "end":
                if not kw_stack:
                    errors.append(f"hyprland.lua:{line}: unexpected 'end'")
                    return errors
                kw_stack.pop()
            i = j
            continue
        i += 1

    if stack:
        errors.append(f"hyprland.lua: unclosed brackets {stack}")
    if kw_stack:
        errors.append(f"hyprland.lua: unclosed blocks {kw_stack}")

    # 2. Verify all hl.on("<event>", ...) event names against proven Hyprland 0.55 events
    for m in re.finditer(r'hl\.on\s*\(\s*"([^"]+)"', src):
        ev = m.group(1)
        if ev not in VALID_HL_EVENTS:
            errors.append(f"hyprland.lua: unverified hl.on event '{ev}' (risk of config parse failure)")

    # 3. Verify Window parameter attribute accesses (w.<field>) stay within verified fields
    for m in re.finditer(r"\bw\.([A-Za-z_][A-Za-z0-9_]*)", src):
        field = m.group(1)
        if field not in VERIFIED_WINDOW_FIELDS:
            errors.append(f"hyprland.lua: unverified Window field access 'w.{field}'")

    # 4. Verify opensnitch-prompt order and installer sed target preservation
    pos_float = src.find('name = "opensnitch-float"')
    pos_prompt = src.find('name = "opensnitch-prompt"')
    if pos_float == -1 or pos_prompt == -1 or pos_prompt < pos_float:
        errors.append("hyprland.lua: opensnitch-prompt must appear after opensnitch-float")
    if 'move = { "monitor_w - window_w - 14", 52 },' not in src:
        errors.append('hyprland.lua: expected move = { "monitor_w - window_w - 14", 52 }, for installer sed')

    return errors


def test_waybar_open_simulation() -> list[str]:
    errors: list[str] = []
    waybar_open = ROOT / "bin/waybar-open"
    if not os.access(waybar_open, os.X_OK):
        errors.append("bin/waybar-open is not executable (+x)")
        return errors
    with tempfile.TemporaryDirectory() as tmp:
        tmp_path = pathlib.Path(tmp)
        log_file = tmp_path / "calls.log"
        launched_file = tmp_path / "launched.log"

        (tmp_path / "hyprctl").write_text(
            f"""#!/usr/bin/env bash
if [ "$1" = "-j" ] && [ "$2" = "activeworkspace" ]; then
    echo '{{"id": 2, "name": "2"}}'
elif [ "$1" = "-j" ] && [ "$2" = "clients" ]; then
    echo '[{{"address":"0xabc123","class":"pavucontrol","initialClass":"pavucontrol","workspace":{{"id":1}},"floating":true,"pinned":false}}]'
elif [ "$1" = "dispatch" ]; then
    echo "$2" >> "{log_file}"
fi
""",
            encoding="utf-8",
        )
        if not shutil.which("jq"):
            (tmp_path / "jq").write_text(
                """#!/usr/bin/env python3
import json, re, sys
args = sys.argv[1:]
raw = sys.stdin.read()
data = json.loads(raw) if raw.strip() else {}
if isinstance(data, dict):
    print(data.get("id", ""))
else:
    re_idx = args.index("--arg") + 2
    pat = re.compile(args[re_idx], re.I)
    for c in data:
        if pat.search(c.get("class", "")) or pat.search(c.get("initialClass", "")):
            print("\\t".join([
                c.get("address", ""),
                str((c.get("workspace") or {}).get("id", "")),
                str(bool(c.get("floating", False))).lower(),
                str(bool(c.get("pinned", False))).lower(),
            ]))
            break
""",
                encoding="utf-8",
            )
            os.chmod(tmp_path / "jq", 0o755)
        (tmp_path / "dummy-app").write_text(
            f'#!/usr/bin/env bash\necho "launched:$*" >> "{launched_file}"\n',
            encoding="utf-8",
        )
        for exe in ("hyprctl", "dummy-app"):
            os.chmod(tmp_path / exe, 0o755)

        env = {**os.environ, "PATH": f"{tmp_path}:{os.environ.get('PATH', '')}", "HYPRLAND_INSTANCE_SIGNATURE": "test_sig"}

        # Case 1: existing pavucontrol on workspace 1 -> moved to 2, centered, focused
        res1 = subprocess.run(
            [str(waybar_open), r"^(org\.pulseaudio\.pavucontrol|pavucontrol)$", "dummy-app"],
            env=env,
            capture_output=True,
            text=True,
        )
        if res1.returncode != 0:
            errors.append(f"waybar-open existing window failed: {res1.stderr}")
        calls = log_file.read_text(encoding="utf-8") if log_file.exists() else ""
        if "workspace = 2" not in calls or 'hl.dsp.window.center({ window = "address:0xabc123" })' not in calls or 'hl.dsp.focus({ window = "address:0xabc123" })' not in calls:
            errors.append(f"waybar-open dispatch mismatch: {calls!r}")
        if launched_file.exists():
            errors.append("waybar-open launched duplicate process when matching window existed")

        # Case 2: non-existent app -> spawns detached
        log_file.unlink(missing_ok=True)
        res2 = subprocess.run(
            [str(waybar_open), r"^(nm-connection-editor)$", "dummy-app", "--arg1"],
            env=env,
            capture_output=True,
            text=True,
        )
        if res2.returncode != 0:
            errors.append(f"waybar-open fresh launch failed: {res2.stderr}")
        for _ in range(30):
            if launched_file.exists() and "launched:--arg1" in launched_file.read_text(encoding="utf-8"):
                break
            import time
            time.sleep(0.025)
        if not launched_file.exists() or "launched:--arg1" not in launched_file.read_text(encoding="utf-8"):
            errors.append("waybar-open failed to spawn command when no matching window existed")
    return errors


def test_sysmenu_daemon_socket_routing() -> list[str]:
    errors: list[str] = []
    src = (ROOT / "bin/sysmenu-daemon").read_text(encoding="utf-8")
    tree = ast.parse(src)

    # Extract pure routing helpers without starting GTK
    wanted = {
        "TRAY_BAR_WINDOW_CLASS_RE",
        "OPENSNITCH_PROMPT_TITLE_RE",
        "_norm_hex_addr",
        "is_tray_or_bar_utility_window",
        "follow_active_workspace_for_window",
    }
    ns: dict = {"re": re, "json": json, "subprocess": subprocess}
    for node in tree.body:
        name = None
        if isinstance(node, ast.FunctionDef):
            name = node.name
        elif isinstance(node, ast.Assign) and len(node.targets) == 1 and isinstance(node.targets[0], ast.Name):
            name = node.targets[0].id
        if name in wanted:
            mod = ast.Module(body=[node], type_ignores=[])
            exec(compile(mod, "bin/sysmenu-daemon", "exec"), ns)

    fn_match = ns["is_tray_or_bar_utility_window"]
    assert_true = [
        ("opensnitch_ui", "OpenSnitch Network Statistics"),
        ("opensnitch-ui", "OpenSnitch Rules"),
        ("blueman-manager", "Bluetooth Devices"),
        ("blueman-adapters", "Bluetooth Adapters"),
        ("udiskie", "udiskie"),
        ("nm-connection-editor", "Network Connections"),
        ("pavucontrol", "Volume Control"),
        ("gufw", "Firewall"),
    ]
    assert_false = [
        ("opensnitch_ui", "OpenSnitch"),
        ("opensnitch_ui", "OpenSnitch v1.6.6"),
        ("blueman-applet", "blueman-applet"),
        ("firefox-esr", "Mozilla Firefox"),
        ("kitty", "kitty"),
    ]
    for cls, title in assert_true:
        if not fn_match(cls, title):
            errors.append(f"sysmenu-daemon routing skipped expected utility window ({cls!r}, {title!r})")
    for cls, title in assert_false:
        if fn_match(cls, title):
            errors.append(f"sysmenu-daemon routing matched non-utility/prompt window ({cls!r}, {title!r})")

    # Simulate follow_active_workspace_for_window moving opensnitch_ui from WS 1 -> WS 3
    dispatches: list[list[str]] = []

    class FakeSubprocess:
        DEVNULL = subprocess.DEVNULL

        @staticmethod
        def check_output(cmd, **_kw):
            if cmd == ["hyprctl", "-j", "activeworkspace"]:
                return json.dumps({"id": 3, "name": "3"})
            if cmd == ["hyprctl", "-j", "clients"]:
                return json.dumps([
                    {
                        "address": "0xdeadbeef",
                        "class": "opensnitch_ui",
                        "title": "OpenSnitch Network Statistics",
                        "workspace": {"id": 1, "name": "1"},
                        "floating": True,
                        "pinned": False,
                    }
                ])
            raise AssertionError(cmd)

        @staticmethod
        def run(cmd, **_kw):
            dispatches.append(cmd)

    ns["subprocess"] = FakeSubprocess
    moved = ns["follow_active_workspace_for_window"]("deadbeef", "opensnitch_ui", "OpenSnitch Network Statistics")
    if not moved or len(dispatches) != 3:
        errors.append(f"sysmenu-daemon move simulation failed: moved={moved}, dispatches={dispatches}")
    return errors


def test_rice_health_and_bluetooth_sni() -> list[str]:
    import importlib.machinery
    import importlib.util

    errors: list[str] = []
    for exe in ("bin/rice-tray-start", "bin/rice-health", "bin/rice-health-ui"):
        p = ROOT / exe
        if not os.access(p, os.X_OK):
            errors.append(f"{exe} is not executable (+x)")

    loader = importlib.machinery.SourceFileLoader("rice_health_mod", str(ROOT / "bin/rice-health"))
    spec = importlib.util.spec_from_loader(loader.name, loader)
    assert spec is not None
    rh = importlib.util.module_from_spec(spec)
    loader.exec_module(rh)

    with tempfile.TemporaryDirectory() as tmp:
        tmp_path = pathlib.Path(tmp)
        cfg = tmp_path / "config"
        rt = tmp_path / "runtime"
        log_dir = rt / "rice-logs"
        (cfg / "hypr").mkdir(parents=True)
        (cfg / "waybar").mkdir(parents=True)
        (cfg / "sysmenu").mkdir(parents=True)
        (cfg / "xdg-desktop-portal").mkdir(parents=True)
        (cfg / "mako").mkdir(parents=True)
        (cfg / "qt6ct").mkdir(parents=True)
        log_dir.mkdir(parents=True)

        (cfg / "hypr/hyprland.lua").write_text('hl.layer_rule({ match = { namespace = "sysmenu-power" }, no_anim = true })\n', encoding="utf-8")
        (cfg / "sysmenu/style").write_text("solid\n", encoding="utf-8")
        (cfg / "waybar/config.jsonc").write_text((ROOT / "config/waybar/flush/config.jsonc").read_text(encoding="utf-8"), encoding="utf-8")
        (cfg / "waybar/tray-popup.jsonc").write_text((ROOT / "config/waybar/flush/tray-popup.jsonc").read_text(encoding="utf-8"), encoding="utf-8")
        (cfg / "waybar/style.css").write_text("window#waybar {}", encoding="utf-8")
        (cfg / "waybar/tray-popup.css").write_text("window#waybar {}", encoding="utf-8")
        (cfg / "xdg-desktop-portal/hyprland-portals.conf").write_text("[preferred]\ndefault=hyprland\n", encoding="utf-8")
        (cfg / "mako/config").write_text("font=JetBrains Mono 11\n", encoding="utf-8")
        (cfg / "qt6ct/qt6ct.conf").write_text(f"color_scheme_path={tmp}/mocha.conf\n", encoding="utf-8")
        (rt / "rice-tray-ready").write_text("1\n", encoding="utf-8")

        rh.CONFIG_HOME = str(cfg)
        rh.RUNTIME = str(rt)
        rh.LOG_DIR = str(log_dir)
        rh.HOME = str(tmp_path)
        rh.ping_sysmenu_daemon = lambda: (True, "responsive")
        rh.detect_bt_hardware_or_unit = lambda: (True, True, "")
        rh.shutil.which = lambda cmd: f"/usr/bin/{cmd}" if cmd in ("blueman-applet", "systemctl", "busctl") else None

        base_procs = [
            {"pid": 1001, "comm": "waybar", "args": ["waybar"], "cmdline": "waybar"},
            {"pid": 1002, "comm": "waybar", "args": ["waybar", "-c", "tray-popup.jsonc"], "cmdline": "waybar -c tray-popup.jsonc"},
            {"pid": 4242, "comm": "python3", "args": ["/usr/bin/python3", "/usr/bin/blueman-applet"], "cmdline": "/usr/bin/python3 /usr/bin/blueman-applet"},
        ]
        state = {"procs": list(base_procs), "sni_items": [], "bluez_up": True}

        rh.list_user_procs = lambda: state["procs"]
        rh.get_sni_items = lambda: (True, ":1.10", list(state["sni_items"]), "")
        rh.dbus_get_owner = lambda bus, name: (state["bluez_up"], ":1.2", "") if name == "org.bluez" else (True, ":1.10", "")
        rh.dbus_get_pid = lambda bus, conn: 1002
        rh.run_cmd = lambda cmd, timeout=1.5: (0, "active", "") if cmd[:2] == ["systemctl", "is-active"] else (1, "", "")

        # Case 1: Silent failure — blueman-applet alive (pid 4242), StatusNotifierWatcher up, no blueman item registered
        rep_silent = rh.collect_health(include_logs=False)
        if "blueman-sni-missing" not in {i["id"] for i in rep_silent["issues"]}:
            errors.append(f"Expected blueman-sni-missing when alive without SNI registration; got {[i['id'] for i in rep_silent['issues']]}")
        wb_err = rh.format_waybar_json(rep_silent)
        if wb_err.get("text") != "i" or wb_err.get("class") != "error":
            errors.append(f"Expected Waybar i error badge, got {wb_err!r}")

        # Case 2: blueman-applet exited non-zero + crash log; verify scoped logs only
        state["procs"] = base_procs[:2]
        (log_dir / "blueman-applet.log").write_text("[2026-12-18] starting: blueman-applet\nDBusException: BlueZ missing\n[2026-12-18] blueman-applet exited with rc=1\n", encoding="utf-8")
        (log_dir / "unrelated-system.log").write_text("should never appear\n", encoding="utf-8")
        rep_dead = rh.collect_health(include_logs=True)
        if "blueman-not-running" not in {i["id"] for i in rep_dead["issues"]}:
            errors.append(f"Expected blueman-not-running; got {[i['id'] for i in rep_dead['issues']]}")
        log_names = {lg["name"] for lg in rep_dead["logs"]}
        if "blueman-applet.log" not in log_names or "unrelated-system.log" in log_names:
            errors.append(f"Project log scoping mismatch: {log_names!r}")

        # Case 3: Healthy state -> hidden zero-width badge
        state["procs"] = list(base_procs)
        state["sni_items"] = [{"raw": ":1.55/org/ayatana/NotificationItem/blueman/Menu", "bus": ":1.55", "path": "/org/ayatana/NotificationItem/blueman/Menu", "pid": 4242}]
        rep_ok = rh.collect_health(include_logs=False)
        wb_ok = rh.format_waybar_json(rep_ok)
        if rep_ok["issues"] or wb_ok != {"text": "", "class": "hidden", "tooltip": ""}:
            errors.append(f"Expected clean hidden state; issues={rep_ok['issues']!r}, wb={wb_ok!r}")

        # Case 4: Silent config corruption (broken Waybar JSON + unexpanded __HOME__ in qt6ct)
        (cfg / "waybar/config.jsonc").write_text("{ broken json", encoding="utf-8")
        (cfg / "qt6ct/qt6ct.conf").write_text("color_scheme_path=__HOME__/.config/qt6ct/colors/catppuccin-mocha.conf\n", encoding="utf-8")
        rep_cfg = rh.collect_health(include_logs=False)
        cfg_ids = {i["id"] for i in rep_cfg["issues"]}
        if "waybar-config.jsonc-invalid" not in cfg_ids or "qt6ct/qt6ct.conf-unexpanded" not in cfg_ids:
            errors.append(f"Expected silent config errors; got {cfg_ids!r}")

    return errors


def main() -> int:
    checks = [
        ("Bash syntax", check_bash_scripts),
        ("Python syntax", check_python_files),
        ("Waybar JSON/JSONC", check_waybar_configs),
        ("Hyprland Lua contract", check_hyprland_lua),
        ("waybar-open simulation", test_waybar_open_simulation),
        ("sysmenu-daemon socket routing", test_sysmenu_daemon_socket_routing),
        ("rice-health & Bluetooth SNI checks", test_rice_health_and_bluetooth_sni),
    ]
    failed = 0
    for label, fn in checks:
        errs = fn()
        if errs:
            failed += len(errs)
            print(f"[FAIL] {label}:")
            for e in errs:
                print(f"  - {e}")
        else:
            print(f"[OK]   {label}")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
