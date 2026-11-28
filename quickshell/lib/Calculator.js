.pragma library

const mathWords = {
    "sqrt": "Math.sqrt", "sin": "Math.sin", "cos": "Math.cos", "tan": "Math.tan",
    "asin": "Math.asin", "acos": "Math.acos", "atan": "Math.atan",
    "abs": "Math.abs", "floor": "Math.floor", "ceil": "Math.ceil", "round": "Math.round",
    "exp": "Math.exp", "ln": "Math.log", "log": "Math.log10",
    "pi": "Math.PI", "e": "Math.E", "mod": "%"
}

// Percent like a phone calculator:
//   a + b%  ->  a * (1 + b/100)     (10+10%  = 11)
//   a - b%  ->  a * (1 - b/100)     (200-25% = 150)
//   a * b%  ->  a * (b/100)         (50*10%  = 5)
//   b%      ->  b/100
// "a" is everything to the left at the same parenthesis level.
// Returns null if a "%" has no number before it.
function applyPercent(s) {
    let i = s.indexOf("%")

    while (i >= 0) {
        let j = i - 1
        while (j >= 0 && s[j] === " ")
            j--

        const numEnd = j + 1

        if (j >= 0 && s[j] === ")") {
            // "(5+5)%": the whole parenthesized group is the percentage value
            let depth = 0
            while (j >= 0) {
                if (s[j] === ")") {
                    depth++
                } else if (s[j] === "(") {
                    depth--
                    if (depth === 0)
                        break
                }
                j--
            }

            if (j < 0)
                return null

            j--
        } else {
            while (j >= 0 && /[0-9.]/.test(s[j]))
                j--
        }

        const numStart = j + 1
        if (numStart >= numEnd)
            return null

        const num = s.slice(numStart, numEnd)

        let k = numStart - 1
        while (k >= 0 && s[k] === " ")
            k--

        let left = ""
        let leftStart = 0

        if (k >= 0 && (s[k] === "+" || s[k] === "-")) {
            let depth = 0
            let l = k - 1

            while (l >= 0) {
                if (s[l] === ")") {
                    depth++
                } else if (s[l] === "(") {
                    if (depth === 0)
                        break
                    depth--
                }
                l--
            }

            leftStart = l + 1
            left = s.slice(leftStart, k)
        }

        if (left.trim() !== "") {
            s = s.slice(0, leftStart) + "(" + left + ")*(1" + s[k] + "(" + num + "/100))" + s.slice(i + 1)
        } else {
            s = s.slice(0, numStart) + "(" + num + "/100)" + s.slice(i + 1)
        }

        i = s.indexOf("%")
    }

    return s
}

// Returns the formatted result as a string, or null if the expression is invalid.
// Only digits, operators, parentheses and whitelisted math words ever reach eval().
function evaluate(expr) {
    // Decimal commas (2,5) are accepted as well as points.
    let s = expr.toLowerCase().replace(/,/g, ".").replace(/\s+/g, " ").trim()
    if (!s)
        return null

    if (/[^0-9a-z+\-*\/%^().\s]/.test(s))
        return null

    const words = s.match(/[a-z]+/g) || []
    for (const w of words) {
        if (!Object.prototype.hasOwnProperty.call(mathWords, w))
            return null
    }

    s = applyPercent(s)
    if (s === null)
        return null

    s = s.replace(/[a-z]+/g, w => mathWords[w]).replace(/\^/g, "**")

    try {
        const value = eval(s)
        if (typeof value !== "number" || !isFinite(value))
            return null

        return String(parseFloat(value.toPrecision(12)))
    } catch (e) {
        return null
    }
}
