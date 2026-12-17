import AVFoundation
import SwiftUI
import UIKit

/// AVPlayer 를 꽉 채워(aspect fill) 보여 주는 뷰. 재생 컨트롤은 없다.
struct PlayerLayerView: UIViewRepresentable {
    let player: AVPlayer
    var gravity: AVLayerVideoGravity = .resizeAspectFill

    func makeUIView(context: Context) -> PlayerContainerView {
        let view = PlayerContainerView()
        view.playerLayer.player = player
        view.playerLayer.videoGravity = gravity
        view.backgroundColor = .black
        return view
    }

    func updateUIView(_ view: PlayerContainerView, context: Context) {
        if view.playerLayer.player !== player {
            view.playerLayer.player = player
        }
        view.playerLayer.videoGravity = gravity
    }

    final class PlayerContainerView: UIView {
        override class var layerClass: AnyClass { AVPlayerLayer.self }
        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
    }
}

/// 고른 구간 [start, start + length) 만 되풀이해 재생한다.
@MainActor
final class TrimLoopPlayer {
    let player: AVPlayer
    private var start: Double = 0
    private var length: Double = 2
    private var timeObserver: Any?
    private var endObserver: NSObjectProtocol?
    private var isSeeking = false
    private var seekToken = 0

    init(url: URL) {
        player = AVPlayer(url: url)
        player.actionAtItemEnd = .pause
        timeObserver = player.addPeriodicTimeObserver(
            forInterval: CMTime(seconds: 0.05, preferredTimescale: 600),
            queue: .main
        ) { [weak self] time in
            MainActor.assumeIsolated {
                self?.check(time.seconds)
            }
        }
        // 고른 구간이 영상 끝까지일 때: 끝에 닿으면 처음 위치로 돌아간다
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: player.currentItem,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.restart()
            }
        }
    }

    func update(start: Double, length: Double) {
        self.start = start
        self.length = length
        restart()
    }

    func restart() {
        seekToken += 1
        let token = seekToken
        isSeeking = true
        let target = CMTime(seconds: start, preferredTimescale: 600)
        Task { @MainActor [weak self] in
            guard let self else { return }
            _ = await self.player.seek(to: target, toleranceBefore: .zero, toleranceAfter: .zero)
            // 그 사이에 구간이 또 바뀌었으면 마지막 요청만 재생한다
            guard token == self.seekToken else { return }
            self.isSeeking = false
            self.player.play()
        }
    }

    func stop() {
        player.pause()
        if let timeObserver {
            player.removeTimeObserver(timeObserver)
            self.timeObserver = nil
        }
        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
            self.endObserver = nil
        }
    }

    private func check(_ seconds: Double) {
        guard seconds.isFinite, !isSeeking, player.rate != 0 else { return }
        if seconds >= start + length || seconds < start - 0.1 {
            restart()
        }
    }
}

/// 영상 전체를 소리와 함께 되풀이 재생한다 (상세 화면).
@MainActor
final class LoopingPlayer {
    let player: AVQueuePlayer
    private let looper: AVPlayerLooper

    init(url: URL) {
        let item = AVPlayerItem(url: url)
        player = AVQueuePlayer()
        looper = AVPlayerLooper(player: player, templateItem: item)
    }

    func play() { player.play() }
    func stop() { player.pause() }
}
