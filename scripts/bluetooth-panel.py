#!/usr/bin/env python3
import gi, subprocess, threading, sys, re
gi.require_version('Gtk', '4.0')
from gi.repository import Gtk, GLib, Gdk

APP_CSS = b"""
window { background: #181a1d; color: #c7ccd1; }
.main { padding: 18px; }
.title { font-size: 20px; font-weight: 700; color: #e8eaed; margin-bottom: 2px; }
.subtitle { font-size: 12px; color: #8a9098; margin-bottom: 12px; }
entry { background: #22262b; color: #e8eaed; border: 1px solid #3a3f46; border-radius: 10px; padding: 10px 12px; margin-bottom: 10px; }
listbox { background: transparent; }
listbox row { background: #202428; border: 1px solid #2d3238; border-radius: 10px; margin: 4px 0; padding: 10px 12px; }
listbox row:selected { background: #2a3440; border-color: #5e7a99; }
listbox row:hover { background: #262b31; }
.name { font-weight: 600; color: #e8eaed; font-size: 13px; }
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

def bt_powered():
    out,_,_ = sh("bluetoothctl show")
    return 'Powered: yes' in out

def get_devices():
    # paired
    paired = {}
    out,_,_ = sh("bluetoothctl devices Paired")
    for line in out.splitlines():
        m = re.match(r'Device\s+([0-9A-F:]{17})\s+(.*)', line, re.I)
        if m: paired[m.group(1)] = m.group(2).strip()
    # all
    all_devs = {}
    out,_,_ = sh("bluetoothctl devices")
    for line in out.splitlines():
        m = re.match(r'Device\s+([0-9A-F:]{17})\s+(.*)', line, re.I)
        if m: all_devs[m.group(1)] = m.group(2).strip()
    devices=[]
    for mac, name in all_devs.items():
        info,_,_ = sh(f"bluetoothctl info {mac}")
        connected = 'Connected: yes' in info
        paired_flag = (mac in paired) or ('Paired: yes' in info)
        trusted = 'Trusted: yes' in info
        icon = ''
        m = re.search(r'Icon:\s*(.*)', info)
        if m: icon = m.group(1).strip()
        battery = None
        m = re.search(r'Battery Percentage:.*\((\d+)\)', info)
        if m: battery = int(m.group(1))
        devices.append({
            'mac': mac, 'name': name or mac, 'connected': connected,
            'paired': paired_flag, 'trusted': trusted, 'icon': icon, 'battery': battery
        })
    # sort: connected, paired, others; then name
    devices.sort(key=lambda d: (not d['connected'], not d['paired'], d['name'].lower()))
    return devices

class BtPanel(Gtk.ApplicationWindow):
    def __init__(self, app):
        super().__init__(application=app, title="Bluetooth")
        self.set_default_size(520, 640)
        self.set_resizable(False)
        self.devices = []
        self.selected = None
        self.scanning = False

        root = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=0)
        root.add_css_class('main')
        self.set_child(root)

        header = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL)
        titlebox = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
        t = Gtk.Label(label="Bluetooth", xalign=0); t.add_css_class('title')
        self.sub = Gtk.Label(label="Manage devices", xalign=0); self.sub.add_css_class('subtitle')
        titlebox.append(t); titlebox.append(self.sub)
        header.append(titlebox)
        spacer = Gtk.Box(); spacer.set_hexpand(True); header.append(spacer)

        self.toggle_btn = Gtk.Button(label="BT On" if bt_powered() else "BT Off")
        self.toggle_btn.connect('clicked', self.on_toggle)
        header.append(self.toggle_btn)

        self.scan_btn = Gtk.Button(label="Scan")
        self.scan_btn.connect('clicked', self.on_scan)
        self.scan_btn.set_margin_start(8)
        header.append(self.scan_btn)
        root.append(header)

        self.search = Gtk.SearchEntry(placeholder_text="Search devices...")
        self.search.connect('search-changed', lambda *_: self.apply_filter())
        root.append(self.search)

        toggles = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
        self.show_paired = Gtk.CheckButton(label="Show paired only")
        self.show_paired.connect('toggled', lambda *_: self.apply_filter())
        toggles.append(self.show_paired)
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
        self.pair_btn = Gtk.Button(label="Pair/Trust")
        self.pair_btn.connect('clicked', self.on_pair)
        self.remove_btn = Gtk.Button(label="Remove")
        self.remove_btn.connect('clicked', self.on_remove)
        for b in (self.connect_btn, self.disconnect_btn, self.pair_btn, self.remove_btn): actions.append(b)
        root.append(actions)

        self.status = Gtk.Label(label="", xalign=0, wrap=True); self.status.add_css_class('statusbar')
        root.append(self.status)

        self.refresh()

    def set_status(self,msg): self.status.set_text(msg)

    def refresh(self):
        self.toggle_btn.set_label("BT On" if bt_powered() else "BT Off")
        self.sub.set_text("Bluetooth is on" if bt_powered() else "Bluetooth is off")
        def work():
            devs = get_devices() if bt_powered() else []
            GLib.idle_add(self.populate, devs)
        threading.Thread(target=work, daemon=True).start()

    def populate(self, devs):
        self.devices = devs
        self.apply_filter()
        self.set_status(f"{len(devs)} devices")

    def apply_filter(self):
        q = self.search.get_text().strip().lower()
        paired_only = self.show_paired.get_active() if hasattr(self,'show_paired') else False
        child = self.list.get_first_child()
        while child:
            nxt = child.get_next_sibling(); self.list.remove(child); child = nxt
        # sections: connected/paired, then available
        shown = [d for d in self.devices if (not q or q in d['name'].lower() or q in d['mac'].lower())]
        if paired_only:
            shown = [d for d in shown if d['paired']]
        for d in shown:
            row = Gtk.ListBoxRow(); row.dev = d
            box = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=10)
            left = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=2); left.set_hexpand(True)
            name = Gtk.Label(label=d['name'], xalign=0); name.add_css_class('name')
            bits = []
            bits.append("Paired" if d['paired'] else "Available")
            if d['icon']: bits.append(d['icon'])
            if d['battery'] is not None: bits.append(f"Battery {d['battery']}%")
            bits.append(d['mac'])
            meta = Gtk.Label(label=" • ".join(bits), xalign=0); meta.add_css_class('meta')
            left.append(name); left.append(meta)
            box.append(left)
            if d['connected']:
                badge = Gtk.Label(label="Connected"); badge.add_css_class('badge'); box.append(badge)
            elif d['paired']:
                badge = Gtk.Label(label="Paired"); badge.add_css_class('dim'); box.append(badge)
            row.set_child(box)
            self.list.append(row)

    def on_select(self, _lb, row):
        self.selected = row.dev if row else None

    def on_toggle(self, _):
        if bt_powered(): sh("bluetoothctl power off")
        else: sh("bluetoothctl power on")
        GLib.timeout_add(500, lambda: (self.refresh(), False)[1])

    def on_scan(self, _):
        if not bt_powered():
            self.set_status("Turn Bluetooth on first."); return
        if self.scanning: return
        self.scanning = True
        self.set_status("Scanning for devices...")
        self.scan_btn.set_sensitive(False)
        def work():
            sh("bluetoothctl --timeout 8 scan on >/dev/null 2>&1 || true")
            GLib.idle_add(self._scan_done)
        threading.Thread(target=work, daemon=True).start()

    def _scan_done(self):
        self.scanning=False; self.scan_btn.set_sensitive(True)
        self.refresh(); return False

    def on_connect(self, _):
        d=self.selected
        if not d: self.set_status("Select a device first."); return
        self.set_status(f"Connecting to {d['name']}...")
        def work():
            o,e,rc = sh(f"bluetoothctl connect {d['mac']}")
            GLib.idle_add(self._after_action, "Connected" in (o+e) or rc==0, o or e or "Done")
        threading.Thread(target=work, daemon=True).start()

    def on_disconnect(self, _):
        d=self.selected
        if not d: self.set_status("Select a device first."); return
        o,e,rc = sh(f"bluetoothctl disconnect {d['mac']}")
        self._after_action(rc==0, o or e or "Disconnected")

    def on_pair(self, _):
        d=self.selected
        if not d: self.set_status("Select a device first."); return
        self.set_status(f"Pairing {d['name']}...")
        def work():
            sh(f"bluetoothctl pair {d['mac']}")
            sh(f"bluetoothctl trust {d['mac']}")
            o,e,rc = sh(f"bluetoothctl connect {d['mac']}")
            GLib.idle_add(self._after_action, True, o or e or "Paired")
        threading.Thread(target=work, daemon=True).start()

    def on_remove(self, _):
        d=self.selected
        if not d: self.set_status("Select a device first."); return
        o,e,rc = sh(f"bluetoothctl remove {d['mac']}")
        self._after_action(rc==0, o or e or "Removed")

    def _after_action(self, ok, msg):
        self.set_status((msg or '').strip()[:140])
        self.refresh()
        return False

class App(Gtk.Application):
    def __init__(self):
        super().__init__(application_id='com.sabi.btpanel')
    def do_activate(self):
        provider = Gtk.CssProvider()
        provider.load_from_data(APP_CSS)
        Gtk.StyleContext.add_provider_for_display(Gdk.Display.get_default(), provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)
        win = BtPanel(self)
        win.present()

if __name__ == '__main__':
    app = App(); app.run(sys.argv)
