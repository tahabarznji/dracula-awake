// The top bar icon and its panel. Ported from Panel.swift, Controls.swift and Picture.swift.

import Clutter from 'gi://Clutter';
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import GObject from 'gi://GObject';
import Graphene from 'gi://Graphene';
import St from 'gi://St';

import * as PanelMenu from 'resource:///org/gnome/shell/ui/panelMenu.js';
import * as PopupMenu from 'resource:///org/gnome/shell/ui/popupMenu.js';

import {BATTERY_LIMIT, MAX_MINUTES, noticeText} from './keeper.js';

const CHOICES = [[60, '1 hour'], [120, '2 hours'], [240, '4 hours'], [480, '8 hours'], [1440, '24 hours'], [0, 'No limit']];

/** A switch drawn like the original: the big one also says On or Off. */
const DraculaSwitch = GObject.registerClass({
    Signals: {'flipped': {param_types: [GObject.TYPE_BOOLEAN]}},
}, class DraculaSwitch extends St.Button {
    _init({big = false, accessibleName}) {
        super._init({
            style_class: big ? 'dracula-big-switch' : 'dracula-switch',
            can_focus: true,
            accessible_name: accessibleName,
            accessible_role: 'toggle-button',
            y_align: Clutter.ActorAlign.CENTER,
            x_align: Clutter.ActorAlign.START,
        });
        this._big = big;
        this._box = new St.BoxLayout({x_expand: true});
        this.set_child(this._box);
        this._knob = new St.Widget({style_class: big ? 'dracula-big-knob' : 'dracula-switch-knob', y_align: Clutter.ActorAlign.CENTER});
        this._space = new St.Widget({x_expand: true});
        this._label = big ? new St.Label({style_class: 'dracula-big-label', y_align: Clutter.ActorAlign.CENTER}) : null;
        this._fill = new St.Bin({x_expand: true, child: this._label ?? new St.Widget()});
        this._on = null;
        this.connect('clicked', () => this.emit('flipped', !this._on));
        this.state = false;
    }

    get state() {
        return this._on;
    }

    set state(on) {
        if (on === this._on)
            return;
        this._on = on;
        this._box.remove_all_children();
        // On: words on the left, knob on the right. Off: the other way round.
        for (const child of on ? [this._fill, this._knob] : [this._knob, this._fill])
            this._box.add_child(child);
        if (this._label)
            this._label.text = on ? 'On' : 'Off';
        if (on)
            this.add_style_class_name('on');
        else
            this.remove_style_class_name('on');
        this.checked = on;
    }
});

const Content = GObject.registerClass(
class Content extends St.BoxLayout {
    _init(keeper) {
        super._init({style_class: 'dracula-content', orientation: Clutter.Orientation.VERTICAL, x_expand: true});
        this._keeper = keeper;
        this._wasOn = null;
        this._interface = new Gio.Settings({schema_id: 'org.gnome.desktop.interface'});

        this.add_child(this._makeHeader());

        this._lidBox = new St.BoxLayout({style_class: 'dracula-lid', visible: false});
        this._lidBox.add_child(new St.Widget({style_class: 'dracula-lid-icon', y_align: Clutter.ActorAlign.CENTER}));
        const lidText = new St.BoxLayout({orientation: Clutter.Orientation.VERTICAL, y_align: Clutter.ActorAlign.CENTER});
        this._lidTitle = new St.Label({style_class: 'dracula-lid-title'});
        this._lidLine = new St.Label();
        lidText.add_child(this._lidTitle);
        lidText.add_child(this._lidLine);
        this._lidBox.add_child(lidText);
        this.add_child(this._lidBox);

        this._message = new St.BoxLayout({style_class: 'dracula-message', visible: false});
        this._messageIcon = new St.Widget({style_class: 'dracula-message-icon', y_align: Clutter.ActorAlign.CENTER});
        this._messageText = new St.Label({style_class: 'dracula-message-text', x_expand: true, y_align: Clutter.ActorAlign.CENTER});
        this._messageText.clutter_text.line_wrap = true;
        this._message.add_child(this._messageIcon);
        this._message.add_child(this._messageText);
        this.add_child(this._message);

        this.add_child(this._makeTimes());
        this.add_child(this._makeSettings());

        this.sync();
    }

    // Header

    _makeHeader() {
        this._header = new St.BoxLayout({style_class: 'dracula-header'});

        this._picture = new St.Widget({style_class: 'dracula-picture', layout_manager: new Clutter.BinLayout()});
        this._asleep = new St.Widget({style_class: 'dracula-asleep'});
        this._awake = new St.Widget({style_class: 'dracula-awake', pivot_point: new Graphene.Point({x: 0.5, y: 62 / 112})});
        this._picture.add_child(this._asleep);
        this._picture.add_child(this._awake);
        this._header.add_child(this._picture);

        const text = new St.BoxLayout({style_class: 'dracula-header-text', orientation: Clutter.Orientation.VERTICAL, y_align: Clutter.ActorAlign.CENTER, x_expand: true});
        this._title = new St.Label({style_class: 'dracula-title'});
        this._status = new St.Label({style_class: 'dracula-status'});
        this._bigSwitch = new DraculaSwitch({big: true, accessibleName: 'Keep this computer awake'});
        this._bigSwitch.connect('flipped', (_s, on) => (on ? this._keeper.start() : this._keeper.stop()));
        text.add_child(this._title);
        text.add_child(this._status);
        text.add_child(this._bigSwitch);
        this._header.add_child(text);
        return this._header;
    }

    _statusText() {
        const k = this._keeper;
        if (!k.isOn)
            return 'Your computer can sleep';
        if (k.endsAt === null)
            return 'Until you turn it off';
        const end = GLib.DateTime.new_from_unix_local(Math.floor(k.endsAt / 1000));
        const today = GLib.DateTime.new_now_local().format('%F') === end.format('%F');
        const clock = this._interface.get_string('clock-format');
        const time = end.format(clock === '12h' ? '%l:%M %p' : '%R').trim();
        return `Until ${today ? '' : `${end.format('%a')} `}${time}`;
    }

    _animatePicture(on) {
        const quick = !this.mapped || this._wasOn === null;
        this._wasOn = on;
        for (const a of [this._asleep, this._awake])
            a.remove_all_transitions();
        if (quick) {
            this._asleep.opacity = on ? 0 : 255;
            this._awake.opacity = on ? 255 : 0;
            this._awake.set_scale(on ? 1 : 0.36, on ? 1 : 0.36);
            return;
        }
        // On: the coffin fades and Dracula grows out of it. Off: the same in reverse.
        if (on) {
            this._asleep.ease({opacity: 0, duration: 160, delay: 120, mode: Clutter.AnimationMode.LINEAR});
            this._awake.ease({opacity: 255, scale_x: 1, scale_y: 1, duration: 260, delay: 60, mode: Clutter.AnimationMode.EASE_OUT_BACK});
        } else {
            this._awake.ease({opacity: 0, scale_x: 0.36, scale_y: 0.36, duration: 180, mode: Clutter.AnimationMode.EASE_IN_QUAD});
            this._asleep.ease({opacity: 255, duration: 120, delay: 80, mode: Clutter.AnimationMode.LINEAR});
        }
    }

    // Times

    _makeTimes() {
        const box = new St.BoxLayout({style_class: 'dracula-section', orientation: Clutter.Orientation.VERTICAL});
        box.add_child(new St.Label({style_class: 'dracula-heading', text: 'Stay awake for'}));

        this._timeButtons = [];
        for (const row of [CHOICES.slice(0, 3), CHOICES.slice(3)]) {
            const line = new St.BoxLayout({style_class: 'dracula-grid-row', x_expand: true});
            for (const [minutes, label] of row) {
                const button = new St.Button({style_class: 'dracula-time', can_focus: true, x_expand: true, accessible_name: label});
                const inner = new St.BoxLayout({style_class: 'dracula-time-box', x_align: Clutter.ActorAlign.CENTER});
                const tick = new St.Widget({style_class: 'dracula-tick', y_align: Clutter.ActorAlign.CENTER, visible: false});
                inner.add_child(tick);
                inner.add_child(new St.Label({text: label, y_align: Clutter.ActorAlign.CENTER}));
                button.set_child(inner);
                button.connect('clicked', () => this._pick(minutes));
                line.add_child(button);
                this._timeButtons.push({button, tick, minutes});
            }
            box.add_child(line);
        }

        const custom = new St.BoxLayout({style_class: 'dracula-custom'});
        this._entry = new St.Entry({style_class: 'dracula-entry', text: '90', can_focus: true, y_align: Clutter.ActorAlign.CENTER});
        this._entry.clutter_text.connect('activate', () => this._useCustom());
        this._entry.set_accessible_name?.('Custom time in minutes');
        custom.add_child(this._entry);
        custom.add_child(new St.Label({text: 'minutes', y_align: Clutter.ActorAlign.CENTER, x_expand: true}));
        const set = new St.Button({style_class: 'dracula-soft', label: 'Set', can_focus: true});
        set.connect('clicked', () => this._useCustom());
        custom.add_child(set);
        box.add_child(custom);
        return box;
    }

    _isCustom() {
        return !CHOICES.some(([m]) => m === this._keeper.selected);
    }

    _useCustom() {
        const typed = parseInt(this._entry.text.trim(), 10);
        if (!Number.isFinite(typed)) {
            this._entry.text = this._isCustom() ? String(this._keeper.selected) : '90';
            return;
        }
        const minutes = Math.min(Math.max(typed, 1), MAX_MINUTES);
        this._entry.text = String(minutes);
        this._pick(minutes);
    }

    /** Choosing a time also turns it on. */
    _pick(minutes) {
        this._keeper.minutes = minutes;
        if (!this._keeper.isOn)
            this._keeper.start();
    }

    // Settings

    _makeSettings() {
        const box = new St.BoxLayout({style_class: 'dracula-settings', orientation: Clutter.Orientation.VERTICAL});
        const k = this._keeper;
        this._rows = [
            this._row('Stay awake with the lid closed', () => k.lid, on => (k.lid = on)),
            this._row('Keep the screen on too', () => k.screenOn, on => (k.screenOn = on)),
            this._row(`Turn off at ${BATTERY_LIMIT}% battery`, () => k.saveBattery, on => (k.saveBattery = on)),
        ];
        for (const row of this._rows)
            box.add_child(row.button);
        return box;
    }

    _row(title, get, set) {
        const button = new St.Button({style_class: 'dracula-row', can_focus: false, x_expand: true, reactive: true});
        const inner = new St.BoxLayout({style_class: 'dracula-row-box', x_expand: true});
        inner.add_child(new St.Label({text: title, x_expand: true, y_align: Clutter.ActorAlign.CENTER}));
        const toggle = new DraculaSwitch({accessibleName: title});
        toggle.connect('flipped', (_s, on) => set(on));
        inner.add_child(toggle);
        button.set_child(inner);
        // Clicking anywhere on the row flips the switch, as in the original.
        button.connect('clicked', () => set(!get()));
        return {button, toggle, get};
    }

    // Updates

    sync() {
        const k = this._keeper;

        if (k.isOn !== this._wasOn)
            this._animatePicture(k.isOn);
        if (k.isOn)
            this._header.add_style_class_name('awake');
        else
            this._header.remove_style_class_name('awake');
        this._title.text = k.isOn ? 'Dracula is awake' : 'Dracula is asleep';
        this._status.text = this._statusText();
        this._bigSwitch.state = k.isOn;

        // Closing the lid too early stops the work, so the two states differ in colour, border, picture and words.
        this._lidBox.visible = k.isOn && k.lid;
        if (k.lidReady)
            this._lidBox.add_style_class_name('ready');
        else
            this._lidBox.remove_style_class_name('ready');
        this._lidTitle.text = k.lidReady ? 'Ready.' : 'Not ready yet.';
        this._lidLine.text = k.lidReady ? 'You can close the lid.' : 'Keep the lid open.';

        const text = noticeText(k.notice);
        this._message.visible = text !== null;
        if (text) {
            this._messageText.text = text;
            this._messageIcon.style_class = `dracula-message-icon ${k.notice.kind}`;
            if (k.notice.kind === 'refused')
                this._message.add_style_class_name('bad');
            else
                this._message.remove_style_class_name('bad');
        }

        for (const {button, tick, minutes} of this._timeButtons) {
            const selected = k.selected === minutes;
            tick.visible = selected;
            button.checked = selected;
            for (const [name, on] of [['selected', selected], ['awake', k.isOn]]) {
                if (on)
                    button.add_style_class_name(name);
                else
                    button.remove_style_class_name(name);
            }
        }
        if (this._isCustom()) {
            this._entry.add_style_class_name('custom');
            if (!this._entry.clutter_text.has_key_focus())
                this._entry.text = String(k.selected);
        } else {
            this._entry.remove_style_class_name('custom');
        }

        for (const row of this._rows)
            row.toggle.state = row.get();
    }
});

export const Indicator = GObject.registerClass(
class Indicator extends PanelMenu.Button {
    _init(keeper, path) {
        super._init(0.5, 'Dracula', false);
        this._keeper = keeper;
        this._icons = {
            on: Gio.icon_new_for_string(`${path}/icons/dracula-on-symbolic.svg`),
            off: Gio.icon_new_for_string(`${path}/icons/dracula-off-symbolic.svg`),
        };
        this._icon = new St.Icon({style_class: 'system-status-icon'});
        this.add_child(this._icon);

        this.menu.actor.add_style_class_name('dracula-popup');
        const item = new PopupMenu.PopupBaseMenuItem({reactive: false, can_focus: false, style_class: 'dracula-item'});
        item.set_style('padding: 0;');
        this._content = new Content(keeper);
        item.add_child(this._content);
        this.menu.addMenuItem(item);

        this._disconnect = keeper.connect(() => this._sync());
        // The "Until" time and the lid state can change while the panel is open.
        this.menu.connect('open-state-changed', (_m, open) => {
            if (open) {
                keeper.check();
                this._sync();
            }
        });
        this._sync();
    }

    _sync() {
        const on = this._keeper.isOn;
        this._icon.gicon = on ? this._icons.on : this._icons.off;
        this.accessible_name = on ? 'Dracula, keeping the computer awake' : 'Dracula, off';
        this._content.sync();
    }

    destroy() {
        this._disconnect?.();
        this._disconnect = null;
        super.destroy();
    }
});
