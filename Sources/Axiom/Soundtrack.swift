#if os(iOS)
import AVFoundation

@MainActor
final class Soundtrack {
    static let shared = Soundtrack()
    private var current:AVAudioPlayer?
    private var retiring:AVAudioPlayer?
    private var plant:AVAudioPlayer?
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
            plant?.setVolume(0,fadeDuration:0.23)
            current?.setVolume(0,fadeDuration:0.3)
            retiring?.setVolume(0,fadeDuration:0.3)
            return
        }
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient,mode:.default)
        try? session.setActive(true)
        if plant == nil, let file=Bundle.main.url(forResource:"Plant",withExtension:"m4a") {
            plant=try? AVAudioPlayer(contentsOf:file)
            plant?.numberOfLoops = -1
            plant?.volume=0
        }
        if plant?.isPlaying != true { plant?.play() }
        plant?.setVolume(0.82,fadeDuration:1.6)
        if selection == playing, let current {
            if !current.isPlaying { current.play() }
            current.setVolume(0.37,fadeDuration:0.55)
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
        track.setVolume(0.37,fadeDuration:1.35)
    }
}
#endif
