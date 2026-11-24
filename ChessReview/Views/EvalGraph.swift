import SwiftUI
import Charts

struct EvalGraph: View {
    let wp: [Double]
    let moves: [ReviewedMove]
    var current: Int? = nil
    var onSelect: ((Int) -> Void)? = nil

    private var markers: [ReviewedMove] {
        moves.filter { [.brilliant, .great, .inaccuracy, .mistake, .miss, .blunder].contains($0.moveClass) }
    }

    var body: some View {
        Chart {
            ForEach(Array(wp.enumerated()), id: \.offset) { i, v in
                AreaMark(x: .value("Ply", i), yStart: .value("Base", 0), yEnd: .value("White", v))
                    .foregroundStyle(Color.white.opacity(0.95))
                    .interpolationMethod(.linear)
            }
            RuleMark(y: .value("Mid", 50)).foregroundStyle(Color.gray.opacity(0.7))
            ForEach(markers) { m in
                PointMark(x: .value("Ply", m.ply + 1), y: .value("WP", wp[m.ply + 1]))
                    .foregroundStyle(m.moveClass.color)
                    .symbolSize(28)
            }
            if let c = current {
                RuleMark(x: .value("Current", c)).foregroundStyle(Color.yellow.opacity(0.8))
            }
        }
        .chartYScale(domain: 0...100)
        .chartXScale(domain: 0...max(1, wp.count - 1))
        .chartYAxis(.hidden)
        .chartXAxis(.hidden)
        .chartLegend(.hidden)
        .chartPlotStyle { $0.background(Color(white: 0.28)) }
        .chartOverlay { proxy in
            GeometryReader { g in
                Rectangle().fill(Color.clear).contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance: 0).onChanged { v in
                        guard let frame = proxy.plotFrame else { return }
                        let x = v.location.x - g[frame].origin.x
                        if let p: Double = proxy.value(atX: x) {
                            onSelect?(max(0, min(wp.count - 1, Int(p.rounded()))))
                        }
                    })
            }
        }
        .frame(height: 90)
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}
