import Foundation

/// 스티커 탭 묶음: 기분 · 블롭 · 효과 · 데코 (rawValue 는 화면 식별자 `stamp.shelf.<rawValue>` 에 쓰인다)
enum StickerShelf: String, CaseIterable, Identifiable {
    case mood
    /// 블롭 표정: 말랑한 덩어리 + 손그림 표정 (`blob*` 두들)
    case blob
    case effect
    case deco

    var id: String { rawValue }

    var title: String {
        switch self {
        case .mood: return "기분"
        case .blob: return "블롭"
        case .effect: return "효과"
        case .deco: return "데코"
        }
    }
}

/// 스티커 탭 두들 라이브러리 (기분 · 효과 · 데코 60종 + 블롭 표정 23종). 프리셋 id 는 `st.<rawValue>` — 저장 파일에 들어가므로 바꾸지 않는다.
/// 그림은 `DoodleStickerShapes` (tools/doodle-stickers 에서 자동 생성):
/// 기분 · 효과 · 데코 모두 고정 포인트 색 채움 + 스탬프 색 테두리. 채움 위 눈 · 입 같은 안쪽 디테일은 고정 진한 색.
/// (`bangs` · `questions` 는 효과 묶음 `fxExclaim` · `fxQuestion` 과 겹쳐 편집기 목록에서 숨긴 예전 선 그림)
/// 블롭(`blob*`)은 외곽선 없는 단색 덩어리 + 고정 차콜 표정이라 스탬프 색을 바꿔도 그대로다.
/// rawValue 는 `GraphicSticker` 와 겹치지 않는다 (자체 점검이 확인).
enum DoodleSticker: String, CaseIterable, Identifiable {
    // 기분 (표정 · 손)
    case smile, heartEyes, wink, tongueWink, bigGrin, teary, miniSmiles, smileOK, sunnySmile, happyPhone
    case catAwake, catSleepy, handThumb, handV, handOK
    // 효과 (만화 마크)
    case fxSweat, fxExclaim, fxQuestion, fxSparkleYellow, fxSparkleRed, fxHearts, fxSigh, fxAnger, fxShootingStars
    case fxSplash, fxNotes, fxFlowers, fxBoom, fxBolts, fxSwirls, fxTangle, fxEmphasis, fxBatteryLow, fxBatteryFull, fxFireworks
    // 데코 (하트 · 반짝이 · 자연 · 말풍선 · 소품)
    case starsTrio, starsTwinkle, heartsRow, heartsScatter, heartsColorful, heartShaky, flowersTrio, leafBranch
    case rainbowCloud, moonHearts, ribbons, heartBulb, clefHeart, thankYou, thoughtHeart, thoughtTangle
    case bubbleHeart, bubbleZzz, loveLetter, dropsSide, dropsTall, bangs, questions, coffeeHeart, strawberryCake
    // 블롭 표정 (기쁨 · 시크 · 당황 · 슬픔 · 장난)
    case blobSmile, blobSmirk, blobDazed, blobCalm, blobBeam, blobFlower
    case blobBlank, blobChic, blobSly, blobPeace
    case blobSweat, blobGasp, blobShock, blobStarry
    case blobAngry, blobCry, blobPout, blobSad, blobSob
    case blobMoney, blobAngel, blobDevil, blobShades

    var id: String { rawValue }

    /// 편집기 스티커 목록에 보이는지. 숨긴 것도 예전 컷에서 계속 그려지도록 enum · 그림은 남긴다.
    var isListed: Bool {
        switch self {
        case .bangs, .questions: return false
        default: return true
        }
    }

    var shelf: StickerShelf {
        if rawValue.hasPrefix("fx") { return .effect }
        if rawValue.hasPrefix("blob") { return .blob }
        switch self {
        case .smile, .heartEyes, .wink, .tongueWink, .bigGrin, .teary, .miniSmiles, .smileOK, .sunnySmile, .happyPhone,
             .catAwake, .catSleepy, .handThumb, .handV, .handOK:
            return .mood
        default:
            return .deco
        }
    }

    var title: String {
        switch self {
        case .smile: return "스마일"
        case .heartEyes: return "하트 눈"
        case .wink: return "윙크"
        case .tongueWink: return "메롱"
        case .bigGrin: return "활짝 웃음"
        case .teary: return "울상"
        case .miniSmiles: return "미니 스마일"
        case .smileOK: return "스마일 OK"
        case .sunnySmile: return "웃는 햇님"
        case .happyPhone: return "웃는 폰"
        case .catAwake: return "고양이"
        case .catSleepy: return "졸린 고양이"
        case .handThumb: return "최고"
        case .handV: return "브이"
        case .handOK: return "OK 손"
        case .fxSweat: return "땀방울"
        case .fxExclaim: return "느낌표"
        case .fxQuestion: return "물음표"
        case .fxSparkleYellow: return "노란 반짝"
        case .fxSparkleRed: return "빨간 반짝"
        case .fxHearts: return "분홍 하트"
        case .fxSigh: return "한숨"
        case .fxAnger: return "빡침"
        case .fxShootingStars: return "별똥별"
        case .fxSplash: return "물 튀김"
        case .fxNotes: return "음표"
        case .fxFlowers: return "꽃"
        case .fxBoom: return "쾅"
        case .fxBolts: return "번개"
        case .fxSwirls: return "어질어질"
        case .fxTangle: return "멘붕"
        case .fxEmphasis: return "강조선"
        case .fxBatteryLow: return "방전"
        case .fxBatteryFull: return "완충"
        case .fxFireworks: return "폭죽"
        case .starsTrio: return "별 셋"
        case .starsTwinkle: return "반짝 별"
        case .heartsRow: return "하트 셋"
        case .heartsScatter: return "흩날린 하트"
        case .heartsColorful: return "알록달록 하트"
        case .heartShaky: return "두근 하트"
        case .flowersTrio: return "꽃 세 송이"
        case .leafBranch: return "잎사귀"
        case .rainbowCloud: return "무지개"
        case .moonHearts: return "달과 하트"
        case .ribbons: return "리본"
        case .heartBulb: return "하트 전구"
        case .clefHeart: return "음악 하트"
        case .thankYou: return "Thank you"
        case .thoughtHeart: return "하트 생각"
        case .thoughtTangle: return "복잡한 생각"
        case .bubbleHeart: return "하트 말풍선"
        case .bubbleZzz: return "쿨쿨"
        case .loveLetter: return "하트 편지"
        case .dropsSide: return "물방울"
        case .dropsTall: return "길쭉 물방울"
        case .bangs: return "!!!"
        case .questions: return "???"
        case .coffeeHeart: return "커피"
        case .strawberryCake: return "딸기 케이크"
        case .blobSmile: return "활짝 블롭"
        case .blobSmirk: return "곁눈 블롭"
        case .blobDazed: return "멍한 블롭"
        case .blobCalm: return "반달눈 블롭"
        case .blobBeam: return "방긋 블롭"
        case .blobFlower: return "꽃화관 블롭"
        case .blobBlank: return "무표정 블롭"
        case .blobChic: return "시크 블롭"
        case .blobSly: return "음흉 블롭"
        case .blobPeace: return "평온 블롭"
        case .blobSweat: return "식은땀 블롭"
        case .blobGasp: return "헉 블롭"
        case .blobShock: return "깜짝 블롭"
        case .blobStarry: return "별눈 블롭"
        case .blobAngry: return "화남 블롭"
        case .blobCry: return "엉엉 블롭"
        case .blobPout: return "시무룩 블롭"
        case .blobSad: return "울상 블롭"
        case .blobSob: return "오열 블롭"
        case .blobMoney: return "돈눈 블롭"
        case .blobAngel: return "천사 블롭"
        case .blobDevil: return "악마 블롭"
        case .blobShades: return "선글라스 블롭"
        }
    }
}

extension GraphicSticker {
    /// 스티커 탭 묶음. 기존 기분 스티커 → 기분, 방전 · 땀 번개 · 심박 → 효과, 나머지 → 데코.
    var shelf: StickerShelf {
        if isMood { return .mood }
        switch self {
        case .battery, .sweatBolt, .heartRate: return .effect
        default: return .deco
        }
    }
}
