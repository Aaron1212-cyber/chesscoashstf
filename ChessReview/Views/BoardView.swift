import SwiftUI

struct ArrowShape: Shape {
    var from: CGPoint, to: CGPoint, width: CGFloat
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let dx = to.x - from.x, dy = to.y - from.y
        let len = max(1, hypot(dx, dy))
        let ux = dx / len, uy = dy / len
        let nx = -uy, ny = ux
        let head = width * 2.6
        let base = CGPoint(x: to.x - ux * head, y: to.y - uy * head)
        p.move(to: CGPoint(x: from.x + nx * width / 2, y: from.y + ny * width / 2))
        p.addLine(to: CGPoint(x: base.x + nx * width / 2, y: base.y + ny * width / 2))
        p.addLine(to: CGPoint(x: base.x + nx * width * 1.1, y: base.y + ny * width * 1.1))
        p.addLine(to: to)
        p.addLine(to: CGPoint(x: base.x - nx * width * 1.1, y: base.y - ny * width * 1.1))
        p.addLine(to: CGPoint(x: base.x - nx * width / 2, y: base.y - ny * width / 2))
        p.addLine(to: CGPoint(x: from.x - nx * width / 2, y: from.y - ny * width / 2))
        p.closeSubpath()
        return p
    }
}

struct BoardView: View {
    let position: Position
    var flipped = false
    var lastMove: Move? = nil
    var badge: MoveClass? = nil
    var arrow: Move? = nil

    private func center(_ sq: Int, _ s: CGFloat) -> CGPoint {
        let f = sq % 8, r = sq / 8
        let col = flipped ? 7 - f : f
        let row = flipped ? r : 7 - r
        return CGPoint(x: (CGFloat(col) + 0.5) * s, y: (CGFloat(row) + 0.5) * s)
    }

    var body: some View {
        GeometryReader { geo in
            let s = min(geo.size.width, geo.size.height) / 8
            ZStack(alignment: .topLeading) {
                ForEach(0..<64, id: \.self) { sq in
                    let c = center(sq, s)
                    let isLight = (sq / 8 + sq % 8) % 2 == 1
                    Rectangle().fill(isLight ? Theme.light : Theme.dark)
                        .frame(width: s, height: s).position(c)
                    if let lm = lastMove, sq == lm.from || sq == lm.to {
                        Rectangle().fill(Color.yellow.opacity(0.4)).frame(width: s, height: s).position(c)
                    }
                    if let p = position.board[sq] {
                        Text(p.glyph)
                            .font(.system(size: s * 0.82))
                            .foregroundStyle(p.color == .white ? Color.white : Color(white: 0.12))
                            .shadow(color: p.color == .white ? .black : .white.opacity(0.45), radius: 0.8)
                            .frame(width: s, height: s).position(c)
                    }
                }
                if let a = arrow {
                    ArrowShape(from: center(a.from, s), to: center(a.to, s), width: s * 0.18)
                        .fill(Color.green.opacity(0.75))
                }
                if let lm = lastMove, let b = badge {
                    let c = center(lm.to, s)
                    ClassBadge(cls: b, size: s * 0.42)
                        .position(x: c.x + s * 0.32, y: c.y - s * 0.32)
                }
            }
            .frame(width: s * 8, height: s * 8)
        }
        .aspectRatio(1, contentMode: .fit)
    }
}
