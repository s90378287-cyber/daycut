import Foundation

/// 아직 만들지 않은 기능은 여기서 끄고, 화면에서는 비활성 + "준비 중" 배지로 보여 준다.
enum FeatureFlags {
    /// 화면 3. 스탬프 편집 · 9:16 인증 카드 저장/공유
    static let stampEditor = true
    /// 화면 4. 월간 결산 영상 (미리보기 · 사진첩 저장 · 공유)
    static let monthlyRecap = true
    /// 무료 버전 내보내기 워터마크 (9:16 카드 · 월간 영상에만, 원본 · 편집 화면에는 없음). 추후 유료 결제 시 false 로 전환
    static let exportWatermark = true
}
