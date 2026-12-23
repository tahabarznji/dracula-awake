// Lets the `dracula` terminal command start, stop and ask the running extension. Replaces Remote.swift.
// Only processes in your own login session can reach the session bus.

import Gio from 'gi://Gio';

import {MAX_MINUTES} from './keeper.js';

export const BUS_NAME = 'local.DraculaAwake';
const PATH = '/local/DraculaAwake';
const XML = `
<node>
  <interface name="local.DraculaAwake">
    <method name="Start">
      <arg type="i" direction="in" name="minutes"/>
      <arg type="s" direction="out" name="status"/>
    </method>
    <method name="Stop">
      <arg type="s" direction="out" name="status"/>
    </method>
    <method name="Status">
      <arg type="s" direction="out" name="status"/>
    </method>
  </interface>
</node>`;

export class Service {
    constructor(keeper) {
        this._keeper = keeper;
        this._object = Gio.DBusExportedObject.wrapJSObject(XML, this);
        this._object.export(Gio.DBus.session, PATH);
        this._nameId = Gio.bus_own_name_on_connection(Gio.DBus.session, BUS_NAME, Gio.BusNameOwnerFlags.NONE, null, null);
    }

    /** minutes < 0 uses the time chosen in the panel; 0 means no limit. */
    Start(minutes) {
        this._keeper.start(minutes < 0 ? null : Math.min(minutes, MAX_MINUTES));
        return this.Status();
    }

    Stop() {
        this._keeper.stop();
        return this.Status();
    }

    Status() {
        return JSON.stringify(this._keeper.status());
    }

    destroy() {
        Gio.bus_unown_name(this._nameId);
        this._object.unexport();
    }
}
