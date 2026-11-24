import Foundation

protocol EngineService {
    func analyze(fen: String, multiPV: Int, depth: Int) async throws -> PositionEval
}
