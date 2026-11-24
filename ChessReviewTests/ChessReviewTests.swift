import XCTest
@testable import ChessReview

final class RulesTests: XCTestCase {
    func testPerftStart() { XCTAssertEqual(Position.start.perft(3), 8902) }
    func testPerftKiwipete() {
        let p = Position(fen: "r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1")!
        XCTAssertEqual(p.perft(2), 2039)
    }
    func testPerftEndgame() {
        let p = Position(fen: "8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1")!
        XCTAssertEqual(p.perft(3), 2812)
    }
    func testPerftPromotions() {
        let p = Position(fen: "r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1")!
        XCTAssertEqual(p.perft(2), 264)
    }
    func testPGN() {
        let g = PGNParser.parse("[Event \"x\"]\n\n1. g4 {[%clk 0:10:00]} c6 2. Nf3 d5 3. d4 Bxg4 4. h3 Bxf3 1-0")
        XCTAssertEqual(g?.moves.count, 8)
        XCTAssertEqual(g?.sans.last, "Bxf3")
    }
    func testWinPercent() {
        XCTAssertEqual(WinPercent.fromCP(0), 50, accuracy: 0.001)
    }
}
