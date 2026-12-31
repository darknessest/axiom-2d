import Foundation
import SwiftUI

extension Console {
    func silenceImpacts() {
        #if os(iOS)
        Feedback.shared.cancel()
        #endif
    }
    func playCue(_ cue:Cue,_ delay:Double,_ weight:Double) {
        #if os(iOS)
        Feedback.shared.play(cue,after:max(0,delay),strength:weight,sound:!mute,touch:haptics)
        #endif
    }

    // Preserve the tail of a previous step on rapid swipes. The model
    // accepts the next input immediately but its visual start is continuous.
    func enqueue(_ next:Motion) {
        let time=now()
        var clip=next
        var waiting=queue.filter { $0.end>time }
        if motion.end>time { waiting.append(motion) }
        clip.start=max(time,motion.end)
        queue=waiting
        motion=clip
        if decks[index].crystals>0 {
            signals=signals.filter { $0.end>time } + clip.transfers(index,decks[index].crystals)
        }
        for impact in clip.contacts(index) {
            playCue(impact.cue,clip.start-time+impact.delay,impact.weight)
        }
    }
}
