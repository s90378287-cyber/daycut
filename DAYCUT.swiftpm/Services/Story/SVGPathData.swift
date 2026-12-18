import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// SVG 경로 문자열(`d`)의 아주 작은 해석기.
/// 종목 스티커 그림(`SportStickerShapes`)처럼 코드로 만든 절대 좌표 경로만 읽는다:
/// M · L · Q · C · Z (대문자 = 절대 좌표). 같은 명령이 이어지면 명령 글자를 생략해도 된다.
enum SVGPathData {
    enum Command: Equatable {
        case move(CGPoint)
        case line(CGPoint)
        case quad(control: CGPoint, to: CGPoint)
        case cubic(control1: CGPoint, control2: CGPoint, to: CGPoint)
        case close
    }

    /// 경로 문자열 → 명령 목록. 모르는 글자나 숫자가 모자라면 그 앞까지만 읽는다.
    static func commands(_ d: String) -> [Command] {
        let tokens = tokenize(d)
        var result: [Command] = []
        var index = 0
        var current: Character?

        func number() -> CGFloat? {
            guard index < tokens.count, case .number(let value) = tokens[index] else { return nil }
            index += 1
            return value
        }
        func point() -> CGPoint? {
            guard let x = number(), let y = number() else { return nil }
            return CGPoint(x: x, y: y)
        }

        while index < tokens.count {
            if case .letter(let letter) = tokens[index] {
                current = letter
                index += 1
                if letter == "Z" || letter == "z" {
                    result.append(.close)
                    continue
                }
            }
            guard let command = current else { break }
            switch command {
            case "M":
                guard let p = point() else { return result }
                result.append(.move(p))
                current = "L" // M 뒤에 이어지는 좌표는 L
            case "L":
                guard let p = point() else { return result }
                result.append(.line(p))
            case "Q":
                guard let c = point(), let p = point() else { return result }
                result.append(.quad(control: c, to: p))
            case "C":
                guard let c1 = point(), let c2 = point(), let p = point() else { return result }
                result.append(.cubic(control1: c1, control2: c2, to: p))
            default:
                return result
            }
        }
        return result
    }

    private enum Token {
        case letter(Character)
        case number(CGFloat)
    }

    private static func tokenize(_ d: String) -> [Token] {
        var tokens: [Token] = []
        var buffer = ""
        func flush() {
            if !buffer.isEmpty, let value = Double(buffer) { tokens.append(.number(CGFloat(value))) }
            buffer = ""
        }
        for ch in d {
            if ch.isLetter && ch != "e" && ch != "E" {
                flush()
                tokens.append(.letter(ch))
            } else if ch == " " || ch == "," || ch == "\n" || ch == "\t" {
                flush()
            } else if ch == "-" && !buffer.isEmpty && buffer.last != "e" && buffer.last != "E" {
                flush()
                buffer.append(ch)
            } else {
                buffer.append(ch)
            }
        }
        flush()
        return tokens
    }
}

#if canImport(CoreGraphics)
extension SVGPathData {
    /// 경로 문자열 → CGPath
    static func path(_ d: String) -> CGPath {
        let path = CGMutablePath()
        for command in commands(d) {
            switch command {
            case .move(let p): path.move(to: p)
            case .line(let p): path.addLine(to: p)
            case .quad(let c, let p): path.addQuadCurve(to: p, control: c)
            case .cubic(let c1, let c2, let p): path.addCurve(to: p, control1: c1, control2: c2)
            case .close: path.closeSubpath()
            }
        }
        return path
    }
}
#endif
