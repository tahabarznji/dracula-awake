// Dracula for GNOME: keeps the computer awake, even with the lid closed.
// A port of https://github.com/tahabarznji/dracula-awake (macOS) to GNOME Shell.

import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

import {Keeper} from './keeper.js';
import {Indicator} from './panel.js';
import {Service} from './service.js';
import {Store, System} from './system.js';

// When the screen locks, GNOME Shell disables the extensions that don't run on the lock screen,
// and with them every extension enabled after them, which it then enables again ("rebasing").
// A disable that happens while locked is such a pass, so the running session is kept here and
// picked up by the enable that follows, instead of letting the computer sleep.
let kept = null;

export default class DraculaExtension extends Extension {
    enable() {
        if (kept) {
            ({system: this._system, keeper: this._keeper} = kept);
            kept = null;
        } else {
            this._system = new System();
            this._keeper = new Keeper({sys: this._system, store: new Store()});
        }
        this._indicator = new Indicator(this._keeper, this.path);
        Main.panel.addToStatusArea(this.uuid, this._indicator);
        this._service = new Service(this._keeper);
        this._modeId = Main.sessionMode.connect('updated', () => this._syncLocked());
        this._syncLocked();
    }

    // This extension also runs on the lock screen ("unlock-dialog" in metadata.json), because
    // closing the lid locks the screen and the computer must stay awake then. While locked it
    // shows nothing: the icon is hidden and its panel closed. It keeps only its sleep block.
    _syncLocked() {
        const locked = Main.sessionMode.isLocked;
        if (locked)
            this._indicator.menu.close();
        this._indicator.container.visible = !locked;
    }

    disable() {
        Main.sessionMode.disconnect(this._modeId);
        this._service.destroy();
        this._indicator.destroy();
        if (Main.sessionMode.isLocked) {
            kept = {system: this._system, keeper: this._keeper};
        } else {
            this._keeper.stop();
            this._system.destroy();
        }
        this._modeId = this._service = this._keeper = this._indicator = this._system = null;
    }
}
