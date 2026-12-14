.pragma library

// KDE config files (kdeglobals and colour schemes) and colour schemes,
// worked out the way Plasma does it (plasma-workspace's colorsapplicator,
// KDE's KColorUtils), so KDE apps and Plasma see the same colours.

// ---------------------------------------------------------------- files

// A config file as blocks of lines, one per [Group] (the first one, with
// no name, holds anything before the first group): [{ name, lines }].
// Groups inside groups are named as in the file: "Colors:Header][Inactive".
function parse(text) {
    const blocks = [{ name: null, lines: [] }];
    for (const line of String(text || "").split("\n")) {
        const g = line.match(/^\s*\[(.*)\]\s*$/);
        if (g) blocks.push({ name: g[1], lines: [] });
        else blocks[blocks.length - 1].lines.push(line);
    }
    return blocks;
}

function keyOf(line) {
    if (/^\s*[#;]/.test(line)) return null;
    const eq = line.indexOf("=");
    if (eq <= 0) return null;
    return line.slice(0, eq).trim().replace(/\[\$[a-z]+\]$/, "");
}

// { group: { key: value } } (the last value wins)
function read(text) {
    const out = {};
    for (const b of parse(text)) {
        if (b.name === null) continue;
        const g = out[b.name] || (out[b.name] = {});
        for (const line of b.lines) {
            const k = keyOf(line);
            if (k !== null) g[k] = line.slice(line.indexOf("=") + 1).trim();
        }
    }
    return out;
}

function stringify(blocks) {
    const parts = [];
    for (const b of blocks) {
        // no blank lines at the ends of a group; one between groups
        const lines = b.lines.slice();
        while (lines.length > 0 && lines[lines.length - 1].trim() === "") lines.pop();
        if (b.name === null) {
            while (lines.length > 0 && lines[0].trim() === "") lines.shift();
            if (lines.length > 0) parts.push(lines.join("\n"));
        } else if (lines.length > 0) {
            parts.push("[" + b.name + "]\n" + lines.join("\n"));
        }
    }
    return parts.join("\n\n") + "\n";
}

function blockOf(blocks, group, create) {
    for (const b of blocks)
        if (b.name === group) return b;
    if (!create) return null;
    const b = { name: group, lines: [] };
    blocks.push(b);
    return b;
}

// Set (or, with null, remove) keys of a group: { key: value }
function setKeys(blocks, group, entries) {
    const b = blockOf(blocks, group, true);
    const left = Object.assign({}, entries);
    const lines = [];
    for (const line of b.lines) {
        const k = keyOf(line);
        if (k === null || !(k in entries)) {
            lines.push(line);
        } else if (k in left) {
            if (left[k] !== null) lines.push(k + "=" + left[k]);
            delete left[k];
        }
    }
    for (const k in left)
        if (left[k] !== null) lines.push(k + "=" + left[k]);
    b.lines = lines;
}

// Remove a group and the groups inside it
function deleteGroup(blocks, group) {
    for (const b of blocks)
        if (b.name === group || (b.name !== null && b.name.startsWith(group + "]["))) b.lines = [];
}

// ---------------------------------------------------------------- colours

// "r,g,b", "r,g,b,a" or "#rrggbb" to { r, g, b, a } (0-255), or null
function color(text) {
    if (text === undefined || text === null) return null;
    const s = String(text).trim();
    let m = s.match(/^(\d+)\s*,\s*(\d+)\s*,\s*(\d+)(?:\s*,\s*(\d+))?$/);
    if (m) return { r: clamp255(+m[1]), g: clamp255(+m[2]), b: clamp255(+m[3]), a: m[4] === undefined ? 255 : clamp255(+m[4]) };
    m = s.match(/^#([0-9a-f]{2})([0-9a-f]{2})([0-9a-f]{2})$/i);
    if (m) return { r: parseInt(m[1], 16), g: parseInt(m[2], 16), b: parseInt(m[3], 16), a: 255 };
    return null;
}

function clamp255(v) {
    return Math.max(0, Math.min(255, v));
}

// As KDE writes them: "r,g,b" ("r,g,b,a" when see-through)
function colorText(c) {
    return c.a === 255 ? c.r + "," + c.g + "," + c.b : c.r + "," + c.g + "," + c.b + "," + c.a;
}

function hex(c) {
    const h = v => ("0" + v.toString(16)).slice(-2);
    return "#" + h(c.r) + h(c.g) + h(c.b);
}

function fromF(r, g, b) {
    const ch = v => Math.round(Math.max(0, Math.min(1, v)) * 255);
    return { r: ch(r), g: ch(g), b: ch(b), a: 255 };
}

const BLACK = { r: 0, g: 0, b: 0, a: 255 };
const WHITE = { r: 255, g: 255, b: 255, a: 255 };

// KDE's HCY colour space (KColorSpaces::KHCY, Rec. 709)
const YC = [0.2126, 0.7152, 0.0722];
const norm = a => a < 1 ? (a > 0 ? a : 0) : 1;
const gamma = n => Math.pow(norm(n), 2.2);
const igamma = n => Math.pow(norm(n), 1 / 2.2);

function wrap(a) {
    const r = a % 1;
    return r < 0 ? 1 + r : (r > 0 ? r : 0);
}

function toHCY(c) {
    const r = gamma(c.r / 255), g = gamma(c.g / 255), b = gamma(c.b / 255);
    const y = r * YC[0] + g * YC[1] + b * YC[2];
    const p = Math.max(r, g, b), n = Math.min(r, g, b), d = 6 * (p - n);
    let h;
    if (n === p) h = 0;
    else if (r === p) h = (g - b) / d;
    else if (g === p) h = (b - r) / d + 1 / 3;
    else h = (r - g) / d + 2 / 3;
    const ch = (r === g && g === b) ? 0 : Math.max((y - n) / y, (p - y) / (1 - y));
    return { h: h, c: ch, y: y };
}

function fromHCY(k) {
    const h = wrap(k.h), c = norm(k.c), y = norm(k.y);
    const hs = h * 6;
    let th, tm;
    if (hs < 1) { th = hs; tm = YC[0] + YC[1] * th; }
    else if (hs < 2) { th = 2 - hs; tm = YC[1] + YC[0] * th; }
    else if (hs < 3) { th = hs - 2; tm = YC[1] + YC[2] * th; }
    else if (hs < 4) { th = 4 - hs; tm = YC[2] + YC[1] * th; }
    else if (hs < 5) { th = hs - 4; tm = YC[2] + YC[0] * th; }
    else { th = 6 - hs; tm = YC[0] + YC[2] * th; }
    let tn, to, tp;
    if (tm >= y) {
        tp = y + y * c * (1 - tm) / tm;
        to = y + y * c * (th - tm) / tm;
        tn = y - (y * c);
    } else {
        tp = y + (1 - y) * c;
        to = y + (1 - y) * c * (th - tm) / (1 - tm);
        tn = y - (1 - y) * c * tm / (1 - tm);
    }
    const [P, O, N] = [igamma(tp), igamma(to), igamma(tn)];
    if (hs < 1) return fromF(P, O, N);
    if (hs < 2) return fromF(O, P, N);
    if (hs < 3) return fromF(N, P, O);
    if (hs < 4) return fromF(N, O, P);
    if (hs < 5) return fromF(O, N, P);
    return fromF(P, N, O);
}

function luma(c) {
    return gamma(c.r / 255) * YC[0] + gamma(c.g / 255) * YC[1] + gamma(c.b / 255) * YC[2];
}

function contrastRatio(c1, c2) {
    const y1 = luma(c1), y2 = luma(c2);
    return y1 > y2 ? (y1 + 0.05) / (y2 + 0.05) : (y2 + 0.05) / (y1 + 0.05);
}

function lighten(c, ky, kc) {
    ky = ky === undefined ? 0.5 : ky;
    kc = kc === undefined ? 1 : kc;
    const k = toHCY(c);
    k.y = 1 - norm((1 - k.y) * (1 - ky));
    k.c = 1 - norm((1 - k.c) * kc);
    return fromHCY(k);
}

function darken(c, ky, kc) {
    ky = ky === undefined ? 0.5 : ky;
    kc = kc === undefined ? 1 : kc;
    const k = toHCY(c);
    k.y = norm(k.y * (1 - ky));
    k.c = norm(k.c * kc);
    return fromHCY(k);
}

// One colour over another (Qt keeps whole numbers: the fractions are cut off)
function alphaBlend(fg, fa, bg) {
    if (fa === 0) return bg;
    const mix = (f, b) => Math.floor(fa * f + (1 - fa) * b);
    return { r: mix(fg.r, bg.r), g: mix(fg.g, bg.g), b: mix(fg.b, bg.b), a: 255 };
}

function accentBackground(accent, background) {
    return alphaBlend(accent, 0.7, background || BLACK);
}

// Black or white text on the accent colour, dimmed when not active
function accentForeground(accent, active) {
    const text = contrastRatio(accent, WHITE) < 4.5 ? BLACK : WHITE;
    return alphaBlend(text, active ? 1 : 0.6, accent);
}

// Tint a colour with another, keeping its lightness (OKLab)
function toLinear(v) {
    v /= 255;
    return v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
}

function fromLinear(v) {
    return v <= 0.0031308 ? v * 12.92 : 1.055 * Math.pow(v, 1 / 2.4) - 0.055;
}

function toOKLab(c) {
    const r = toLinear(c.r), g = toLinear(c.g), b = toLinear(c.b);
    const l = Math.cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
    const m = Math.cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
    const s = Math.cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
    return {
        L: 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
        a: 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
        b: 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s,
    };
}

function fromOKLab(lab) {
    const l = Math.pow(lab.L + 0.3963377774 * lab.a + 0.2158037573 * lab.b, 3);
    const m = Math.pow(lab.L - 0.1055613458 * lab.a - 0.0638541728 * lab.b, 3);
    const s = Math.pow(lab.L - 0.0894841775 * lab.a - 1.2914855480 * lab.b, 3);
    const r = +4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s;
    const g = -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s;
    const b = -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s;
    const ch = v => fromLinear(Math.max(0, Math.min(1, v)));
    return fromF(ch(r), ch(g), ch(b));
}

function tint(base, withColor, factor) {
    const lab = toOKLab(base || BLACK);
    const w = toOKLab(withColor || BLACK);
    lab.a = lab.a + (w.a - lab.a) * factor;
    lab.b = lab.b + (w.b - lab.b) * factor;
    return fromOKLab(lab);
}

// ---------------------------------------------------------------- schemes

const SETS = ["Colors:View", "Colors:Window", "Colors:Button", "Colors:Selection",
              "Colors:Tooltip", "Colors:Complementary", "Colors:Header"];
const ROLES = ["BackgroundNormal", "BackgroundAlternate", "ForegroundNormal", "ForegroundInactive",
               "ForegroundActive", "ForegroundLink", "ForegroundVisited", "ForegroundNegative",
               "ForegroundNeutral", "ForegroundPositive", "DecorationFocus", "DecorationHover"];
const ACCENT_ROLES = ["ForegroundActive", "ForegroundLink", "DecorationFocus", "DecorationHover"];
const EFFECTS = ["Enable", "ChangeSelectionColor", "IntensityEffect", "IntensityAmount", "ColorEffect",
                 "ColorAmount", "Color", "ContrastEffect", "ContrastAmount"];

function bool(text, fallback) {
    if (text === undefined) return fallback;
    const s = String(text).trim().toLowerCase();
    return s === "true" || s === "1" || s === "yes" || s === "on";
}

// kdeglobals with a colour scheme put in, as System Settings does it.
//  name: the scheme's name (its file name without ".colors")
//  accent: "r,g,b" for an accent colour, "" for the scheme's own, or
//          undefined to keep the accent kdeglobals has
//  hash: the scheme file's SHA-1, which Plasma keeps to see it change
//  writeGeneral: false leaves the scheme's name and the accent colour out,
//           to be written afterwards so that apps are told (kwriteconfig6)
function applyScheme(globalsText, schemeText, name, accent, hash, writeGeneral) {
    const blocks = parse(globalsText);
    const globals = read(globalsText);
    const scheme = read(schemeText);
    const general = scheme["General"] || {};

    if (accent === undefined) accent = (globals["General"] || {})["AccentColor"] || "";
    const accentColor = accent ? color(accent) : null;
    const hasAccent = accentColor !== null && accentColor.a !== 0;
    const titlebarAccent = bool(general["TitlebarIsAccentColored"], bool(general["accentActiveTitlebar"], false));
    const tintAccent = general["TintFactor"] !== undefined;
    const tintFactor = tintAccent && !isNaN(parseFloat(general["TintFactor"])) ? parseFloat(general["TintFactor"]) : 0.15;
    const schemeColor = (group, key) => color((scheme[group] || {})[key]);
    const tinted = c => tint(c, accentColor, tintFactor);

    for (const set of SETS) {
        deleteGroup(blocks, set);
        if (set === "Colors:Header" && !scheme["Colors:Header"]) continue;
        const source = scheme[set] || {};
        const out = {};
        for (const role of ROLES) {
            if (hasAccent && ACCENT_ROLES.includes(role)) {
                if (role === "ForegroundLink") {
                    // links stay readable
                    let readable = accentColor;
                    const bg = color(source["BackgroundNormal"]) || BLACK;
                    if (contrastRatio(bg, readable) < 5)
                        readable = luma(readable) > luma(bg) ? lighten(readable) : darken(readable);
                    out[role] = colorText(readable);
                } else {
                    out[role] = colorText(accentColor);
                }
            } else if (hasAccent && tintAccent) {
                const base = color(source[role]);
                if (base) out[role] = colorText(tinted(base));
            } else if (source[role] !== undefined) {
                out[role] = source[role];
            }
        }
        if (set === "Colors:Selection" && hasAccent) {
            const bg = accentBackground(accentColor, schemeColor("Colors:View", "BackgroundNormal"));
            out["BackgroundNormal"] = out["BackgroundAlternate"] = colorText(bg);
            out["ForegroundNormal"] = out["ForegroundInactive"] = colorText(accentForeground(bg, true));
        }
        if (set === "Colors:Button" && hasAccent)
            out["BackgroundAlternate"] = colorText(accentBackground(accentColor, schemeColor("Colors:Button", "BackgroundNormal")));

        let inactive = null;
        if (scheme[set + "][Inactive"]) {
            const from = set === "Colors:Header" ? (scheme["Colors:Window"] || {}) : scheme[set + "][Inactive"];
            const src = scheme[set + "][Inactive"];
            inactive = {};
            for (const role of ROLES) {
                if (tintAccent) {
                    const base = color(src[role]);
                    if (base) inactive[role] = colorText(tinted(base));
                } else if (from[role] !== undefined) {
                    inactive[role] = from[role];
                }
            }
        }

        if (set === "Colors:Header" && hasAccent && titlebarAccent) {
            const windowBg = schemeColor("Colors:Window", "BackgroundNormal") || BLACK;
            const active = accentBackground(accentColor, windowBg);
            out["BackgroundNormal"] = colorText(active);
            out["ForegroundNormal"] = colorText(accentForeground(active, true));
            const dim = tinted(windowBg);
            inactive = inactive || {};
            inactive["BackgroundNormal"] = colorText(dim);
            inactive["ForegroundNormal"] = colorText(accentForeground(dim, false));
        }

        setKeys(blocks, set, out);
        if (inactive) setKeys(blocks, set + "][Inactive", inactive);
    }

    // Window title bars: the scheme's, or its header colours
    const wm = scheme["WM"] || {};
    const header = scheme["Colors:Header"] || scheme["Colors:Window"] || {};
    const headerInactive = scheme["Colors:Header][Inactive"] || header;
    const wmOut = {
        activeBackground: wm["activeBackground"] || header["BackgroundNormal"],
        activeForeground: wm["activeForeground"] || header["ForegroundNormal"],
        inactiveBackground: wm["inactiveBackground"] || headerInactive["BackgroundNormal"],
        inactiveForeground: wm["inactiveForeground"] || headerInactive["ForegroundNormal"],
        activeBlend: wm["activeBlend"] || header["BackgroundNormal"],
        inactiveBlend: wm["inactiveBlend"] || headerInactive["BackgroundNormal"],
    };
    if (hasAccent && (tintAccent || titlebarAccent)) {
        const windowBg = schemeColor("Colors:Window", "BackgroundNormal") || BLACK;
        if (tintAccent) {
            const dim = tinted(windowBg);
            if (!titlebarAccent) {
                wmOut.activeBackground = colorText(dim);
                wmOut.activeForeground = colorText(accentForeground(dim, true));
            }
            wmOut.inactiveBackground = colorText(dim);
            wmOut.inactiveForeground = colorText(accentForeground(dim, false));
        }
        if (titlebarAccent) {
            const active = accentBackground(accentColor, windowBg);
            wmOut.activeBackground = colorText(active);
            wmOut.activeForeground = colorText(accentForeground(active, true));
        }
    }
    for (const k in wmOut)
        if (wmOut[k] === undefined) delete wmOut[k];
    setKeys(blocks, "WM", wmOut);

    const kde = scheme["KDE"] || {};
    setKeys(blocks, "KDE", {
        frameContrast: kde["frameContrast"] !== undefined ? kde["frameContrast"] : "0.2",
        contrast: kde["contrast"] !== undefined ? kde["contrast"] : "7",
    });

    for (const group of ["ColorEffects:Inactive", "ColorEffects:Disabled"]) {
        const from = scheme[group] || {};
        const out = {};
        for (const k of EFFECTS) out[k] = from[k] !== undefined ? from[k] : "";
        setKeys(blocks, group, out);
    }

    const gen = writeGeneral === false ? {} : { ColorScheme: name, AccentColor: hasAccent ? colorText(accentColor) : null };
    if (hash) gen["ColorSchemeHash"] = hash;
    setKeys(blocks, "General", gen);
    return stringify(blocks);
}

// The colours to show a scheme with: { window, view, text, selection }
function preview(schemeText) {
    const s = read(schemeText);
    const pick = (g, k, fallback) => {
        const c = color((s[g] || {})[k]);
        return c ? hex(c) : fallback;
    };
    return {
        window: pick("Colors:Window", "BackgroundNormal", "#808080"),
        view: pick("Colors:View", "BackgroundNormal", "#808080"),
        text: pick("Colors:Window", "ForegroundNormal", "#000000"),
        selection: pick("Colors:Selection", "BackgroundNormal", "#3daee9"),
        header: pick("Colors:Header", "BackgroundNormal", pick("Colors:Window", "BackgroundNormal", "#808080")),
    };
}
