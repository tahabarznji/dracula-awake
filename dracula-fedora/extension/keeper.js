// Decides when the computer is kept awake: on/off, the timer, the lid, and the battery and heat rules.
// Ported from Keeper.swift. Imports nothing from GNOME Shell, so the tests can run it under plain gjs.

export const BATTERY_LIMIT = 20;
export const MAX_MINUTES = 7 * 24 * 60;

/** Why it turned itself off. */
export function noticeText(notice) {
    switch (notice?.kind) {
    case 'timeUp': return "Time's up. Your computer can sleep again.";
    case 'battery': return `Off because the battery is at ${notice.percent}%.`;
    case 'hot': return 'Off because the computer was getting too hot.';
    case 'refused': return "The system didn't allow Dracula to keep the computer awake.";
    default: return null;
    }
}

/**
 * `sys` is everything Keeper asks the system, so tests can answer instead:
 *   battery() -> {percent, pluggedIn} | null, isHot() -> bool,
 *   hold(screenOn) -> bool, release(),
 *   lidCheckIn(), lidEnd(), lidReady() -> bool,
 *   every(seconds, fn) -> cancel function.
 * `store` has load() -> object and save(object).
 */
export class Keeper {
    constructor({sys, store, now = () => Date.now()}) {
        this._sys = sys;
        this._store = store;
        this._now = now;
        this._listeners = new Set();
        this._cancelTimer = null;

        this.isOn = false;
        this.endsAt = null;     // milliseconds since 1970, or null for no limit
        this.notice = null;
        this.lidReady = false;  // true once the system confirms that closing the lid is safe
        this._session = null;

        const saved = {screenOn: true, saveBattery: true, lid: false, minutes: 0, ...(store.load() ?? {})};
        this._minutes = Math.max(0, Math.round(Number(saved.minutes) || 0));
        this._screenOn = saved.screenOn !== false;
        this._saveBattery = saved.saveBattery !== false;
        this._lid = saved.lid === true;
    }

    /** Calls fn after every change. Returns a function that stops it. */
    connect(fn) {
        this._listeners.add(fn);
        return () => this._listeners.delete(fn);
    }

    _changed() {
        for (const fn of this._listeners)
            fn();
    }

    _save() {
        this._store.save({minutes: this._minutes, screenOn: this._screenOn, saveBattery: this._saveBattery, lid: this._lid});
    }

    /** The length to show as chosen: the running session's, or the saved one. */
    get selected() {
        return this._session ?? this._minutes;
    }

    /** Minutes to stay awake; 0 means until turned off. */
    get minutes() {
        return this._minutes;
    }

    set minutes(value) {
        this._minutes = Math.min(Math.max(0, Math.round(value)), MAX_MINUTES);
        this._save();
        if (this.isOn)
            this.start();
        else
            this._changed();
    }

    get screenOn() {
        return this._screenOn;
    }

    set screenOn(value) {
        this._screenOn = value;
        this._save();
        if (this.isOn)
            this._hold();
        this._changed();
    }

    get saveBattery() {
        return this._saveBattery;
    }

    set saveBattery(value) {
        this._saveBattery = value;
        this._save();
        this.check();
        this._changed();
    }

    get lid() {
        return this._lid;
    }

    set lid(value) {
        this._lid = value;
        this._save();
        if (!value)
            this._sys.lidEnd();
        this.check();
        this._changed();
    }

    /** `length` is for one session only; without it the chosen time is used. */
    start(length = null, now = this._now()) {
        length ??= this._minutes;
        this.notice = null;
        this._session = length;
        this.endsAt = length > 0 ? now + length * 60_000 : null;
        this._hold();
        this.check(now);
        if (!this.isOn)
            return;
        // A repeating check, not one long timer, so the end time is also right after a suspend.
        this._cancelTimer?.();
        this._cancelTimer = this._sys.every(2, () => this.check());
    }

    stop(why = null) {
        this._sys.lidEnd();
        this._sys.release();
        this._cancelTimer?.();
        this._cancelTimer = null;
        this.isOn = false;
        this.endsAt = null;
        this._session = null;
        this.notice = why;
        this.lidReady = false;
        this._changed();
    }

    /** Turns off when the time is up, the battery is low or it is too hot. Otherwise keeps the lid block current. */
    check(now = this._now()) {
        if (!this.isOn)
            return;
        if (this.endsAt !== null && now >= this.endsAt)
            return this.stop({kind: 'timeUp'});
        const b = this._sys.battery();
        if (b && !b.pluggedIn) {
            if (this._saveBattery && b.percent <= BATTERY_LIMIT)
                return this.stop({kind: 'battery', percent: b.percent});
            if (this._lid && this._sys.isHot())
                return this.stop({kind: 'hot'});
        }
        if (this._lid)
            this._sys.lidCheckIn();
        this.lidReady = this._lid && this._sys.lidReady();
        this._changed();
    }

    _hold() {
        this.isOn = this._sys.hold(this._screenOn);
        if (!this.isOn)
            this.stop({kind: 'refused'});
    }

    /** What the terminal command and D-Bus callers see. */
    status() {
        const out = {awake: this.isOn, lid_closed_ok: this.lidReady};
        if (this.endsAt !== null)
            out.remaining_seconds = Math.max(0, Math.floor((this.endsAt - this._now()) / 1000));
        const text = noticeText(this.notice);
        if (text)
            out.message = text;
        return out;
    }
}
