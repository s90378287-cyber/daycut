import CoreGraphics

/// 기록 추가 화면(`AddCutView`)에서 저장 전에 한 번 맞추는 구도 (1.5): 핀치 확대 + 끌어 옮기기. 회전은 없다.
///
/// - 기준은 지금까지와 같은 9:16 꽉 채우기(aspect fill, 가운데). `scale` 1 · `offset` 0 이면 기본 구도(`isIdentity`)이고,
///   그때는 원본을 그대로 저장한다 (예전과 같은 속도 · 같은 파일).
/// - `offset` 은 9:16 칸 크기에 대한 비율 (x 0.1 = 칸 너비의 10% 만큼 오른쪽으로 옮김) — 미리보기 크기와 상관없다.
/// - 사진 · 영상은 늘 9:16 칸을 꽉 채운다: 확대는 1배 ~ `maxScale` 배, 이동은 빈 곳이 생기지 않는 만큼만 (`clamped`).
/// - 저장할 때 `cropRect` 로 보이는 부분만 잘라 9:16 파일로 굽는다 (`MediaFraming`).
///   `WorkoutCut` 저장 형식에는 구도가 남지 않는다 — 구운 파일이 곧 컷이다.
struct CutFraming: Equatable {
    var scale: CGFloat = 1
    var offset: CGSize = .zero

    static let identity = CutFraming()
    static let maxScale: CGFloat = 4
    /// 9:16 (가로 / 세로)
    static let aspect: CGFloat = 9.0 / 16.0

    /// 확대 · 이동이 없다 (반올림 오차는 무시)
    var isIdentity: Bool {
        abs(scale - 1) < 0.005 && abs(offset.width) < 0.001 && abs(offset.height) < 0.001
    }

    /// 9:16 칸(`frame`)을 꽉 채우는 가운데 정렬 크기 (aspect fill, 확대 전)
    static func fillSize(media: CGSize, frame: CGSize) -> CGSize {
        guard media.width > 0, media.height > 0 else { return frame }
        let ratio = max(frame.width / media.width, frame.height / media.height)
        return CGSize(width: media.width * ratio, height: media.height * ratio)
    }

    /// 확대 · 이동을 빈 곳이 생기지 않는 범위로 맞춘다
    func clamped(media: CGSize) -> CutFraming {
        let s = min(max(scale, 1), Self.maxScale)
        // 비율 좌표라 칸 크기는 아무 값이나 같다 (9:16 단위 칸)
        let frame = CGSize(width: Self.aspect, height: 1)
        let fill = Self.fillSize(media: media, frame: frame)
        let maxX = max(0, (fill.width * s - frame.width) / 2 / frame.width)
        let maxY = max(0, (fill.height * s - frame.height) / 2 / frame.height)
        return CutFraming(
            scale: s,
            offset: CGSize(
                width: min(max(offset.width, -maxX), maxX),
                height: min(max(offset.height, -maxY), maxY)
            )
        )
    }

    /// 9:16 칸(`frame`) 안에서 사진 · 영상이 놓이는 자리 (칸 왼쪽 위가 0, 0). 미리보기가 이 자리에 그린다.
    func displayRect(media: CGSize, frame: CGSize) -> CGRect {
        let framing = clamped(media: media)
        let fill = Self.fillSize(media: media, frame: frame)
        let size = CGSize(width: fill.width * framing.scale, height: fill.height * framing.scale)
        let center = CGPoint(
            x: frame.width / 2 + framing.offset.width * frame.width,
            y: frame.height / 2 + framing.offset.height * frame.height
        )
        return CGRect(x: center.x - size.width / 2, y: center.y - size.height / 2, width: size.width, height: size.height)
    }

    /// 9:16 칸에 보이는 부분을 원본(`media`, 회전을 반영한 화면 크기 · 픽셀) 좌표로. 늘 원본 안쪽이다.
    func cropRect(media: CGSize) -> CGRect {
        let frame = CGSize(width: Self.aspect, height: 1)
        let shown = displayRect(media: media, frame: frame)
        let toMedia = media.width / shown.width
        let rect = CGRect(
            x: -shown.minX * toMedia,
            y: -shown.minY * toMedia,
            width: frame.width * toMedia,
            height: frame.height * toMedia
        )
        return rect.intersection(CGRect(origin: .zero, size: media))
    }

    /// 핀치 · 끌기 중간 값: 시작 구도에서 `magnification` 배 · `translation`(점) 만큼 움직인 구도
    func adjusted(magnification: CGFloat, translation: CGSize, frame: CGSize, media: CGSize) -> CutFraming {
        guard frame.width > 0, frame.height > 0 else { return self }
        return CutFraming(
            scale: scale * magnification,
            offset: CGSize(
                width: offset.width + translation.width / frame.width,
                height: offset.height + translation.height / frame.height
            )
        )
        .clamped(media: media)
    }
}
