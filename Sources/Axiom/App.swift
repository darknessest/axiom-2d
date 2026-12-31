import SwiftUI
import Foundation

@main struct Game: App {
    var body: some Scene { WindowGroup { Console() } }
}

func digits(_ n:Int) -> String { n < 10 ? "0"+String(n):String(n) }
func mono(_ size:CGFloat) -> Font { .system(size:size,weight:.semibold,design:.monospaced) }

struct Console:View {
    #if os(iOS)
    let frameSpacing = 1.0/60.0
    #else
    let frameSpacing = 1.0/15.0
    #endif
    @AppStorage("axiomSolved") var solved = 0
    @AppStorage("axiomMute") var mute = false
    @State var index = 0
    @State var run = Run(rooms[0])
    @State var history:[Run] = []
    @State var panel = 0
    @State var reveal = false
    @State var message = ""
    @State var orbit = Orbit()
    @State var motion = Motion()
    @State var entry = now()
    @State var lastBlock = 0.0
    @AppStorage("expandedCampaign") var expanded = false
    var falling:Bool { motion.miss != nil && now() < motion.end }
    var room:Room { rooms[index] }
    var done:Bool { run.won(room) }
    var accent:Color { room.scope == "Player" ? ice : room.scope == "Object" ? warm : violet }

    func music(_ n:Int,_ silent:Bool) {
        #if os(iOS)
        Soundtrack.shared.play(room:n,muted:silent)
        #endif
    }
    func load(_ i:Int) {
        index = i
        run = Run(rooms[i])
        history = []
        message = ""
        panel = 0
        reveal = false
        motion = Motion()
        orbit = Orbit()
        entry = now()
        music(i,mute)
    }
    func perform(_ steps:[Cell]) {
        guard !done && !falling else { return }
        var state=run
        var route=[state]
        var prior=history
        for d in steps {
            if isCliff(index) && landing(index,state,d) == .miss {
                let timestamp=now()
                motion=Motion(states:[state,state],start:timestamp,duration:1.04,miss:d)
                history=[]
                run=Run(room)
                message="Missed the ledge. Chamber restarted."
                lastBlock=timestamp
                return
            }
            let next=advance(index,state,d)
            if next.bot==state.bot { break }
            prior.append(state)
            state=next
            route.append(next)
            if next.won(room) { break }
        }
        if route.count<2 {
            message="Blocked. Try a different angle or power."
            lastBlock=now()
            return
        }
        history=prior
        run=state
        motion=Motion(states:route,start:now(),duration:isCliff(index) && tier(index,route[0].bot) != tier(index,state.bot) ? 0.57 : (route.count>2 ? 0.16:0.26))
        message=""
        if state.won(room) { solved=max(solved,index+1) }
    }
    func move(_ d:Cell) { perform([d]) }
    func travel(_ p:Cell) {
        if done || p==run.bot { return }
        if isCliff(index) {
            for d in vectors where room.tile(run.bot+d) == " " {
                if p == run.bot+d || p == run.bot+d+d || p == run.bot+d+d+d {
                    perform([d])
                    return
                }
            }
        }
        perform(route(index,run,p))
    }
    func toggle() {
        guard !done && !falling else { return }
        var next=run
        next.active.toggle()
        history.append(run)
        motion=Motion(states:[run,next],start:now(),duration:0.38)
        run=next
        message=""
        if next.won(room) { solved=max(solved,index+1) }
    }
    func undo() {
        guard !done && !falling else { return }
        if let prior=history.popLast() {
            motion=Motion(states:[run,prior],start:now())
            run=prior
        }
        message=""
    }
    func turn(_ n:Int,_ offset:Double) { orbit.go(n,offset); message="" }
    var effect:String {
        if isCliff(index) { return run.active ? "Glide three tiles. Miss and restart." : "Drop two tiles. Air stride adds one." }
        switch index<4 ? index:index-4 {
        case 0...3: return "Move with the cube instead of recoiling."
        case 4...7: return "Push one cube to move them all."
        case 8...11: return "Pull every cube one tile per step."
        case 12...15: return "Leap over the next tile."
        case 16...17: return "Cross to the opposite edge."
        case 18...19: return "Mirror your position across the seam."
        case 20...21: return "Flip rows on sideways steps."
        case 22...23: return "Reflect across the room with every step."
        case 24...27: return "Power diagonal pads too."
        default: return "Swap which pads must stay empty."
        }
    }
    var objective:String {
        if done { return String(history.count)+" actions" }
        if isCliff(index) { return run.chips.isEmpty ? "Descend to the exit." : "Collect the crystals before dropping down." }
        if run.powered(room) { return "Enter the glowing exit." }
        if index >= 32 { return run.active ? "Fill red pads. Leave gold empty." : "Fill gold pads. Leave red empty." }
        if index >= 28 { return "Light all gold pads. Avoid red pads." }
        if !run.chips.isEmpty && !run.cubes.isEmpty { return "Dock the cubes and collect the crystals." }
        if !run.chips.isEmpty { return "Collect the crystals, then reach the exit." }
        return run.cubes.count == 1 ? "Push the cube onto the pad, then exit." : "Fill every pad, then reach the exit."
    }
    func primary(_ title:String,_ action:@escaping ()->Void) -> some View {
        Button(action:action) {
            Text(title).font(.headline).foregroundColor(night)
                .frame(maxWidth:.infinity).frame(height:52)
                .background(RoundedRectangle(cornerRadius:16).fill(ice))
        }
    }
    var back:some View {
        HStack {
            Button("‹  Back") { panel = 0 }.foregroundColor(ice).frame(height:44)
            Spacer()
            Text(digits(index+1)+" / 36").font(mono(14)).foregroundColor(muted)
        }
    }
    var library:some View {
        VStack(alignment:.leading,spacing:10) {
            back
            HStack(spacing:10) {
                Button(action:{undo();panel=0}) {
                    Text("Undo move").frame(maxWidth:.infinity).frame(height:46)
                        .background(RoundedRectangle(cornerRadius:8).fill(ink(0x302d30)))
                }.disabled(history.isEmpty || done || falling)
                Button(action:{load(index)}) {
                    Text("Restart room").frame(maxWidth:.infinity).frame(height:46)
                        .background(RoundedRectangle(cornerRadius:8).fill(ink(0x542523)))
                }
                #if os(iOS)
                roundKey(mute ? "Muted":"Sound",{mute.toggle();music(index,mute)})
                #endif
            }
            Text("Chambers").font(.largeTitle).bold()
            Text(String(solved)+" of 36 complete").font(.subheadline).foregroundColor(muted)
            ScrollView {
                VStack(alignment:.leading,spacing:22) {
                    ForEach(0..<chapters.count,id:\.self) { ch in
                        VStack(alignment:.leading,spacing:10) {
                            Text(digits(ch+1)+"   "+chapters[ch]).font(.headline)
                            HStack(spacing:8) {
                                ForEach(0..<4,id:\.self) { column in
                                    roomKey(ch*4+column)
                                }
                            }
                        }
                    }
                }.padding(.vertical,12)
            }
        }.padding(.horizontal,22)
    }
    func roomKey(_ n:Int) -> some View {
        Button(action:{ if n<=solved { load(n) } }) {
            Text(digits(n+1)+(n<solved ? " ✓":"")).font(mono(16))
                .foregroundColor(n <= solved ? ice : ink(0x647691))
                .frame(maxWidth:.infinity).frame(height:54)
                .background(RoundedRectangle(cornerRadius:14).fill(n == index ? ink(0x5d1b1b):ink(0x262528)))
        }.disabled(n>solved)
    }
    var guide:some View {
        VStack(alignment:.leading,spacing:18) {
            back
            ScrollView {
                VStack(alignment:.leading,spacing:20) {
                    Text(room.title).font(.largeTitle).bold()
                    Text(objective).font(.headline)
                    Text("MOVEMENT").font(mono(13)).foregroundColor(ice)
                    Text("Swipe diagonally to step. Drag horizontally to turn the room. Tap a floor tile to walk or an adjacent cube to push. Undo and restart are in the menu. Hints use the starting angle.")
                    Text("POWER").font(mono(13)).foregroundColor(accent)
                    Text(room.law).font(.title2).bold()
                    Text(room.tip)
                    if isCliff(index) { Text("Swipe toward an edge to drop. Mint rings show safe landings. Red edges lead to a fall. Turn the room if a platform is hidden.").foregroundColor(warm) }
                    else { Text(index < 28 ? "Docked cubes turn mint. The purple exit turns mint when it’s ready." : "Mint outlines mark satisfied pads. The exit turns mint when all pads agree.") }
                    if reveal { Text(room.hint).foregroundColor(warm) }
                    else { primary("Reveal hint") { reveal = true } }
                }.frame(maxWidth:.infinity,alignment:.leading).padding(.bottom,18)
            }
        }.padding(.horizontal,22)
    }
    func heading(_ time:Double) -> some View {
        VStack(spacing:6) {
            HStack(spacing:8) {
                roundKey("Chambers",{panel=1})
                Spacer(minLength:0)
                Text(digits(index+1)+"   /   "+chapters[index/4].uppercased()).font(mono(12))
                    .foregroundColor(ink(0xff8879)).lineLimit(1).minimumScaleFactor(0.65)
                Spacer(minLength:0)
                roundKey("Help",{panel=2;reveal=false})
            }
            Text(room.title.uppercased()).font(.system(size:29,weight:.heavy)).lineLimit(1).minimumScaleFactor(0.7)
            Text(message.isEmpty || time-lastBlock>2.5 ? objective:message)
                .font(.system(size:14,weight:.medium)).foregroundColor(ink(0xe5dede))
                .multilineTextAlignment(.center).lineLimit(2).frame(height:34)
        }
    }

    func power(_ time:Double) -> some View {
        let pulse = motion.states.first?.active != run.active && !motion.states.isEmpty ? sin(clamp01((time-motion.start)/0.38)*Double.pi):0
        return VStack(spacing:8) {
            HStack(spacing:12) {

                Button(action:toggle) {
                    HStack(spacing:6) {
                        Glyph(shape:"Power")
                        Text(run.active ? "End "+room.law : room.law)
                            .font(.system(size:16,weight:.semibold)).lineLimit(1).minimumScaleFactor(0.68)
                    }.padding(.horizontal,12).frame(maxWidth:246).frame(height:54)
                        .background(RoundedRectangle(cornerRadius:9).fill(run.active ? ink(0x195954):ink(0x232226)))
                        .overlay(RoundedRectangle(cornerRadius:9).stroke(run.active ? accent:paper.opacity(0.6),lineWidth:run.active ? 2:1.2))
                        .shadow(color:accent.opacity(run.active ? 0.45:0.0),radius:12)
                        .scaleEffect(CGFloat(1-0.045*pulse))
                }

            }
            Text(effect).font(.system(size:13,weight:.medium)).foregroundColor(ink(0xe5dede))
                .multilineTextAlignment(.center).lineLimit(2).frame(height:32)
        }
    }

    var finished:some View {
        VStack(spacing:10) {
            Text(index == rooms.count-1 ? "All chambers complete" : "Chamber complete").font(.title2).bold().foregroundColor(ice)
            primary(index == rooms.count-1 ? "View chambers":"Next chamber  →") {
                if index == rooms.count-1 { panel = 1 }
                else { load(index+1) }
            }
        }
    }
    func console(_ time:Double,_ victory:Double,_ wide:Bool) -> some View {
        let amount = eased((victory-0.32)/0.68)
        return VStack(spacing:6) {
            Text("SWIPE DIAGONALLY   /   DRAG TO TURN")
                .font(mono(11)).foregroundColor(muted).lineLimit(1).minimumScaleFactor(0.7)
                .frame(height:24).opacity(1-amount)
            ZStack {
                power(time).opacity(1-amount).allowsHitTesting(!done)
                if victory>0.32 {
                    finished.opacity(amount).offset(y:CGFloat(14*(1-amount))).allowsHitTesting(amount>0.7)
                }
            }.frame(height:96)
        }
    }
    func scene(_ time:Double,_ victory:Double) -> some View {
        Chamber(index:index,run:run,motion:motion,angle:orbit.angle(time),time:time,entry:entry,
                victory:victory,shake:clamp01((time-lastBlock)/0.34),action:travel,turn:turn,step:{ move(orbit.direction($0)) })
    }
    func layout(_ time:Double,_ size:CGSize) -> some View {
        let wide=size.width>590 && size.width>size.height*1.14
        let victory = done ? max(0,time-motion.end):0
        return ZStack {
            Observatory(time:time,index:index,angle:orbit.angle(time),surge:sin(clamp01(victory/1.35)*Double.pi))
            if wide {
                HStack(spacing:0) {
                    scene(time,victory)
                    VStack(spacing:6) {
                        heading(time)
                        Spacer(minLength:0)
                        console(time,victory,true)
                    }.padding(.vertical,8).frame(width:290).padding(.horizontal,14)
                }
            } else {
                VStack(spacing:0) {
                    heading(time).padding(.horizontal,18).padding(.top,6)
                    scene(time,victory)
                    console(time,victory,false).frame(maxWidth:430).padding(.horizontal,18).padding(.bottom,10)
                }
            }
        }
    }
    var body:some View {
        ZStack {
            night.ignoresSafeArea()
            GeometryReader { geo in
                if panel == 0 {
                    TimelineView(.animation(minimumInterval:frameSpacing)) { clock in
                        layout(clock.date.timeIntervalSince1970,geo.size)
                    }
                } else {
                    Group {
                        if panel == 1 { library }
                        else { guide }
                    }.frame(maxWidth:660,maxHeight:.infinity)
                        .frame(width:geo.size.width,height:geo.size.height)
                }
            }
        }.foregroundColor(paper).buttonStyle(.plain)
        .onAppear {
            if !expanded {
                if solved>4 { solved=min(36,solved+4) }
                expanded=true
            }
            music(index,mute)
        }
    }
}
