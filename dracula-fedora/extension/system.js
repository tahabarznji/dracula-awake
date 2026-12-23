// What Keeper asks Fedora. Replaces SleepBlocker.swift, LidGuard.swift, Battery.swift and the macOS helper.
//
// Sleep and the lid are blocked with systemd-logind inhibitors. They need no admin rights, and
// logind drops them by itself if GNOME Shell quits or crashes, so normal sleep always comes back.
// GNOME's own idle handling (screen blanking, automatic suspend) is held through gnome-session.

import GLib from 'gi://GLib';
import Gio from 'gi://Gio';

const WHO = 'Dracula';
const WHY = 'Dracula is keeping this computer awake';
const HOT_CELSIUS = 90;

// gnome-session inhibit flags
const INHIBIT_SUSPEND = 4;
const INHIBIT_IDLE = 8;

/** A logind block inhibitor. Closing its file descriptor ends it. */
class LogindBlock {
    constructor(what) {
        this._what = what;
        this._fds = [];
    }

    get held() {
        return this._fds.length > 0;
    }

    take() {
        if (this.held)
            return true;
        try {
            const [, fdList] = Gio.DBus.system.call_with_unix_fd_list_sync(
                'org.freedesktop.login1', '/org/freedesktop/login1', 'org.freedesktop.login1.Manager', 'Inhibit',
                new GLib.Variant('(ssss)', [this._what, WHO, WHY, 'block']),
                new GLib.VariantType('(h)'), Gio.DBusCallFlags.NONE, 3000, null, null);
            this._fds = fdList.steal_fds();
            return this.held;
        } catch (e) {
            console.warn(`Dracula: logind refused "${this._what}": ${e.message}`);
            return false;
        }
    }

    drop() {
        for (const fd of this._fds) {
            try {
                GLib.close(fd);
            } catch (e) {
                console.warn(`Dracula: ${e.message}`);
            }
        }
        this._fds = [];
    }
}

/** A gnome-session inhibitor. Optional: without gnome-session the logind block still works. */
class SessionInhibit {
    constructor() {
        this._cookie = null;
    }

    take(flags) {
        this.drop();
        try {
            const reply = Gio.DBus.session.call_sync(
                'org.gnome.SessionManager', '/org/gnome/SessionManager', 'org.gnome.SessionManager', 'Inhibit',
                new GLib.Variant('(susu)', ['dracula-awake', 0, WHY, flags]),
                new GLib.VariantType('(u)'), Gio.DBusCallFlags.NONE, 3000, null);
            [this._cookie] = reply.deepUnpack();
        } catch (e) {
            console.warn(`Dracula: gnome-session inhibit failed: ${e.message}`);
        }
    }

    drop() {
        if (this._cookie === null)
            return;
        try {
            Gio.DBus.session.call_sync(
                'org.gnome.SessionManager', '/org/gnome/SessionManager', 'org.gnome.SessionManager', 'Uninhibit',
                new GLib.Variant('(u)', [this._cookie]), null, Gio.DBusCallFlags.NONE, 3000, null);
        } catch (e) {
            console.warn(`Dracula: gnome-session uninhibit failed: ${e.message}`);
        }
        this._cookie = null;
    }
}

function readText(path) {
    try {
        const [ok, bytes] = GLib.file_get_contents(path);
        return ok ? new TextDecoder().decode(bytes).trim() : null;
    } catch {
        return null;
    }
}

function listDir(path) {
    const out = [];
    try {
        const dir = GLib.Dir.open(path, 0);
        let name;
        while ((name = dir.read_name()) !== null)
            out.push(name);
        dir.close();
    } catch {
        // missing folder: nothing to list
    }
    return out;
}

/** The internal battery, or null on computers without one. */
export function readBattery(root = '/sys/class/power_supply') {
    let battery = null, mains = false;
    for (const name of listDir(root)) {
        const dir = `${root}/${name}`;
        const type = readText(`${dir}/type`);
        if (type === 'Battery' && readText(`${dir}/scope`) !== 'Device' && battery === null) {
            const percent = parseInt(readText(`${dir}/capacity`), 10);
            if (Number.isFinite(percent))
                battery = {percent, status: readText(`${dir}/status`)};
        } else if (['Mains', 'USB', 'USB_C', 'USB_PD'].includes(type) && readText(`${dir}/online`) === '1') {
            mains = true;
        }
    }
    if (!battery)
        return null;
    return {percent: battery.percent, pluggedIn: mains || battery.status !== 'Discharging'};
}

/** True when any thermal zone is at HOT_CELSIUS or above. */
export function readHot(root = '/sys/class/thermal') {
    for (const name of listDir(root)) {
        if (!name.startsWith('thermal_zone'))
            continue;
        const milli = parseInt(readText(`${root}/${name}/temp`), 10);
        if (Number.isFinite(milli) && milli > 0 && milli < 150_000 && milli >= HOT_CELSIUS * 1000)
            return true;
    }
    return false;
}

function blockInhibited() {
    try {
        const reply = Gio.DBus.system.call_sync(
            'org.freedesktop.login1', '/org/freedesktop/login1', 'org.freedesktop.DBus.Properties', 'Get',
            new GLib.Variant('(ss)', ['org.freedesktop.login1.Manager', 'BlockInhibited']),
            new GLib.VariantType('(v)'), Gio.DBusCallFlags.NONE, 3000, null);
        return reply.deepUnpack()[0].deepUnpack().split(':');
    } catch {
        return [];
    }
}

/** The real `sys` for Keeper. */
export class System {
    constructor() {
        this._sleep = new LogindBlock('sleep:idle');
        this._lid = new LogindBlock('handle-lid-switch');
        this._session = new SessionInhibit();
        this._timers = new Set();
    }

    battery() {
        return readBattery();
    }

    isHot() {
        return readHot();
    }

    hold(screenOn) {
        if (!this._sleep.take())
            return false;
        this._session.take(screenOn ? INHIBIT_SUSPEND | INHIBIT_IDLE : INHIBIT_SUSPEND);
        return true;
    }

    release() {
        this._session.drop();
        this._sleep.drop();
    }

    lidCheckIn() {
        this._lid.take();
    }

    lidEnd() {
        this._lid.drop();
    }

    /** What logind itself says, not what we asked for. */
    lidReady() {
        if (!this._lid.held || !this._sleep.held)
            return false;
        const blocked = blockInhibited();
        return blocked.includes('handle-lid-switch') && blocked.includes('sleep');
    }

    every(seconds, fn) {
        const id = GLib.timeout_add_seconds(GLib.PRIORITY_DEFAULT, seconds, () => {
            fn();
            return GLib.SOURCE_CONTINUE;
        });
        this._timers.add(id);
        return () => {
            if (this._timers.delete(id))
                GLib.source_remove(id);
        };
    }

    destroy() {
        for (const id of this._timers)
            GLib.source_remove(id);
        this._timers.clear();
        this._lid.drop();
        this.release();
    }
}

/** Settings, kept in ~/.config/dracula-awake/settings.json. */
export class Store {
    constructor(path = GLib.build_filenamev([GLib.get_user_config_dir(), 'dracula-awake', 'settings.json'])) {
        this._path = path;
    }

    load() {
        const text = readText(this._path);
        try {
            return text ? JSON.parse(text) : null;
        } catch {
            return null;
        }
    }

    save(settings) {
        try {
            GLib.mkdir_with_parents(GLib.path_get_dirname(this._path), 0o755);
            GLib.file_set_contents(this._path, JSON.stringify(settings, null, 2));
        } catch (e) {
            console.warn(`Dracula: could not save settings: ${e.message}`);
        }
    }
}
