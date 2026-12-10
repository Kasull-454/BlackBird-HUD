.pragma library

// An entry of the "tiles" setting is a tile id, optionally followed by its own width as
// the number of tiles that share its row: "wifi" (the default width), "wifi:2" (half a row),
// "custom-k3f9a:1" (a whole row).

const widths = [1, 2, 3, 4];

function parse(entry) {
    const text = String(entry);
    const colon = text.lastIndexOf(":");
    if (colon > 0) {
        const n = parseInt(text.slice(colon + 1), 10);
        if (widths.includes(n)) {
            return { id: text.slice(0, colon), perRow: n };
        }
    }
    return { id: text, perRow: 0 };
}

function format(id, perRow) {
    return widths.includes(perRow) ? id + ":" + perRow : id;
}

function isCustom(id) {
    return String(id).startsWith("custom-");
}

function customUid(id) {
    return String(id).slice("custom-".length);
}

function newUid() {
    return Date.now().toString(36) + Math.floor(Math.random() * 1296).toString(36).padStart(2, "0");
}
