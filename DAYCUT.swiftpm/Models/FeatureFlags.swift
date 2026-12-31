import Foundation

/// 아직 만들지 않은 기능은 여기서 끄고, 화면에서는 비활성 + "준비 중" 배지로 보여 준다.
enum FeatureFlags {
    /// 화면 3. 스탬프 편집 · 9:16 인증 카드 저장/공유
    static let stampEditor = true
    /// 화면 4. 월간 결산 영상 (미리보기 · 사진첩 저장 · 공유)
    static let monthlyRecap = true
    /// 무료 버전 DAYCUT 워터마크: 9:16 카드 · 월간 영상에 찍히고, 편집 캔버스 · 컷 상세 미리보기에도 같은 자리에 고정 표시(끌기 · 삭제 불가).
    /// 원본 · 앱 안 보관 파일에는 없다. 추후 유료 결제 시 false 로 전환
    static let exportWatermark = true
    /// Pro(인앱 결제) 스탬프 잠금. 지금은 false — 프레임 스탬프를 누구나 미리보고 고를 수 있다 (PRO 표시도 하지 않는다).
    /// StoreKit 연결 단계에서 구매 여부와 함께 켠다 (`StampPreset.isPro`)
    static let proStampLock = false
    /// 자동 리캡의 2주 · 매월 주기 (1.3). 지금은 false — 무료는 매주만 열고, 2주 · 매월은 잠금 + 안내 문구로 보인다.
    /// 결제(Pro) 단계에서 구매 여부와 함께 켠다 (`RecapCadence.isUnlocked`)
    static let autoRecapExtendedCadence = false
}
