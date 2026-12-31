#if os(iOS)
import AVFoundation

@MainActor
final class Soundtrack {
    static let shared = Soundtrack()
    private var current:AVAudioPlayer?
    private var retiring:AVAudioPlayer?
    private var bell:AVAudioPlayer?
    func arrive() {
        guard let file=Bundle.main.url(forResource:"Arrival",withExtension:"m4a") else { return }
        bell=try? AVAudioPlayer(contentsOf:file)
        bell?.volume=0.36
        bell?.play()
    }

    private var playing = -1
    func play(room:Int, muted:Bool) {
        let selection = (room + (room/4)*2) % 4
        if muted {
            bell?.stop()
            current?.setVolume(0,fadeDuration:0.3)
            retiring?.setVolume(0,fadeDuration:0.3)
            return
        }
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient,mode:.default)
        try? session.setActive(true)
        if selection == playing, let current {
            if !current.isPlaying { current.play() }
            current.setVolume(0.52,fadeDuration:0.55)
            return
        }
        guard let url = Bundle.main.url(forResource:"Tide\(selection)",withExtension:"m4a"),
              let track = try? AVAudioPlayer(contentsOf:url) else { return }
        retiring?.stop()
        retiring = current
        retiring?.numberOfLoops = 0
        retiring?.setVolume(0,fadeDuration:1.2)
        current = track
        playing = selection
        track.volume = 0
        track.numberOfLoops = -1
        track.prepareToPlay()
        track.play()
        track.setVolume(0.52,fadeDuration:1.35)
    }
}
#endif
