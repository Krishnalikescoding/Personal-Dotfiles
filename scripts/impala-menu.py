#!/usr/bin/env python3
import gi
import subprocess
import sys
from pathlib import Path

gi.require_version("Gtk", "4.0")
from gi.repository import Gtk, Gdk, GLib

APP_CSS = b"""
window {
    background: transparent;
}

.card {
    background: #181a1d;
    color: #c7ccd1;
    border: 1px solid #3a3f46;
    border-radius: 14px;
    padding: 20px;
}

.title {
    font-size: 20px;
    font-weight: 700;
    color: #e8eaed;
    margin-bottom: 4px;
}

.subtitle {
    font-size: 12px;
    color: #8a9098;
    margin-bottom: 18px;
}

.option {
    min-height: 66px;
    background: #202428;
    border: 1px solid #2d3238;
    border-radius: 10px;
    padding: 12px 16px;
}

.option:focus {
    background: #2a3440;
    border-color: #5e7a99;
}

.option-title {
    font-size: 14px;
    font-weight: 600;
    color: #e8eaed;
}

.option-subtitle {
    font-size: 11px;
    color: #9aa0a6;
}

.hint {
    font-size: 11px;
    color: #7a8088;
    margin-top: 14px;
}
"""

SCRIPT_DIR = Path(__file__).resolve().parent


def make_option(title, subtitle):
    button = Gtk.Button()
    button.add_css_class("option")

    box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=2)
    label = Gtk.Label(label=title, xalign=0)
    label.add_css_class("option-title")
    desc = Gtk.Label(label=subtitle, xalign=0)
    desc.add_css_class("option-subtitle")
    box.append(label)
    box.append(desc)

    button.set_child(box)
    return button


class ImpalaMenu(Gtk.ApplicationWindow):
    def __init__(self, app):
        super().__init__(application=app, title="impala")
        self.set_default_size(420, 260)
        self.set_resizable(False)
        self.set_decorated(False)

        card = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=0)
        card.add_css_class("card")
        self.set_child(card)

        title = Gtk.Label(label="impala", xalign=0)
        title.add_css_class("title")
        card.append(title)

        subtitle = Gtk.Label(label="Network manager", xalign=0)
        subtitle.add_css_class("subtitle")
        card.append(subtitle)

        self.wifi_btn = make_option("Wi-Fi", "Scan, connect, and manage wireless networks")
        self.bt_btn = make_option("Bluetooth", "Scan, pair, and manage Bluetooth devices")
        self.buttons = [self.wifi_btn, self.bt_btn]

        self.wifi_btn.connect("clicked", lambda *_: self.launch("wifi"))
        self.bt_btn.connect("clicked", lambda *_: self.launch("bluetooth"))

        card.append(self.wifi_btn)
        card.append(self.bt_btn)

        hint = Gtk.Label(label="↑/↓ move · Enter select · Esc close", xalign=0)
        hint.add_css_class("hint")
        card.append(hint)

        controller = Gtk.EventControllerKey.new()
        controller.connect("key-pressed", self.on_key)
        self.add_controller(controller)

    def focus_first(self):
        self.wifi_btn.grab_focus()

    def move_focus(self, step):
        current = self.get_focus()
        if current not in self.buttons:
            self.focus_first()
            return
        index = self.buttons.index(current)
        self.buttons[(index + step) % len(self.buttons)].grab_focus()

    def on_key(self, controller, keyval, keycode, state):
        if keyval in (Gdk.KEY_Up, Gdk.KEY_Left):
            self.move_focus(-1)
            return True
        if keyval in (Gdk.KEY_Down, Gdk.KEY_Right):
            self.move_focus(1)
            return True
        if keyval == Gdk.KEY_Escape:
            self.close()
            self.get_application().quit()
            return True
        return False

    def launch(self, mode):
        script = "wifi-panel.py" if mode == "wifi" else "bluetooth-panel.py"
        subprocess.Popen([sys.executable, str(SCRIPT_DIR / script)])
        self.close()
        self.get_application().quit()


class App(Gtk.Application):
    def __init__(self):
        super().__init__(application_id="com.sabi.impala")

    def do_activate(self):
        provider = Gtk.CssProvider()
        provider.load_from_data(APP_CSS)
        display = Gdk.Display.get_default()
        if display:
            Gtk.StyleContext.add_provider_for_display(
                display,
                provider,
                Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION,
            )

        window = ImpalaMenu(self)
        window.present()
        GLib.idle_add(window.focus_first)


if __name__ == "__main__":
    App().run(sys.argv)
