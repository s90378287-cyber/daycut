// swift-tools-version: 5.9

// DAYCUT (데이컷) — Swift Playgrounds 앱 패키지
//
// - iPad: 파일 앱에서 DAYCUT.swiftpm 을 Swift Playgrounds 로 연다.
// - Mac: 같은 폴더를 Xcode 로 연다.
// - 앱 아이콘: Resources/Assets.xcassets 의 AppIcon (asset catalog 는 SwiftPM 이 자동으로 리소스로 처리한다).
// - 언어: 한국어(기본, defaultLocalization) + 영어. 화면 문자열은 Resources/Localizable.xcstrings,
//   권한 안내 문구 번역은 Resources/InfoPlist.xcstrings (App Store 빌드 = ci/project.yml 이 앱 번들에 넣는다).
//   Playgrounds 가 이 파일을 다시 쓰면 defaultLocalization · resources 줄이 남아 있는지 확인한다.
// - Swift Playgrounds 의 "앱 설정"에서 이름·아이콘·권한을 바꾸면 이 파일이 자동으로 다시 쓰인다.
//   그 경우 바뀐 Package.swift 를 그대로 GitHub 에 올리면 된다.
//
// TODO(배포 전): App Store Connect 에 맞춰 bundleIdentifier 를 확인하고 teamIdentifier 를 추가한다.

import PackageDescription
import AppleProductTypes

let package = Package(
    name: "DAYCUT",
    defaultLocalization: "ko",
    platforms: [
        .iOS("17.0")
    ],
    products: [
        .iOSApplication(
            name: "DAYCUT",
            targets: ["AppModule"],
            bundleIdentifier: "com.hanwool.daycut",
            displayVersion: "0.1.0",
            bundleVersion: "1",
            appIcon: .asset("AppIcon"),
            accentColor: .presetColor(.yellow),
            supportedDeviceFamilies: [
                .pad,
                .phone
            ],
            supportedInterfaceOrientations: [
                .portrait
            ],
            capabilities: [
                // 기록 추가: 카메라로 바로 찍기 (사진 · 짧은 영상)
                .camera(purposeString: "운동한 순간을 바로 찍어 남기려면 카메라 권한이 필요해요."),
                // 영상을 찍을 때 현장 소리를 함께 담는다
                .microphone(purposeString: "영상을 찍을 때 현장 소리를 함께 남기려면 마이크 권한이 필요해요."),
                // 9:16 인증 카드 · 월간 결산 영상을 사진 앱에 저장
                .photoLibraryAdd(purposeString: "DAYCUT 카드와 월간 영상을 사진 앱에 저장하려면 사진 추가 권한이 필요해요.")
            ]
        )
    ],
    targets: [
        .executableTarget(
            name: "AppModule",
            path: ".",
            resources: [
                .process("Resources/Localizable.xcstrings"),
                .process("Resources/InfoPlist.xcstrings")
            ]
        )
    ]
)
