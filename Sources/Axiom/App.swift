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
    @AppStorage("powerOnLeft") var leftDock = false
    @GestureState private var powerDrag:CGFloat = 0
    @State var index = 0
    @State var run = Run(rooms[0])
    @State var history:[Run] = []
    @State var panel = 0
    @State var reveal = false
    @State var message = ""
    @State var orbit = Orbit()
    @State var motion = Motion()
    @State var entry = now()
    @State var blocked:Cell?
    @State var lastBlock = 0.0
    @AppStorage("expandedCampaign") var expanded = false
    var committed:Bool { (motion.miss != nil || motion.ejected || motion.shot) && now() < motion.end }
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
    func perform(_ steps:[Cell],target:Cell?=nil) {
        guard !done && !committed else { return }
        blocked=nil
        var state=run
        var route=[state]
        var prior=history
        for d in steps {
            let result=stepResult(index,state,d)
            if case let .fell(scene,direction) = result {
                let timestamp=now()
                motion=Motion(states:[state,scene],start:timestamp,duration:1.04,miss:direction)
                history=[]
                run=Run(room)
                message=scene.cubes != state.cubes ? "Recoil sent you over the edge. Restarting." : "Missed the ledge. Restarting."
                lastBlock=timestamp
                return
            }
            if case let .lost(scene) = result {
                let timestamp=now()
                motion=Motion(states:[state,scene],start:timestamp,duration:1.28,ejected:true)
                history=[]
                run=Run(room)
                message="No magnet caught the cube. Restarting."
                lastBlock=timestamp
                return
            }
            guard let next=result.destination else { break }
            prior.append(state)
            state=next
            route.append(next)
            if next.won(room) { break }
        }
        if route.count<2 {
            let adjacent = target.map { $0-run.bot }
            let direction = steps.first ?? adjacent.flatMap { vectors.contains($0) ? $0:nil }
            let problem = obstruction(index,run,direction,target)
            blocked=problem.point
            message=problem.reason
            lastBlock=now()
            return
        }
        history=prior
        run=state
        let launched=index<4 && route[0].bot==state.bot && route[0].cubes != state.cubes
        let drop=isCliff(index) && tier(index,route[0].bot) != tier(index,state.bot)
        let duration=launched ? 0.88 : drop ? 0.57 : (route.count>2 ? 0.265:0.36)
        motion=Motion(states:route,start:now(),duration:duration,shot:launched)
        message=""
        if state.won(room) { solved=max(solved,index+1) }
    }
    func move(_ d:Cell) { perform([d]) }
    func travel(_ p:Cell) {
        if done || p==run.bot { return }
        // A tap must hit a tile. Only a deliberate swipe can miss an open cliff.
        guard room.tile(p) != " " else { return }
        perform(route(index,run,p),target:p)
    }
    func toggle() {
        guard !done && !committed else { return }
        var next=run
        next.active.toggle()
        history.append(run)
        motion=Motion(states:[run,next],start:now(),duration:0.38)
        run=next
        message=""
        if next.won(room) { solved=max(solved,index+1) }
    }
    func undo() {
        guard !done && !committed else { return }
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
        case 0...3: return run.active ? "Move with the cube. No recoil or launch." : "Follow a push to avoid recoil or a launch."
        case 4...7: return "Push one cube to move them all."
        case 8...11: return "Pull every cube one tile per step."
        case 12...15: return "Skip the next tile."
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
        if index<4 && !run.active {
            for d in vectors where run.cubes.contains(run.bot+d) {
                switch stepResult(index,run,d) {
                case .moved(let result) where result.bot==run.bot:
                    return "Push to fire through walls to the gold magnet."
                case .lost: return "No magnet in line. Use Follow Through."
                case .fell: return "Recoil would throw you off. Use Follow Through."
                default: break
                }
            }
        }
        if index==0 && !run.rubble.isEmpty { return "Cross the broken wall and dock the second cube." }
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
                }.disabled(history.isEmpty || done || committed)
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
                    Text("Red edges mean a fall and a room restart. Mint dots show safe landings. Tap empty space safely. Swipe to commit to a step.")
                    Text("POWER").font(mono(13)).foregroundColor(accent)
                    Text(room.law).font(.title2).bold()
                    Text(room.tip)
                    Text("Tap the lightning button to change the power. Drag it left or right to swap sides.")
                    if index<4 {
                        Text("Brace with your back to a striped wall and push. A shot smashes walls into walkable rubble and crosses gaps. A second cube takes the impact and keeps flying. Missing every magnet restarts the room. Ordinary recoil can clear one gap if there is floor beyond it.").foregroundColor(warm)
                    }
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
            Text(digits(index+1)+"   /   "+chapters[index/4].uppercased()).font(mono(12))
                .foregroundColor(ink(0xff8879)).lineLimit(1).minimumScaleFactor(0.65)
                .padding(.horizontal,48).frame(height:44)
            Text(room.title.uppercased()).font(.system(size:29,weight:.heavy)).allowsHitTesting(false).lineLimit(1).minimumScaleFactor(0.7)
            Text(message.isEmpty || time-lastBlock>2.5 ? objective:message)
                .font(.system(size:14,weight:.medium)).foregroundColor(ink(0xe5dede))
                .multilineTextAlignment(.center).lineLimit(2).frame(height:34).allowsHitTesting(false)
        }
    }

    func caption(_ width:CGFloat) -> some View {
        VStack(alignment:.leading,spacing:4) {
            Text(run.active ? "End "+room.law : room.law)
                .font(.system(size:17,weight:.semibold)).foregroundColor(run.active ? accent:paper)
                .lineLimit(1).minimumScaleFactor(0.7)
            Text(effect).font(.system(size:13,weight:.medium)).foregroundColor(ink(0xe5dede))
                .fixedSize(horizontal:false,vertical:true)
        }.frame(width:max(1,width-76),alignment:.leading)
            .offset(x:leftDock ? 38:-38)
            .opacity(abs(powerDrag)>12 ? 0.25:1)
            .allowsHitTesting(false)
    }

    func power(_ time:Double,_ width:CGFloat,_ center:CGFloat,_ bottom:CGFloat,_ amount:Double) -> some View {
        let pulse = motion.states.first?.active != run.active && !motion.states.isEmpty ? sin(clamp01((time-motion.start)/0.38)*Double.pi):0
        let travel = max(0,width-60)
        let x = min(travel,max(0,(leftDock ? 0:travel)+powerDrag))
        return ZStack {
                Circle().fill(run.active ? ink(0x135654):ink(0x252327))
                Circle().stroke(run.active ? accent:paper.opacity(0.65),lineWidth:1.6)
                Circle().stroke(accent.opacity(0.28+pulse*0.4),lineWidth:1)
                    .frame(width:48,height:48)
                Glyph(shape:"Power")
            }
            .frame(width:60,height:60)
            .contentShape(Circle())
            .shadow(color:accent.opacity(run.active ? 0.42:0.06),radius:12)
            .scaleEffect(CGFloat(1-0.06*pulse))
            .gesture(DragGesture(minimumDistance:0,coordinateSpace:.global)
                .updating($powerDrag) { value,state,_ in state=value.translation.width }
                .onEnded { v in
                    let delta=v.translation
                    if abs(delta.width)<9 && abs(delta.height)<9 { toggle() }
                    else if abs(delta.width)>28 {
                        withAnimation(.easeOut(duration:0.18)) { leftDock=delta.width<0 }
                    }
                })
            .accessibilityLabel(run.active ? "End "+room.law : room.law)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { toggle() }
            .opacity(1-amount).allowsHitTesting(!done)
            .offset(x:center+x-travel/2,y:bottom)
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
    func layout(_ time:Double,_ size:CGSize) -> some View {
        let wide=wideRoom(size)
        let width=wide ? 258:min(size.width-40,460)
        let victory = done ? max(0,time-motion.end):0
        let amount = eased((victory-0.32)/0.68)
        let center:CGFloat=wide ? (size.width-width)/2-16:0
        let top=30-size.height/2
        let bottom=size.height/2-50
        // Text sits behind the full-screen gesture surface. Only the three
        // small controls above it need to receive their own touches.
        return ZStack {
            Observatory(time:time,index:index,angle:orbit.angle(time),surge:sin(clamp01(victory/1.35)*Double.pi))
            Chamber(index:index,run:run,motion:motion,angle:orbit.angle(time),time:time,entry:entry,
                    victory:victory,flash:message.isEmpty || blocked == nil ? 0:1-clamp01((time-lastBlock)/0.78),
                    blocked:blocked,action:travel,turn:turn,step:{ move(orbit.direction($0)) }) {
                ZStack {
                    heading(time).frame(width:width,height:128,alignment:.top)
                        .offset(x:center,y:top+42)
                    caption(width).opacity(1-amount).offset(x:center,y:bottom)
                }
            }
            roundKey("Chambers",{panel=1}).offset(x:center-width/2+22,y:top)
            roundKey("Help",{panel=2;reveal=false}).offset(x:center+width/2-22,y:top)
            power(time,width,center,bottom,amount)
            if victory>0.32 {
                finished.frame(width:width).opacity(amount)
                    .offset(x:center,y:bottom+CGFloat(14*(1-amount))).allowsHitTesting(amount>0.7)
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
