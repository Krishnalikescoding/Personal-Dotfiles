#!/usr/bin/env python3
import gi, subprocess, threading, os, sys
gi.require_version('Gtk', '4.0')
from gi.repository import Gtk, GLib, Gdk, Pango

APP_CSS = b"""
window { background: #181a1d; color: #c7ccd1; }
.main { padding: 18px; }
.title { font-size: 20px; font-weight: 700; color: #e8eaed; margin-bottom: 2px; }
.subtitle { font-size: 12px; color: #8a9098; margin-bottom: 12px; }
entry { background: #22262b; color: #e8eaed; border: 1px solid #3a3f46; border-radius: 10px; padding: 10px 12px; margin-bottom: 10px; }
entry:focus { border-color: #8fb0cc; }
listbox { background: transparent; }
listbox row { background: #202428; border: 1px solid #2d3238; border-radius: 10px; margin: 4px 0; padding: 10px 12px; }
listbox row:selected { background: #2a3440; border-color: #5e7a99; }
listbox row:hover { background: #262b31; }
.ssid { font-weight: 600; color: #e8eaed; font-size: 13px; }
.meta { color: #9aa0a6; font-size: 11px; }
.badge { color: #8fb0cc; font-size: 11px; font-weight: 600; }
.dim { color: #7a8088; font-size: 11px; }
button { background: #2a2f35; color: #c7ccd1; border: 1px solid #3a3f46; border-radius: 8px; padding: 8px 12px; }
button:hover { background: #343a42; }
button.suggested { background: #5e7a99; color: #fff; border-color: #5e7a99; }
button.danger { background: #5a3434; border-color: #7a4a4a; color: #f0dede; }
.statusbar { margin-top: 10px; color: #9aa0a6; font-size: 11px; }
.section { font-size: 12px; font-weight: 700; color: #8fb0cc; margin-top: 10px; margin-bottom: 4px; }
"""

def sh(cmd, inp=None):
    r = subprocess.run(cmd, shell=True, capture_output=True, text=True, input=inp)
    return r.stdout.strip(), r.stderr.strip(), r.returncode

def nmcli_fields():
    out,_,_ = sh("nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY,ACTIVE device wifi list --rescan no")
    nets = []
    seen = set()
    for line in out.splitlines():
        if not line: continue
        # nmcli -t escapes : as \:
        parts = []
        cur = ''
        esc = False
        for ch in line:
            if esc:
                cur += ch; esc=False; continue
            if ch == '\\':
                esc=True; continue
            if ch == ':':
                parts.append(cur); cur=''; continue
            cur += ch
        parts.append(cur)
        while len(parts) < 5: parts.append('')
        inuse, ssid, signal, sec, active = parts[:5]
        ssid = ssid or '<hidden>'
        key = ssid
        if key in seen: 
            continue
        seen.add(key)
        try: sig = int(signal)
        except: sig = 0
        sec = sec.replace('\\','') or 'open'
        if sec == '--': sec = 'open'
        nets.append({
            'ssid': ssid, 'signal': sig, 'security': sec,
            'inuse': inuse == '*', 'active': active == 'yes'
        })
    nets.sort(key=lambda n: (not n['inuse'], -n['signal'], n['ssid'].lower()))
    return nets

def current_wifi():
    out,_,_ = sh("nmcli -t -f NAME,TYPE,DEVICE con show --active")
    for line in out.splitlines():
        p=line.split(':')
        if len(p)>=3 and p[1]=='802-11-wireless':
            return f"{p[0]} ({p[2]})"
    return "Not connected"

def wifi_enabled():
    out,_,_ = sh("nmcli -t -f WIFI g"); return out.strip() == 'enabled'

def saved_wifi_names():
    out,_,_ = sh("nmcli -t -f NAME,TYPE con show")
    names=[]
    for line in out.splitlines():
        p=line.split(':')
        if len(p)>=2 and p[1]=='802-11-wireless':
            names.append(p[0])
    return names

class WifiPanel(Gtk.ApplicationWindow):
    def __init__(self, app):
        super().__init__(application=app, title="Wi-Fi")
        self.set_default_size(520, 640)
        self.set_resizable(False)
        self.networks = []
        self.selected = None

        root = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=0)
        root.add_css_class('main')
        self.set_child(root)

        header = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL)
        titlebox = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
        t = Gtk.Label(label="Wi-Fi", xalign=0); t.add_css_class('title')
        self.sub = Gtk.Label(label="Manage wireless networks", xalign=0); self.sub.add_css_class('subtitle')
        titlebox.append(t); titlebox.append(self.sub)
        header.append(titlebox)
        spacer = Gtk.Box(); spacer.set_hexpand(True); header.append(spacer)

        self.toggle_btn = Gtk.Button(label="Wi-Fi On" if wifi_enabled() else "Wi-Fi Off")
        self.toggle_btn.connect('clicked', self.on_toggle)
        header.append(self.toggle_btn)

        refresh = Gtk.Button(label="Refresh")
        refresh.connect('clicked', lambda *_: self.refresh(async_scan=True))
        refresh.set_margin_start(8)
        header.append(refresh)
        root.append(header)

        self.search = Gtk.SearchEntry(placeholder_text="Search networks...")
        self.search.connect('search-changed', self.on_filter)
        root.append(self.search)

        toggles = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
        self.show_saved = Gtk.CheckButton(label="Show saved only")
        self.show_saved.connect('toggled', lambda *_: self.apply_filter())
        toggles.append(self.show_saved)
        root.append(toggles)

        self.list = Gtk.ListBox()
        self.list.set_selection_mode(Gtk.SelectionMode.SINGLE)
        self.list.connect('row-selected', self.on_select)
        sc = Gtk.ScrolledWindow(vexpand=True)
        sc.set_min_content_height(360)
        sc.set_child(self.list)
        root.append(sc)

        actions = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
        actions.set_margin_top(10)
        self.connect_btn = Gtk.Button(label="Connect"); self.connect_btn.add_css_class('suggested')
        self.connect_btn.connect('clicked', self.on_connect)
        self.disconnect_btn = Gtk.Button(label="Disconnect"); self.disconnect_btn.add_css_class('danger')
        self.disconnect_btn.connect('clicked', self.on_disconnect)
        self.forget_btn = Gtk.Button(label="Forget")
        self.forget_btn.connect('clicked', self.on_forget)
        actions.append(self.connect_btn); actions.append(self.disconnect_btn); actions.append(self.forget_btn)
        root.append(actions)

        self.status = Gtk.Label(label="", xalign=0, wrap=True); self.status.add_css_class('statusbar')
        root.append(self.status)

        self.refresh(async_scan=True)

    def set_status(self, msg):
        self.status.set_text(msg)

    def refresh(self, async_scan=False):
        self.toggle_btn.set_label("Wi-Fi On" if wifi_enabled() else "Wi-Fi Off")
        self.sub.set_text(f"Manage wireless networks • {current_wifi()}")
        if async_scan:
            self.set_status("Scanning...")
            def work():
                sh("nmcli device wifi rescan >/dev/null 2>&1 || true")
                nets = nmcli_fields()
                GLib.idle_add(self.populate, nets)
            threading.Thread(target=work, daemon=True).start()
        else:
            self.populate(nmcli_fields())

    def populate(self, nets):
        self.networks = nets
        self.apply_filter()
        self.set_status(f"{len(nets)} networks")

    def apply_filter(self):
        q = self.search.get_text().strip().lower()
        saved = set(saved_wifi_names())
        show_saved_only = self.show_saved.get_active() if hasattr(self,'show_saved') else False
        # clear
        child = self.list.get_first_child()
        while child:
            nxt = child.get_next_sibling()
            self.list.remove(child)
            child = nxt
        for n in self.networks:
            if q and q not in n['ssid'].lower():
                continue
            if show_saved_only and n['ssid'] not in saved:
                continue
            row = Gtk.ListBoxRow()
            row.net = n
            box = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=10)
            left = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=2)
            left.set_hexpand(True)
            name = Gtk.Label(label=n['ssid'], xalign=0); name.add_css_class('ssid')
            sec = n['security']
            meta = Gtk.Label(label=f"{sec}  •  Signal {n['signal']}%", xalign=0); meta.add_css_class('meta')
            left.append(name); left.append(meta)
            box.append(left)
            right = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=2)
            right.set_halign(Gtk.Align.END)
            if n['inuse']:
                badge = Gtk.Label(label="Connected"); badge.add_css_class('badge'); badge.set_halign(Gtk.Align.END)
                right.append(badge)
            elif n['ssid'] in saved:
                badge = Gtk.Label(label="Saved"); badge.add_css_class('dim'); badge.set_halign(Gtk.Align.END)
                right.append(badge)
            sig = n['signal']
            icon = "▂▄▆█" if sig>75 else ("▂▄▆_" if sig>50 else ("▂▄__" if sig>25 else "▂___"))
            sl = Gtk.Label(label=icon); sl.add_css_class('dim'); sl.set_halign(Gtk.Align.END)
            right.append(sl)
            box.append(right)
            row.set_child(box)
            self.list.append(row)

    def on_filter(self, *_):
        self.apply_filter()

    def on_select(self, _lb, row):
        self.selected = row.net if row else None

    def on_toggle(self, _):
        if wifi_enabled():
            sh("nmcli radio wifi off")
        else:
            sh("nmcli radio wifi on")
        GLib.timeout_add(400, lambda: (self.refresh(async_scan=True), False)[1])

    def on_connect(self, _):
        n = self.selected
        if not n:
            self.set_status("Select a network first."); return
        ssid = n['ssid']
        saved = ssid in saved_wifi_names()
        if n['inuse']:
            self.set_status("Already connected."); return
        if saved or n['security'] == 'open':
            self.set_status(f"Connecting to {ssid}...")
            def work():
                cmd = f"nmcli con up id {self.q(ssid)}" if saved else f"nmcli device wifi connect {self.q(ssid)}"
                o,e,rc = sh(cmd)
                GLib.idle_add(self._after_action, rc==0, o or e or ("Connected to "+ssid))
            threading.Thread(target=work, daemon=True).start()
        else:
            self.prompt_password(ssid)

    def q(self, s):
        return "'" + s.replace("'", "'\\''") + "'"

    def prompt_password(self, ssid):
        dlg = Gtk.Dialog(title="Connect to Wi-Fi", transient_for=self, modal=True)
        dlg.add_button("Cancel", Gtk.ResponseType.CANCEL)
        dlg.add_button("Connect", Gtk.ResponseType.OK)
        box = dlg.get_content_area()
        box.set_spacing(8); box.set_margin_top(12); box.set_margin_bottom(12); box.set_margin_start(12); box.set_margin_end(12)
        box.append(Gtk.Label(label=f"Password for '{ssid}'", xalign=0))
        entry = Gtk.PasswordEntry(); entry.set_show_peek_icon(True)
        box.append(entry)
        dlg.connect('response', lambda d, resp: self._do_connect_pw(d, resp, ssid, entry.get_text()))
        dlg.present()

    def _do_connect_pw(self, dlg, resp, ssid, pw):
        dlg.destroy()
        if resp != Gtk.ResponseType.OK: return
        self.set_status(f"Connecting to {ssid}...")
        def work():
            # try connect; if a saved connection exists with wrong secrets this may fail, so also try modify+up
            o,e,rc = sh(f"nmcli device wifi connect {self.q(ssid)} password {self.q(pw)}")
            if rc != 0:
                # maybe saved connection
                sh(f"nmcli con modify {self.q(ssid)} wifi-sec.psk {self.q(pw)}")
                o,e,rc = sh(f"nmcli con up id {self.q(ssid)}")
            GLib.idle_add(self._after_action, rc==0, o or e or ("Connected to "+ssid))
        threading.Thread(target=work, daemon=True).start()

    def on_disconnect(self, _):
        dev_out,_,_ = sh("nmcli -t -f DEVICE,TYPE,STATE dev status")
        dev=None
        for line in dev_out.splitlines():
            p=line.split(':')
            if len(p)>=3 and p[1]=='wifi' and p[2]=='connected': dev=p[0]; break
        if not dev:
            self.set_status("No active Wi-Fi connection."); return
        o,e,rc = sh(f"nmcli device disconnect {self.q(dev)}")
        self._after_action(rc==0, o or e or "Disconnected")

    def on_forget(self, _):
        n = self.selected
        if not n: self.set_status("Select a network first."); return
        ssid=n['ssid']
        if ssid not in saved_wifi_names():
            self.set_status(f"'{ssid}' is not a saved network."); return
        o,e,rc = sh(f"nmcli con delete id {self.q(ssid)}")
        self._after_action(rc==0, o or e or f"Forgot {ssid}")

    def _after_action(self, ok, msg):
        self.set_status(msg if len(msg) < 120 else msg[:120]+"...")
        self.refresh(async_scan=True)
        return False

class App(Gtk.Application):
    def __init__(self):
        super().__init__(application_id='com.sabi.wifipanel')
    def do_activate(self):
        provider = Gtk.CssProvider()
        provider.load_from_data(APP_CSS)
        Gtk.StyleContext.add_provider_for_display(Gdk.Display.get_default(), provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)
        win = WifiPanel(self)
        win.present()

if __name__ == '__main__':
    app = App()
    app.run(sys.argv)
