import Testing
@testable import Fuzzy

private func score(_ q: String, _ c: String) -> Int? { Fuzzy.match(q, in: c)?.score }

@Suite struct FuzzyTests {
    @Test func requiresAnInOrderSubsequence() {
        #expect(Fuzzy.match("gp", in: "git push") != nil)
        #expect(Fuzzy.match("pg", in: "git push") == nil)
        #expect(Fuzzy.match("toolong", in: "tool") == nil)
    }

    @Test func positionsPointAtTheMatchedCharacters() {
        #expect(Fuzzy.match("gp", in: "git push")?.positions == [0, 4])
        #expect(Fuzzy.match("ofi", in: "Open File")?.positions == [0, 5, 6])
    }

    @Test func prefersWordStartsOverTheGreedyFirstHit() {
        // Greedy would take the "t" inside "cat"; the best alignment uses the start of "toy".
        #expect(Fuzzy.match("ct", in: "cat-toy")?.positions == [0, 4])
        // …but a consecutive run still beats a far-away word start.
        #expect(Fuzzy.match("sp", in: "split pane")?.positions == [0, 1])
    }

    @Test func wordBoundariesBeatMidWordMatches() {
        #expect(score("gp", "git push")! > score("gp", "grape")!)
        #expect(score("nf", "New File")! > score("nf", "Configure")!)
    }

    @Test func camelCaseCountsAsABoundary() {
        #expect(score("fb", "fooBar")! > score("fb", "fabric")!)
    }

    @Test func consecutiveRunsWin() {
        #expect(score("term", "Toggle Terminal")! > score("term", "the error message")!)
    }

    @Test func smartCase() {
        #expect(Fuzzy.match("readme", in: "README.md") != nil)
        #expect(Fuzzy.match("READ", in: "readme.md") == nil)
        #expect(Fuzzy.match("Read", in: "Readme.md") != nil)
    }

    @Test func foldsDiacritics() {
        #expect(Fuzzy.match("cafe", in: "Café Crème") != nil)
        #expect(Fuzzy.match("creme", in: "Café Crème")?.positions == [5, 6, 7, 8, 9])
    }

    @Test func emptyQueryMatchesEverything() {
        #expect(Fuzzy.match("", in: "anything") == FuzzyMatch(score: 0, positions: []))
        #expect(Fuzzy.match("  ", in: "anything")?.score == 0)
    }

    @Test func rankingIsStableAndPrefersShorter() {
        let commands = ["Open Recent", "Open", "Close Window", "Copy Path"]
        let ranked = Fuzzy.rank(commands, by: "open") { $0 }.map(\.item)
        #expect(ranked == ["Open", "Open Recent"])
        #expect(Fuzzy.rank(commands, by: "") { $0 }.map(\.item) == commands)
        #expect(Fuzzy.rank(commands, by: "cw") { $0 }.first?.item == "Close Window")
    }

    @Test func dpMatchesBruteForceOnRandomInputs() {
        // Enumerate every alignment of small queries and check the DP finds the best one.
        var rng = SystemRandomNumberGenerator()
        let alphabet = Array("abAB c-_")
        for _ in 0..<400 {
            let cand = Array((0..<Int.random(in: 1...9, using: &rng)).map { _ in alphabet.randomElement(using: &rng)! })
            let letters = cand.filter { $0.isLetter }.map { Character($0.lowercased()) }
            guard !letters.isEmpty else { continue }
            let query = String((0..<Int.random(in: 1...min(3, letters.count), using: &rng)).map { _ in letters.randomElement(using: &rng)! })
            let best = brute(Array(query), cand)
            let dp = Fuzzy.match(query, in: String(cand))
            #expect((dp == nil) == (best == nil), "\(query) in \(String(cand))")
            if let dp, let best { #expect(dp.score == best, "\(query) in \(String(cand))") }
        }
    }

    private func brute(_ q: [Character], _ c: [Character]) -> Int? {
        let bonus = c.indices.map { Fuzzy.bonusAt($0, c) }
        let qn = q.map { Fuzzy.normalize($0, false) }, cn = c.map { Fuzzy.normalize($0, false) }
        var best: Int?
        func go(_ i: Int, _ last: Int, _ acc: Int) {
            if i == q.count { best = max(best ?? .min, acc); return }
            for j in (last + 1)..<max(last + 1, c.count) where cn[j] == qn[i] {
                go(i + 1, j, acc + (i == 0 ? Fuzzy.firstScore(j, bonus) : Fuzzy.step(from: last, to: j, bonus)))
            }
        }
        go(0, -1, 0)
        return best.map { $0 - (c.count - q.count) / 4 }
    }
}
