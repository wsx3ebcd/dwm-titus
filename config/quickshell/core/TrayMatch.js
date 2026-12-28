// Does a tray item belong to the running window class? Both sides are
// lowercased and stripped to letters and digits, then compared by shared
// prefix or containment: "kirocrew-desktop" ~ "Kiro Crew_status_icon_1".
// shortcut: name based, so an unrelated app sharing a 5-letter prefix would match.
function norm(s) {
    return (s || "").toLowerCase().replace(/[^a-z0-9]/g, "");
}

function matches(item, appClass) {
    const cls = norm(appClass);
    if (cls.length < 4) return false;
    const keys = [item.id, item.title, item.icon];
    for (let i = 0; i < keys.length; i++) {
        const k = norm(keys[i]);
        if (k.length < 4) continue;
        if (k.indexOf(cls) >= 0 || cls.indexOf(k) >= 0) return true;
        let n = 0;
        while (n < k.length && n < cls.length && k[n] === cls[n]) n++;
        if (n >= 5) return true;
    }
    return false;
}

function find(items, appClass) {
    for (let i = 0; i < items.length; i++) {
        if (matches(items[i], appClass)) return items[i];
    }
    return null;
}
