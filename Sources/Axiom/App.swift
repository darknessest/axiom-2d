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
    // Give the browser headroom behind the menu.
    var frameSpacing:Double {
        return panel==0 ? 1.0/24.0 : 1.0/12.0
    }
    #endif
    @AppStorage("axiomSolved") var solved = 0
    @AppStorage("axiomLastRoom") var lastRoom = -1
    @State private var restored = false
    @AppStorage("axiomMute") var mute = false
    @AppStorage("axiomHaptics") var haptics = true
    @AppStorage("powerOnLeft") var leftDock = false
    @GestureState private var powerDrag:CGFloat = 0
    @State var index = 0
    @State var run = Run(rooms[0])
    @State var history:[Run] = []
    @State var panel = 0
    @State var previousPanel = 0
    @State var panelChange = 0.0
    @State var reveal = false
    @State var message = ""
    @State var orbit = Orbit()
    @State var motion = Motion()
    @State var queue:[Motion] = []
    @State var signals:[CrystalTransfer] = []
    @State var entry = now()
    @State var blocked:Cell?
    @State var lastBlock = 0.0
    @AppStorage("expandedCampaign") var expanded = false
    var committed:Bool {
        return (motion.miss != nil || motion.flight != nil || isCliff(index)) && now()<motion.end
    }
    var room:Room { rooms[index] }
    var done:Bool { run.won(room) }
    var accent:Color { room.scope == "Player" ? ice : room.scope == "Object" ? warm : violet }

    func music(_ n:Int,_ silent:Bool) {
        #if os(iOS)
        Soundtrack.shared.play(room:n,muted:silent)
        #endif
    }
    func arrive() {
        music(index,mute)
        #if os(iOS)
        Feedback.shared.prepare()
        if !mute { Soundtrack.shared.arrive() }
        #endif
        entry=now()
    }
    func show(_ destination:Int) {
        previousPanel=panel
        panel=destination
        panelChange=now()
        reveal=false
    }
    func load(_ i:Int) {
        index = i
        lastRoom = i
        run = Run(rooms[i])
        history = []
        message = ""
        show(0)
        silenceImpacts()
        queue=[]
        signals=[]
        motion = Motion()
        orbit = Orbit()
        arrive()
    }
    func perform(_ steps:[Cell],target:Cell?=nil) {
        guard !done && !committed && motion.end-now()<0.66 else { return }
        blocked=nil
        var state=run
        var route=[state]
        var prior=history
        for d in steps {
            let result=stepResult(index,state,d)
            if case let .fell(scene,direction) = result {
                let timestamp=now()
                enqueue(Motion(states:[state,scene],start:timestamp,duration:1.04,miss:direction))
                history=[]
                run=Run(room)
                message=scene.cubes != state.cubes ? "Recoil sent you over the edge. Restarting." : "Missed the ledge. Restarting."
                lastBlock=timestamp
                return
            }
            if case let .lost(scene) = result {
                let timestamp=now()
                let flight=Shot(state,scene,d,lost:true)
                enqueue(Motion(states:[state,scene],start:timestamp,duration:flight.duration,flight:flight))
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
            let field = direction.flatMap { d -> Cell? in
                if room.field(run.bot,d) { return run.bot+d }
                let cube=run.bot+d
                return run.cubes.contains(cube) && room.field(cube,d) ? cube+d:nil
            }
            playCue(field == nil ? .clamp:.shield,0,field == nil ? 0.38:0.95)
            blocked=field ?? problem.point
            message=problem.reason
            lastBlock=now()
            return
        }
        history=prior
        run=state
        let launched=index<4 && route[0].bot==state.bot && route[0].cubes != state.cubes && room.tile(route[0].bot-steps[0])=="#"
        let drop=isCliff(index) && tier(index,route[0].bot) != tier(index,state.bot)
        let heavy=route[0].cubes != state.cubes
        let flight=launched ? Shot(route[0],state,steps[0]):nil
        let duration=flight?.duration ?? (drop ? 0.63 : heavy ? 0.48 : (route.count>2 ? 0.265:0.34))
        enqueue(Motion(states:route,start:now(),duration:duration,flight:flight))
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
        guard !done && !committed && motion.end-now()<0.66 else { return }
        var next=run
        next.active.toggle()
        next.drifting=[]
        history.append(run)
        enqueue(Motion(states:[run,next],start:now(),duration:0.38))
        run=next
        message=""
        if next.won(room) { solved=max(solved,index+1) }
    }
    func undo() {
        guard !done && !committed else { return }
        if let prior=history.popLast() {
            silenceImpacts()
            queue=[]
            signals=[]
            motion=Motion(states:[run,prior],start:now())
            run=prior
        }
        message=""
    }
    func turn(_ n:Int,_ offset:Double) { orbit.go(n,offset); message="" }
    func power(_ time:Double,_ width:CGFloat,_ center:CGFloat,_ bottom:CGFloat,_ amount:Double) -> some View {
        let pulse = motion.states.first?.active != run.active && !motion.states.isEmpty ? sin(clamp01((time-motion.start)/0.38)*Double.pi):0
        let switchReach=isCliff(index) && !deckLocked(index,run) && vectors.contains { d in
            dropTarget(index,run.bot,d,run.active)==nil && dropTarget(index,run.bot,d,!run.active) != nil
        }
        let travel = max(0,width-60)
        let x = min(travel,max(0,(leftDock ? 0:travel)+powerDrag))
        return ZStack {
                Circle().fill(run.active ? ink(0x135654):ink(0x252327))
                Circle().stroke(switchReach ? warm:(run.active ? accent:paper.opacity(0.65)),lineWidth:switchReach ? 2.6:1.6)
                Circle().stroke(switchReach ? warm.opacity(0.6+0.35*sin(time*5)):accent.opacity(0.28+pulse*0.4),lineWidth:1)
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

    func arrival(_ time:Double,_ size:CGSize) -> some View {
        let age=time-entry
        let lift=eased(age/0.46)
        let fade=eased((age-1.6)/0.82)
        let width=min(460,size.width-122)
        let compact=size.height<510
        return VStack(spacing:6) {
            Text("—  "+digits(index+1)+"  —").font(mono(12)).foregroundColor(ink(0xff8676))
            Text(room.title.uppercased()).font(.system(size:compact ? 20:28,weight:.heavy))
                .lineLimit(1).minimumScaleFactor(0.55)
        }.frame(width:width)
            .offset(y:CGFloat(14*(1-lift)-9*fade)-size.height/2+(compact || isCliff(index) ? 35:65))
            .opacity(lift*(1-fade))
            .allowsHitTesting(false)
    }

    func layout(_ time:Double,_ size:CGSize) -> some View {
        let current=queue.first(where:{ $0.end>time }) ?? motion
        let victory=done ? max(0,time-motion.end):0
        let extraction=Extraction(age:victory)
        let amount=extraction.next
        let bottom=size.height/2-56
        let width=size.width-40
        let opening=panel>0
        let phase=eased((time-panelChange)/(opening ? 0.34:0.23))
        let cover=opening ? phase : (previousPanel>0 ? 1-phase:0)
        return ZStack {
            Observatory(time:time,index:index,angle:orbit.angle(time),surge:sin(extraction.discharge*Double.pi))
            Chamber(index:index,run:run,motion:current,signals:signals,angle:orbit.angle(time),time:time,entry:entry,
                    victory:victory,flash:message.isEmpty || blocked == nil ? 0:1-clamp01((time-lastBlock)/0.78),
                    blocked:blocked,action:travel,changeReach:toggle,turn:turn,step:{ move(isCliff(index) ? $0:orbit.direction($0)) }) {
                ifTitle(time,size)
            }.allowsHitTesting(!opening && !done)
            roundKey("Chambers",{show(1)}).opacity(1-cover)
                .offset(x:42-size.width/2,y:36-size.height/2)
            power(time,width,0,bottom,max(cover,eased(victory/0.23)))
            if amount>0 {
                Button(action:{ if index+1==rooms.count { show(2) } else { load(index+1) } }) {
                    ZStack {
                        Circle().fill(ink(0x113b39,0.93))
                        Circle().stroke(ice,lineWidth:1.6)
                        Glyph(shape:"Next")
                    }.frame(width:60,height:60)
                }.accessibilityLabel(index+1==rooms.count ? "Chambers":"Next chamber")
                    .opacity(amount*(1-cover)).offset(y:bottom+CGFloat(14*(1-amount)))
                    .allowsHitTesting(amount>0.7)
            }
            if opening || cover>0 {
                menu(opening ? panel:previousPanel,size,cover,phase)
            }
        }
    }

    @ViewBuilder func ifTitle(_ time:Double,_ size:CGSize) -> some View {
        if time-entry<2.45 && motion.states.isEmpty && panel==0 {
            arrival(time,size)
        }
    }

    var body:some View {
        ZStack {
            night.ignoresSafeArea()
            GeometryReader { geo in
                TimelineView(.animation(minimumInterval:frameSpacing)) { clock in
                    layout(clock.date.timeIntervalSince1970,geo.size)
                }
            }
        }.foregroundColor(paper).buttonStyle(.plain)
        .onDisappear { silenceImpacts() }
        .onAppear {
            guard !restored else { return }
            restored=true
            var progress=solved
            if !expanded {
                if progress>4 {
                    progress=min(rooms.count,progress+4)
                    solved=progress
                }
                expanded=true
            }
            load(resumeRoom(lastRoom,progress))
        }
    }
}
