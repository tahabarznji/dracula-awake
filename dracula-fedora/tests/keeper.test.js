// Run with: gjs -m tests/keeper.test.js
// Ported from KeeperTests.swift in the original macOS app.
import System from 'system';
import {Keeper} from '../extension/keeper.js';

let failures = 0;
const eq = (a, b, what) => {
    if (JSON.stringify(a) !== JSON.stringify(b)) {
        failures++;
        printerr(`  FAIL ${what}: got ${JSON.stringify(a)}, expected ${JSON.stringify(b)}`);
    }
};

function world() {
    const w = {power: null, hot: false, lidCalls: [], held: null, saved: null, timers: 0};
    w.sys = {
        battery: () => w.power,
        isHot: () => w.hot,
        hold: screenOn => { w.held = screenOn ? 'screen' : 'system'; return true; },
        release: () => { w.held = null; },
        lidCheckIn: () => w.lidCalls.push('in'),
        lidEnd: () => w.lidCalls.push('end'),
        lidReady: () => w.lidCalls.at(-1) === 'in',
        every: () => { w.timers++; return () => w.timers--; },
    };
    w.store = {load: () => w.saved && JSON.parse(w.saved), save: s => { w.saved = JSON.stringify(s); }};
    w.make = () => new Keeper({sys: w.sys, store: w.store});
    return w;
}

const tests = {
    timerEnds() {
        const w = world(), k = w.make(), now = Date.now();
        k.minutes = 30;
        eq(k.isOn, false, 'choosing a time alone must not turn it on');
        k.start(null, now);
        k.check(now + 29 * 60_000); eq(k.isOn, true, 'on at 29 min');
        k.check(now + 30 * 60_000); eq(k.isOn, false, 'off at 30 min'); eq(k.notice, {kind: 'timeUp'}, 'notice');
        eq(w.timers, 0, 'timer cancelled'); eq(w.held, null, 'block released');
    },
    noTimerRunsUntilStopped() {
        const w = world(), k = w.make();
        k.start();
        k.check(Date.now() + 1e12); eq(k.isOn, true, 'still on'); eq(k.endsAt, null, 'no end');
        k.stop(); eq(k.isOn, false, 'off'); eq(k.notice, null, 'no notice');
    },
    lowBattery() {
        const w = world(), k = w.make();
        w.power = {percent: 21, pluggedIn: false}; k.start(); eq(k.isOn, true, 'on at 21%');
        w.power = {percent: 20, pluggedIn: true}; k.check(); eq(k.isOn, true, 'plugged in at 20%');
        w.power = {percent: 20, pluggedIn: false}; k.check(); eq(k.isOn, false, 'off at 20% on battery');
        k.start(); eq(k.isOn, false, 'must not start on a low battery');
        k.saveBattery = false; k.start(); eq(k.isOn, true, 'starts with the battery rule off');
    },
    remembersSettings() {
        const w = world(), k = w.make();
        eq(k.screenOn, true, 'screenOn default'); eq(k.saveBattery, true, 'saveBattery default');
        k.minutes = 45; k.screenOn = false;
        const again = w.make();
        eq(again.minutes, 45, 'minutes'); eq(again.screenOn, false, 'screenOn'); eq(again.isOn, false, 'starts off');
    },
    lidChecksInOnlyDuringASession() {
        const w = world(), k = w.make();
        k.start(); eq(w.lidCalls, [], 'no lid calls'); eq(k.lidReady, false, 'not ready');
        k.lid = true; eq(w.lidCalls, ['in'], 'checked in'); eq(k.lidReady, true, 'ready');
        k.check(); eq(w.lidCalls, ['in', 'in'], 'checked in again');
        k.stop(); eq(w.lidCalls.at(-1), 'end', 'ended'); eq(k.lidReady, false, 'not ready after stop');
        k.check(); eq(w.lidCalls.at(-1), 'end', 'must never check in while off');
        k.start(); k.lid = false; eq(w.lidCalls.at(-1), 'end', 'ended when lid turned off'); eq(k.isOn, true, 'still on');
    },
    heatStopsAClosedLidOnBattery() {
        const w = world(), k = w.make(); k.lid = true; w.hot = true;
        w.power = {percent: 80, pluggedIn: true}; k.start(); eq(k.isOn, true, 'on while plugged in');
        w.power = {percent: 80, pluggedIn: false}; k.check(); eq(k.isOn, false, 'off when hot on battery');
        eq(w.lidCalls.at(-1), 'end', 'lid ended'); eq(k.notice, {kind: 'hot'}, 'notice');
    },
    oneSessionLengthIsNotSaved() {
        const w = world(), k = w.make(), now = Date.now();
        k.minutes = 60; k.start(480, now);
        eq(k.endsAt, now + 480 * 60_000, 'endsAt'); eq(k.minutes, 60, 'saved minutes'); eq(k.selected, 480, 'selected');
        k.stop(); eq(k.selected, 60, 'selected after stop');
    },
    screenSettingRenewsTheBlock() {
        const w = world(), k = w.make();
        k.start(); eq(w.held, 'screen', 'screen kept on by default');
        k.screenOn = false; eq(w.held, 'system', 'system only');
    },
    refusedBlockTurnsOff() {
        const w = world(); w.sys.hold = () => false;
        const k = w.make(); k.start();
        eq(k.isOn, false, 'off'); eq(k.notice, {kind: 'refused'}, 'notice'); eq(w.timers, 0, 'no timer');
    },
};

for (const [name, test] of Object.entries(tests)) {
    const before = failures;
    test();
    print(`${failures === before ? 'ok  ' : 'FAIL'} ${name}`);
}
print(failures ? `\n${failures} check(s) failed` : '\nall passed');
if (failures)
    System.exit(1);
