import Foundation

/// 아직 만들지 않은 기능은 여기서 끄고, 화면에서는 비활성 + "준비 중" 배지로 보여 준다.
enum FeatureFlags {
    /// 화면 3. 스탬프 편집 · 9:16 인증 카드 저장/공유
    static let stampEditor = false
    /// 화면 4. 월간 결산 영상 (미리보기 · 사진첩 저장 · 공유)
    static let monthlyRecap = false
}
