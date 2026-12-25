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
        case .mood: return L10n.s("기분")
        case .blob: return L10n.s("블롭")
        case .effect: return L10n.s("효과")
        case .deco: return L10n.s("데코")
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
        case .smile: return L10n.s("스마일")
        case .heartEyes: return L10n.s("하트 눈")
        case .wink: return L10n.s("윙크")
        case .tongueWink: return L10n.s("메롱")
        case .bigGrin: return L10n.s("활짝 웃음")
        case .teary: return L10n.s("울상")
        case .miniSmiles: return L10n.s("미니 스마일")
        case .smileOK: return L10n.s("스마일 OK")
        case .sunnySmile: return L10n.s("웃는 햇님")
        case .happyPhone: return L10n.s("웃는 폰")
        case .catAwake: return L10n.s("고양이")
        case .catSleepy: return L10n.s("졸린 고양이")
        case .handThumb: return L10n.s("최고")
        case .handV: return L10n.s("브이")
        case .handOK: return L10n.s("OK 손")
        case .fxSweat: return L10n.s("땀방울")
        case .fxExclaim: return L10n.s("느낌표")
        case .fxQuestion: return L10n.s("물음표")
        case .fxSparkleYellow: return L10n.s("노란 반짝")
        case .fxSparkleRed: return L10n.s("빨간 반짝")
        case .fxHearts: return L10n.s("분홍 하트")
        case .fxSigh: return L10n.s("한숨")
        case .fxAnger: return L10n.s("빡침")
        case .fxShootingStars: return L10n.s("별똥별")
        case .fxSplash: return L10n.s("물 튀김")
        case .fxNotes: return L10n.s("음표")
        case .fxFlowers: return L10n.s("꽃")
        case .fxBoom: return L10n.s("쾅")
        case .fxBolts: return L10n.s("번개")
        case .fxSwirls: return L10n.s("어질어질")
        case .fxTangle: return L10n.s("멘붕")
        case .fxEmphasis: return L10n.s("강조선")
        case .fxBatteryLow: return L10n.s("방전")
        case .fxBatteryFull: return L10n.s("완충")
        case .fxFireworks: return L10n.s("폭죽")
        case .starsTrio: return L10n.s("별 셋")
        case .starsTwinkle: return L10n.s("반짝 별")
        case .heartsRow: return L10n.s("하트 셋")
        case .heartsScatter: return L10n.s("흩날린 하트")
        case .heartsColorful: return L10n.s("알록달록 하트")
        case .heartShaky: return L10n.s("두근 하트")
        case .flowersTrio: return L10n.s("꽃 세 송이")
        case .leafBranch: return L10n.s("잎사귀")
        case .rainbowCloud: return L10n.s("무지개")
        case .moonHearts: return L10n.s("달과 하트")
        case .ribbons: return L10n.s("리본")
        case .heartBulb: return L10n.s("하트 전구")
        case .clefHeart: return L10n.s("음악 하트")
        case .thankYou: return "Thank you"
        case .thoughtHeart: return L10n.s("하트 생각")
        case .thoughtTangle: return L10n.s("복잡한 생각")
        case .bubbleHeart: return L10n.s("하트 말풍선")
        case .bubbleZzz: return L10n.s("쿨쿨")
        case .loveLetter: return L10n.s("하트 편지")
        case .dropsSide: return L10n.s("물방울")
        case .dropsTall: return L10n.s("길쭉 물방울")
        case .bangs: return "!!!"
        case .questions: return "???"
        case .coffeeHeart: return L10n.s("커피")
        case .strawberryCake: return L10n.s("딸기 케이크")
        case .blobSmile: return L10n.s("활짝 블롭")
        case .blobSmirk: return L10n.s("곁눈 블롭")
        case .blobDazed: return L10n.s("멍한 블롭")
        case .blobCalm: return L10n.s("반달눈 블롭")
        case .blobBeam: return L10n.s("방긋 블롭")
        case .blobFlower: return L10n.s("꽃화관 블롭")
        case .blobBlank: return L10n.s("무표정 블롭")
        case .blobChic: return L10n.s("시크 블롭")
        case .blobSly: return L10n.s("음흉 블롭")
        case .blobPeace: return L10n.s("평온 블롭")
        case .blobSweat: return L10n.s("식은땀 블롭")
        case .blobGasp: return L10n.s("헉 블롭")
        case .blobShock: return L10n.s("깜짝 블롭")
        case .blobStarry: return L10n.s("별눈 블롭")
        case .blobAngry: return L10n.s("화남 블롭")
        case .blobCry: return L10n.s("엉엉 블롭")
        case .blobPout: return L10n.s("시무룩 블롭")
        case .blobSad: return L10n.s("울상 블롭")
        case .blobSob: return L10n.s("오열 블롭")
        case .blobMoney: return L10n.s("돈눈 블롭")
        case .blobAngel: return L10n.s("천사 블롭")
        case .blobDevil: return L10n.s("악마 블롭")
        case .blobShades: return L10n.s("선글라스 블롭")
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
