import Foundation

/// The result of matching a query against one candidate.
public struct FuzzyMatch: Equatable, Sendable {
    public var score: Int
    /// Character offsets in the candidate that the query matched, for highlighting.
    public var positions: [Int]
}

/// fzf-style fuzzy matching: every query character must appear in order, and the best-scoring
/// alignment is found with dynamic programming rather than the first greedy one.
public enum Fuzzy {
    // Scoring constants, tuned so that word starts and runs dominate.
    static let match = 16
    static let gapStart = -3
    static let gapExtend = -1
    static let bonusBoundary = 8       // after a space, -, _, /, . or at the start
    static let bonusCamel = 7          // lowercase → Uppercase
    static let bonusConsecutive = 6
    static let bonusFirstChar = 4      // the very first character of the candidate

    public static func match(_ query: String, in candidate: String) -> FuzzyMatch? {
        let q = Array(query.filter { !$0.isWhitespace })
        guard !q.isEmpty else { return FuzzyMatch(score: 0, positions: []) }
        let c = Array(candidate)
        guard q.count <= c.count else { return nil }

        // Smart case: a capital in the query makes the whole match case-sensitive.
        let caseSensitive = q.contains { $0.isUppercase }
        let qn = q.map { normalize($0, caseSensitive) }
        let cn = c.map { normalize($0, caseSensitive) }

        // Quick reject: is the query a subsequence at all?
        var k = 0
        for ch in cn where k < qn.count && ch == qn[k] { k += 1 }
        guard k == qn.count else { return nil }

        let bonus = c.indices.map { bonusAt($0, c) }
        let n = qn.count, m = cn.count
        let none = Int.min / 4
        // h[i][j]: best score with query[0...i] matched and query[i] placed exactly at candidate[j].
        var h = Array(repeating: Array(repeating: none, count: m), count: n)
        var from = Array(repeating: Array(repeating: -1, count: m), count: n)   // previous column, for backtracking

        for j in 0..<m where cn[j] == qn[0] {
            h[0][j] = firstScore(j, bonus)
        }
        if n > 1 {
            for i in 1..<n {
                for j in i..<m where cn[j] == qn[i] {
                    for p in (i - 1)..<j where h[i - 1][p] > none {
                        let s = h[i - 1][p] + step(from: p, to: j, bonus)
                        if s > h[i][j] { h[i][j] = s; from[i][j] = p }
                    }
                }
            }
        }

        guard let endJ = (0..<m).max(by: { h[n - 1][$0] < h[n - 1][$1] }), h[n - 1][endJ] > none else { return nil }
        var positions = [endJ], j = endJ
        for i in stride(from: n - 1, to: 0, by: -1) { j = from[i][j]; positions.append(j) }
        // Shorter candidates win ties: "Open" should beat "Open Recent" for the query "open".
        let lengthPenalty = (m - n) / 4
        return FuzzyMatch(score: h[n - 1][endJ] - lengthPenalty, positions: positions.reversed())
    }

    /// Score for placing the first query character at column j.
    static func firstScore(_ j: Int, _ bonus: [Int]) -> Int {
        match + bonus[j] * 2 + (j == 0 ? bonusFirstChar : 0)
    }

    /// Score for placing the next query character at j when the previous one sits at p.
    static func step(from p: Int, to j: Int, _ bonus: [Int]) -> Int {
        if p == j - 1 { return match + max(bonus[j], bonusConsecutive) }
        return gapStart + gapExtend * (j - p - 2) + match + bonus[j]
    }

    /// Ranks candidates by score, best first, keeping the original order for ties.
    public static func rank<T>(_ items: [T], by query: String, key: (T) -> String) -> [(item: T, match: FuzzyMatch)] {
        items.enumerated()
            .compactMap { offset, item in match(query, in: key(item)).map { (offset, item, $0) } }
            .sorted { $0.2.score != $1.2.score ? $0.2.score > $1.2.score : $0.0 < $1.0 }
            .map { (item: $0.1, match: $0.2) }
    }

    static func normalize(_ ch: Character, _ caseSensitive: Bool) -> Character {
        let folded = String(ch).folding(options: caseSensitive ? [.diacriticInsensitive] : [.diacriticInsensitive, .caseInsensitive], locale: nil)
        return folded.first ?? ch
    }

    static func bonusAt(_ j: Int, _ c: [Character]) -> Int {
        guard j > 0 else { return bonusBoundary }
        let prev = c[j - 1], cur = c[j]
        if " -_/.:".contains(prev) { return bonusBoundary }
        if prev.isLowercase && cur.isUppercase { return bonusCamel }
        if !prev.isNumber && cur.isNumber { return bonusCamel }
        return 0
    }
}
