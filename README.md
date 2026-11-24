# Chess Review (iOS 17+, SwiftUI)

Chess.com games -> local Stockfish -> Chess.com-style Game Review
(classifications, accuracy, eval graph, replay with best-move arrows).

## Setup (needs Xcode 26 because ChessKitEngine's package uses Swift tools 6.2)
1. `brew install xcodegen`
2. Download the two NNUE files and drop them into `ChessReview/Resources/`:
   - nn-1111cefa1111.nnue
   - nn-37f18f62d772.nnue
   (https://tests.stockfishchess.org/nns , search by name). Without them the engine will not run.
3. `xcodegen` -> open `ChessReview.xcodeproj` -> set your Team -> run on device (simulator is slow).
4. Run the `ChessReviewTests` target first (perft tests verify the chess rules).

## Notes
- Engine: ChessKitEngine currently bundles **Stockfish 17**, not 18. To move to 18, swap `StockfishEngine`
  (the only file that imports the engine) for your own Stockfish 18 build + matching nets. Everything else
  talks to the `EngineService` protocol.
- Stockfish is GPLv3: App Store distribution requires GPL-compliant source. Personal/TestFlight use is fine.
- Data: Chess.com public API (username only, no login). MCP is not used.
- Analysis is cached per game+depth in Application Support and resumes if interrupted.
- Tuning: `ClassifierConfig` (thresholds) and `Accuracy` - compare against the "Chess.com reported" line
  shown on the summary screen when the game was reviewed on Chess.com.
- Never compiled in this environment (no Swift toolchain): expect a few small compile fixes.
