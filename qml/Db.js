.pragma library
.import QtQuick.LocalStorage 2.0 as LS

// Datos de la app: tarjetas, etiquetas y repetición espaciada.
// JavaScript de Qt 5.6 (ES5): sin let/const, sin funciones flecha, sin plantillas.

var DAY = 24 * 3600 * 1000;
var NEW_PER_DAY = 10;
var _db = null;

function db() {
    if (_db) return _db;
    _db = LS.LocalStorage.openDatabaseSync("dualsubs-frases", "", "Frases", 5000000);
    _db.transaction(function (tx) {
        tx.executeSql("CREATE TABLE IF NOT EXISTS cards (" +
            "id INTEGER PRIMARY KEY AUTOINCREMENT, front TEXT NOT NULL, back TEXT, note TEXT, " +
            "created INTEGER, due INTEGER, interval REAL DEFAULT 0, ease REAL DEFAULT 2.5, " +
            "reps INTEGER DEFAULT 0, lapses INTEGER DEFAULT 0, learned INTEGER DEFAULT 0)");
        tx.executeSql("CREATE TABLE IF NOT EXISTS labels (card_id INTEGER, label TEXT, PRIMARY KEY (card_id, label))");
        tx.executeSql("CREATE TABLE IF NOT EXISTS log (day TEXT, new_seen INTEGER, PRIMARY KEY (day))");
        tx.executeSql("CREATE TABLE IF NOT EXISTS settings (key TEXT PRIMARY KEY, value TEXT)");
    });
    return _db;
}

function now() { return new Date().getTime(); }

function today() {
    var d = new Date();
    return d.getFullYear() + "-" + (d.getMonth() + 1) + "-" + d.getDate();
}

// ---------------------------------------------------------------- ajustes

function setting(key, fallback) {
    var v = fallback;
    db().readTransaction(function (tx) {
        var r = tx.executeSql("SELECT value FROM settings WHERE key = ?", [key]);
        if (r.rows.length) v = r.rows.item(0).value;
    });
    return v;
}

function setSetting(key, value) {
    db().transaction(function (tx) {
        tx.executeSql("INSERT OR REPLACE INTO settings (key, value) VALUES (?, ?)", [key, String(value)]);
    });
}

// ---------------------------------------------------------------- etiquetas

function cleanLabels(text) {
    var out = [], seen = {};
    var parts = String(text || "").split(",");
    for (var i = 0; i < parts.length; i++) {
        var l = parts[i].replace(/^\s+|\s+$/g, "").replace(/\s+/g, " ");
        var k = l.toLowerCase();
        if (l.length && !seen[k]) { seen[k] = true; out.push(l); }
    }
    return out;
}

function labelsOf(tx, id) {
    var r = tx.executeSql("SELECT label FROM labels WHERE card_id = ? ORDER BY label COLLATE NOCASE", [id]);
    var out = [];
    for (var i = 0; i < r.rows.length; i++) out.push(r.rows.item(i).label);
    return out;
}

/** [{label, total, due}] ordenadas por nombre */
function labelSummary() {
    var out = [];
    var t = now();
    db().readTransaction(function (tx) {
        var r = tx.executeSql(
            "SELECT l.label AS label, COUNT(*) AS total, " +
            "SUM(CASE WHEN c.reps > 0 AND c.due <= ? THEN 1 ELSE 0 END) AS due, " +
            "SUM(CASE WHEN c.reps = 0 THEN 1 ELSE 0 END) AS fresh " +
            "FROM labels l JOIN cards c ON c.id = l.card_id GROUP BY l.label ORDER BY l.label COLLATE NOCASE", [t]);
        for (var i = 0; i < r.rows.length; i++) {
            var it = r.rows.item(i);
            out.push({ label: it.label, total: it.total, due: it.due || 0, fresh: it.fresh || 0 });
        }
    });
    return out;
}

function allLabels() {
    var s = labelSummary(), out = [];
    for (var i = 0; i < s.length; i++) out.push(s[i].label);
    return out;
}

// ---------------------------------------------------------------- tarjetas

function rowToCard(tx, it) {
    return {
        id: it.id, front: it.front, back: it.back || "", note: it.note || "",
        due: it.due, interval: it.interval, ease: it.ease, reps: it.reps, lapses: it.lapses,
        labels: labelsOf(tx, it.id)
    };
}

function getCard(id) {
    var c = null;
    db().readTransaction(function (tx) {
        var r = tx.executeSql("SELECT * FROM cards WHERE id = ?", [id]);
        if (r.rows.length) c = rowToCard(tx, r.rows.item(0));
    });
    return c;
}

/** Lista para la pantalla de tarjetas. label vacío = todas; search filtra por texto. */
function listCards(label, search) {
    var out = [];
    var q = "%" + String(search || "").toLowerCase() + "%";
    db().readTransaction(function (tx) {
        var r;
        if (label)
            r = tx.executeSql("SELECT c.* FROM cards c JOIN labels l ON l.card_id = c.id WHERE l.label = ? " +
                "AND (lower(c.front) LIKE ? OR lower(c.back) LIKE ?) ORDER BY c.created DESC", [label, q, q]);
        else
            r = tx.executeSql("SELECT * FROM cards WHERE lower(front) LIKE ? OR lower(back) LIKE ? " +
                "ORDER BY created DESC", [q, q]);
        for (var i = 0; i < r.rows.length; i++) out.push(rowToCard(tx, r.rows.item(i)));
    });
    return out;
}

function saveCard(id, front, back, note, labelsText) {
    front = String(front || "").replace(/^\s+|\s+$/g, "");
    if (!front.length) return -1;
    var labels = cleanLabels(labelsText);
    var cardId = id;
    db().transaction(function (tx) {
        if (cardId > 0) {
            tx.executeSql("UPDATE cards SET front = ?, back = ?, note = ? WHERE id = ?", [front, back, note, cardId]);
            tx.executeSql("DELETE FROM labels WHERE card_id = ?", [cardId]);
        } else {
            var r = tx.executeSql("INSERT INTO cards (front, back, note, created, due) VALUES (?, ?, ?, ?, ?)",
                [front, back, note, now(), now()]);
            cardId = parseInt(r.insertId, 10);
        }
        for (var i = 0; i < labels.length; i++)
            tx.executeSql("INSERT OR IGNORE INTO labels (card_id, label) VALUES (?, ?)", [cardId, labels[i]]);
    });
    return cardId;
}

function deleteCard(id) {
    db().transaction(function (tx) {
        tx.executeSql("DELETE FROM labels WHERE card_id = ?", [id]);
        tx.executeSql("DELETE FROM cards WHERE id = ?", [id]);
    });
}

function countAll() {
    var n = { total: 0, due: 0, fresh: 0 };
    db().readTransaction(function (tx) {
        var r = tx.executeSql("SELECT COUNT(*) AS total, " +
            "SUM(CASE WHEN reps > 0 AND due <= ? THEN 1 ELSE 0 END) AS due, " +
            "SUM(CASE WHEN reps = 0 THEN 1 ELSE 0 END) AS fresh FROM cards", [now()]);
        var it = r.rows.item(0);
        n.total = it.total || 0; n.due = it.due || 0; n.fresh = it.fresh || 0;
    });
    return n;
}

// ---------------------------------------------------------------- repaso

function newSeenToday() {
    var n = 0;
    db().readTransaction(function (tx) {
        var r = tx.executeSql("SELECT new_seen FROM log WHERE day = ?", [today()]);
        if (r.rows.length) n = r.rows.item(0).new_seen;
    });
    return n;
}

function markNewSeen() {
    var n = newSeenToday() + 1;
    db().transaction(function (tx) {
        tx.executeSql("INSERT OR REPLACE INTO log (day, new_seen) VALUES (?, ?)", [today(), n]);
    });
}

/** Cola de la sesión: primero las pendientes (las más atrasadas antes), luego nuevas hasta el límite diario. */
function sessionQueue(label) {
    var due = [], fresh = [];
    var room = Math.max(0, parseInt(setting("new_per_day", NEW_PER_DAY), 10) - newSeenToday());
    var t = now();
    db().readTransaction(function (tx) {
        var join = label ? " JOIN labels l ON l.card_id = c.id AND l.label = ? " : " ";
        var args = label ? [label, t] : [t];
        var r = tx.executeSql("SELECT c.* FROM cards c" + join + "WHERE c.reps > 0 AND c.due <= ? ORDER BY c.due", args);
        for (var i = 0; i < r.rows.length; i++) due.push(rowToCard(tx, r.rows.item(i)));
        if (room > 0) {
            var r2 = tx.executeSql("SELECT c.* FROM cards c" + join + "WHERE c.reps = 0 ORDER BY c.created LIMIT " + room,
                label ? [label] : []);
            for (var j = 0; j < r2.rows.length; j++) fresh.push(rowToCard(tx, r2.rows.item(j)));
        }
    });
    return due.concat(fresh);
}

/**
 * Programa la siguiente vez (SM-2 simplificado). grade: 0 otra vez, 1 difícil, 2 bien, 3 fácil.
 * Devuelve true si la tarjeta debe volver en esta misma sesión.
 */
function answer(card, grade) {
    var interval = card.interval || 0, ease = card.ease || 2.5, lapses = card.lapses || 0;
    var wasNew = card.reps === 0;
    var again = false, due;
    if (grade === 0) {
        if (interval > 0) lapses++;
        interval = 0;
        ease = Math.max(1.3, ease - 0.2);
        due = now() + 10 * 60 * 1000;          // dentro de 10 minutos
        again = true;
    } else {
        if (grade === 1) { interval = interval === 0 ? 1 : Math.max(1, interval * 1.2); ease = Math.max(1.3, ease - 0.15); }
        else if (grade === 2) { interval = interval === 0 ? 1 : (interval < 3 ? 3 : interval * ease); }
        else { interval = interval === 0 ? 4 : interval * ease * 1.3; ease = ease + 0.15; }
        interval = Math.min(interval, 365);
        due = now() + Math.round(interval * DAY);
    }
    db().transaction(function (tx) {
        tx.executeSql("UPDATE cards SET interval = ?, ease = ?, due = ?, reps = reps + 1, lapses = ? WHERE id = ?",
            [interval, ease, due, lapses, card.id]);
    });
    if (wasNew) markNewSeen();
    card.interval = interval; card.ease = ease; card.due = due; card.reps = (card.reps || 0) + 1; card.lapses = lapses;
    return again;
}

/** Texto corto de cuándo vuelve una tarjeta con esa nota (para los botones). */
function previewInterval(card, grade) {
    var interval = card.interval || 0, ease = card.ease || 2.5;
    if (grade === 0) return "10 min";
    if (grade === 1) interval = interval === 0 ? 1 : Math.max(1, interval * 1.2);
    else if (grade === 2) interval = interval === 0 ? 1 : (interval < 3 ? 3 : interval * ease);
    else interval = interval === 0 ? 4 : interval * ease * 1.3;
    interval = Math.min(interval, 365);
    if (interval < 1.5) return "1 día";
    if (interval < 30) return Math.round(interval) + " días";
    if (interval < 365) return Math.round(interval / 30) + " meses";
    return "1 año";
}

// ------------------------------------------------------- corregir lo escrito

function stripAccents(s) {
    var from = "áàâäãåéèêëíìîïóòôöõúùûüñçœæ", to = "aaaaaaeeeeiiiiooooouuuuncoa";
    var out = "";
    for (var i = 0; i < s.length; i++) {
        var k = from.indexOf(s.charAt(i));
        out += k >= 0 ? to.charAt(k) : s.charAt(i);
    }
    return out;
}

/** Palabras con su forma original (para mostrar) y normalizada (para comparar). */
function tokens(s) {
    return String(s || "")
        .replace(/[’']/g, "' ").replace(/[.,;:!?¡¿"«»()\[\]…\-–—]/g, " ")
        .split(/\s+/).filter(function (w) { return w.length > 0; })
        .map(function (w) { return { orig: w, norm: w.toLowerCase() }; });
}

/**
 * Compara lo escrito con la frase correcta, palabra a palabra.
 * Devuelve {score: 0..1, parts: [{w, st}]} con st = ok | accent | wrong | missing sobre la frase correcta,
 * y extra: palabras escritas que sobran.
 */
function compare(typed, expected) {
    var ta = tokens(typed), tb = tokens(expected);
    var a = ta.map(function (t) { return t.norm; }), b = tb.map(function (t) { return t.norm; });
    var n = a.length, m = b.length, i, j;
    var L = [];
    for (i = 0; i <= n; i++) { L.push([]); for (j = 0; j <= m; j++) L[i].push(0); }
    function same(x, y) { return x === y || stripAccents(x) === stripAccents(y); }
    for (i = n - 1; i >= 0; i--)
        for (j = m - 1; j >= 0; j--)
            L[i][j] = same(a[i], b[j]) ? L[i + 1][j + 1] + 1 : Math.max(L[i + 1][j], L[i][j + 1]);
    var parts = [], extra = [], okCount = 0;
    i = 0; j = 0;
    while (i < n && j < m) {
        if (same(a[i], b[j])) {
            var st = a[i] === b[j] ? "ok" : "accent";
            if (st === "ok") okCount++; else okCount += 0.5;
            parts.push({ w: tb[j].orig, st: st }); i++; j++;
        } else if (L[i + 1][j] >= L[i][j + 1]) { extra.push(ta[i].orig); i++; }
        else { parts.push({ w: tb[j].orig, st: "missing" }); j++; }
    }
    while (j < m) { parts.push({ w: tb[j].orig, st: "missing" }); j++; }
    while (i < n) { extra.push(ta[i].orig); i++; }
    var score = m ? okCount / Math.max(m, n) : 0;
    return { score: score, parts: parts, extra: extra };
}
