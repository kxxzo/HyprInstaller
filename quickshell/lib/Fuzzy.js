.pragma library

// Damerau-Levenshtein distance (adjacent swaps count as one edit). Short strings only.
function editDistance(a, b) {
    const m = a.length
    const n = b.length
    if (Math.abs(m - n) > 2)
        return 3

    const d = []
    for (let i = 0; i <= m; i++) {
        d.push([i])
        for (let j = 1; j <= n; j++)
            d[i].push(i === 0 ? j : 0)
    }

    for (let i = 1; i <= m; i++) {
        for (let j = 1; j <= n; j++) {
            const cost = a[i - 1] === b[j - 1] ? 0 : 1
            d[i][j] = Math.min(d[i - 1][j] + 1, d[i][j - 1] + 1, d[i - 1][j - 1] + cost)

            if (i > 1 && j > 1 && a[i - 1] === b[j - 2] && a[i - 2] === b[j - 1])
                d[i][j] = Math.min(d[i][j], d[i - 2][j - 2] + 1)
        }
    }

    return d[m][n]
}

// Matches "firefxo" / "frifox" to "firefox" by comparing the query with the start of
// the name and of each word. Returns 0 (no match) or ~160..220.
function typoScore(q, name) {
    if (q.length < 4)
        return 0

    const maxDist = q.length >= 7 ? 2 : 1
    const words = [name].concat(name.split(/[\s\-_.]+/).filter(w => w.length > 0))
    let best = 3

    for (const word of words) {
        for (let len = q.length - 1; len <= q.length + 1; len++) {
            if (len > word.length)
                continue

            best = Math.min(best, editDistance(q, word.slice(0, len)))
        }
    }

    return best <= maxDist ? 220 - best * 30 : 0
}

// Fuzzy subsequence matcher: every character of `q` must appear in `t` in order
// ("ffx" matches "firefox"). Both are expected lowercase. Returns 0 for no match,
// otherwise a score in 1..250 (kept below the exact / prefix / substring tiers).
// Consecutive characters and word starts score higher; long targets are penalised.
function fuzzyScore(q, t) {
    const needle = q.replace(/\s+/g, "")
    if (!needle)
        return 0

    let raw = 0
    let from = 0
    let prev = -2

    for (let i = 0; i < needle.length; i++) {
        const at = t.indexOf(needle[i], from)
        if (at < 0)
            return 0

        let gain = 1
        if (at === prev + 1)
            gain += 3
        if (at === 0 || " -_.".indexOf(t[at - 1]) >= 0)
            gain += 4

        raw += gain
        prev = at
        from = at + 1
    }

    return Math.max(1, Math.min(250, 20 + raw * 6 - (t.length - needle.length)))
}
