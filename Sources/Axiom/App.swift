import SwiftUI

@main struct Game: App {
    var body: some Scene { WindowGroup { Console() } }
}

func digits(_ n:Int) -> String { n < 10 ? "0"+String(n):String(n) }
func mono(_ size:CGFloat) -> Font { .system(size:size,weight:.semibold,design:.monospaced) }

struct Console:View {
    @AppStorage("axiomSolved") var solved = 0
    @State var index = 0
    @State var run = Run(rooms[0])
    @State var history:[Run] = []
    @State var panel = 0
    @State var reveal = false
    @State var message = ""
    var room:Room { rooms[index] }
    var done:Bool { run.won(room) }
    var accent:Color { room.scope == "Player" ? ice : room.scope == "Object" ? warm : violet }

    func load(_ i:Int) {
        index = i
        run = Run(rooms[i])
        history = []
        message = ""
        panel = 0
        reveal = false
    }
    func update(_ next:Run) {
        history.append(run)
        run = next
        message = ""
        if next.won(room) { solved = max(solved,index+1) }
    }
    func move(_ d:Cell) {
        if done { return }
        let next = advance(index,run,d)
        if next.bot != run.bot { update(next) }
        else { message = "Blocked. Try another direction or switch the law." }
    }
    func travel(_ p:Cell) {
        if done || p == run.bot { return }
        let steps = route(index,run,p)
        if steps.isEmpty { message = "No clear path. Move closer or change the law." }
        for d in steps { move(d) }
    }
    func toggle() {
        var next = run
        next.active.toggle()
        update(next)
    }
    func undo() {
        if let prior = history.popLast() { run = prior }
        message = ""
    }
    var objective:String {
        if run.powered(room) { return "Enter the glowing exit." }
        if index >= 28 { return run.active ? "Fill red pads. Leave gold empty." : "Fill gold pads. Leave red empty." }
        if index >= 24 { return "Light all gold pads. Avoid red pads." }
        if !run.chips.isEmpty && !run.cubes.isEmpty { return "Dock the cubes and collect the crystals." }
        if !run.chips.isEmpty { return "Collect the crystals, then reach the exit." }
        return run.cubes.count == 1 ? "Push the cube onto the pad, then exit." : "Fill every pad, then reach the exit."
    }
    func heading(_ small:Bool) -> some View {
        VStack(alignment:.leading,spacing:0) {
            HStack(spacing:4) {
                Text("CH. "+digits(index/4+1)+"  /  "+chapters[index/4].uppercased())
                    .font(mono(12)).foregroundColor(ice).lineLimit(1).minimumScaleFactor(0.75)
                Spacer(minLength:0)
                Button(action:{ panel = 1 }) {
                    HStack(spacing:6) {
                        Text("Chambers").font(.system(size:13,weight:.medium))
                        VStack(spacing:3) {
                            ForEach(0..<3,id:\.self) { _ in
                                Capsule().fill(muted).frame(width:15,height:1.6)
                            }
                        }
                    }.frame(height:38)
                }
            }
            HStack(spacing:8) {
                Text(room.title).font(.system(size:small ? 23:28,weight:.bold,design:.rounded)).lineLimit(1).minimumScaleFactor(0.60)
                Spacer(minLength:0)
                Text(digits(index+1)+" / 32").font(mono(12)).foregroundColor(muted)
                Button(action:{ panel = 2; reveal = false }) {
                    Text("?").font(.system(size:17,weight:.semibold)).foregroundColor(paper)
                        .frame(width:30,height:30).background(ink(0x1d2b42)).clipShape(Circle()).frame(width:38,height:38)
                }
            }
        }
    }
    func switcher(_ small:Bool) -> some View {
        Button(action:toggle) {
            HStack(spacing:small ? 7:12) {
                ZStack {
                    RoundedRectangle(cornerRadius:13).fill(accent.opacity(0.13)).frame(width:45,height:45)
                    Path { p in
                        for i in 0...2 {
                            let y = CGFloat(3+i*6)
                            p.move(to:CGPoint(x:1,y:y+4))
                            p.addLine(to:CGPoint(x:11,y:y-1))
                            p.addLine(to:CGPoint(x:21,y:y+4))
                        }
                    }.stroke(accent,lineWidth:2).frame(width:22,height:23)
                }
                VStack(alignment:.leading,spacing:4) {
                    Text(room.scope.uppercased()+" LAW").font(mono(11)).foregroundColor(accent)
                    Text(room.law).font(.system(size:18,weight:.semibold)).lineLimit(1).minimumScaleFactor(0.68)
                }
                Spacer(minLength:2)
                if !small { Text(run.active ? "ON":"OFF").font(mono(12)).lineLimit(1).frame(width:26).foregroundColor(run.active ? accent : muted) }
                ZStack {
                    Capsule().fill(run.active ? accent:ink(0x41536d)).frame(width:48,height:28)
                    Circle().fill(run.active ? night:paper).frame(width:22,height:22).offset(x:run.active ? 10 : -10)
                }
            }.padding(.horizontal,small ? 10:15).frame(height:small ? 63:72)
                .background(RoundedRectangle(cornerRadius:20).fill(run.active ? accent.opacity(0.12) : ink(0x142035)))
                .overlay(RoundedRectangle(cornerRadius:20).stroke(run.active ? accent : ink(0x293950),lineWidth:1))
        }.accessibilityValue(run.active ? "On" : "Off")
    }

    func key(_ n:Int,_ small:Bool) -> some View {
        let legal = advance(index,run,vectors[n]).bot != run.bot
        return Button(action:{ move(vectors[n]) }) {
            ZStack {
                RoundedRectangle(cornerRadius:16).fill(ink(legal ? 0x20344a:0x151f32))
                Path { p in
                    p.move(to:CGPoint(x:3,y:21))
                    p.addLine(to:CGPoint(x:21,y:3))
                    p.move(to:CGPoint(x:5,y:3))
                    p.addLine(to:CGPoint(x:21,y:3))
                    p.addLine(to:CGPoint(x:21,y:19))
                }.stroke(legal ? ice:ink(0x53637b),lineWidth:2.6)
                    .frame(width:24,height:24).rotationEffect(.degrees([270.0,0.0,180.0,90.0][n]))
            }.frame(width:small ? 65:78,height:small ? 45:56)
        }.accessibilityLabel(["Up left","Up right","Down left","Down right"][n])
    }
    func tool(_ label:String,_ reverse:Bool,_ action:@escaping ()->Void) -> some View {
        Button(action:action) {
            VStack(spacing:8) {
                Path { p in
                    p.move(to:CGPoint(x:3,y:7))
                    p.addLine(to:CGPoint(x:10,y:1))
                    p.move(to:CGPoint(x:3,y:7))
                    p.addLine(to:CGPoint(x:10,y:13))
                    p.move(to:CGPoint(x:3,y:7))
                    p.addLine(to:CGPoint(x:14,y:7))
                    p.addCurve(to:CGPoint(x:14,y:23),control1:CGPoint(x:26,y:7),control2:CGPoint(x:26,y:23))
                    if !reverse {
                        p.addCurve(to:CGPoint(x:4,y:16),control1:CGPoint(x:9,y:23),control2:CGPoint(x:5,y:21))
                    }
                }.stroke(muted,lineWidth:2).frame(width:26,height:26)
                Text(label).font(.system(size:13,weight:.medium)).foregroundColor(muted)
            }.frame(width:56,height:68)
        }
    }
    func controls(_ small:Bool) -> some View {
        HStack(spacing:4) {
            tool("Undo",true,undo).opacity(history.isEmpty ? 0.44:1)
            Spacer(minLength:0)
            VStack(spacing:8) {
                HStack(spacing:8) { key(0,small); key(1,small) }
                HStack(spacing:8) { key(2,small); key(3,small) }
            }
            Spacer(minLength:0)
            tool("Reset",false,{ load(index) })
        }
    }
    func primary(_ title:String,_ action:@escaping ()->Void) -> some View {
        Button(action:action) {
            Text(title).font(.headline).foregroundColor(night)
                .frame(maxWidth:.infinity).frame(height:52)
                .background(RoundedRectangle(cornerRadius:16).fill(ice))
        }
    }
    var finished:some View {
        VStack(spacing:16) {
            Text(index == rooms.count-1 ? "All laws explored" : "Chamber complete").font(.title2).bold().foregroundColor(ice)
            Text(String(history.count)+" actions").font(mono(14)).foregroundColor(muted)
            primary(index == rooms.count-1 ? "View chambers":"Next chamber  →") {
                if index == rooms.count-1 { panel = 1 }
                else { load(index+1) }
            }
            Button("Replay chamber") { load(index) }.frame(height:38)
        }
    }
    func play(_ small:Bool) -> some View {
        VStack(spacing:small ? 6:14) {
            heading(small)
            Diorama(index:index,run:run,tap:travel)
                .padding(.horizontal,small ? -16 : -22)
            if done { finished }
            else {
                Text(message.isEmpty ? objective:message).foregroundColor(message.isEmpty ? paper:warm)
                    .font(.system(size:small ? 14:16,weight:.medium))
                    .multilineTextAlignment(.center).frame(height:small ? 34:42)
                switcher(small)
                controls(small).padding(.vertical,small ? 0:8)
            }
        }
        .padding(.horizontal,small ? 16:22).padding(.top,small ? 0:4).padding(.bottom,small ? 6:18)
    }
    var widePlay:some View {
        HStack(spacing:16) {
            Diorama(index:index,run:run,tap:travel)
            VStack(spacing:8) {
                heading(true)
                if done { finished }
                else {
                    Text(message.isEmpty ? objective:message).foregroundColor(message.isEmpty ? paper:warm)
                        .font(.system(size:14,weight:.medium)).multilineTextAlignment(.center).frame(height:36)
                    switcher(true)
                    controls(true)
                }
            }.frame(width:300)
        }.padding(.horizontal,16)
    }
    var back:some View {
        HStack {
            Button("‹  Back") { panel = 0 }.foregroundColor(ice).frame(height:44)
            Spacer()
            Text(digits(index+1)+" / 32").font(mono(14)).foregroundColor(muted)
        }
    }
    var library:some View {
        VStack(alignment:.leading,spacing:10) {
            back
            Text("Chambers").font(.largeTitle).bold()
            Text(String(solved)+" of 32 complete").font(.subheadline).foregroundColor(muted)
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
                .background(RoundedRectangle(cornerRadius:14).fill(n == index ? ink(0x1d414b):ink(0x172236)))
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
                    Text("Tap a floor tile to walk. Tap a neighboring cube to push it, or use the arrows. Bright arrows show possible moves. You can undo every step.")
                    Text(room.scope.uppercased()+" LAW").font(mono(13)).foregroundColor(accent)
                    Text(room.law).font(.title2).bold()
                    Text(room.tip)
                    Text(index < 24 ? "Docked cubes turn mint. The purple exit turns mint when it’s ready." : "Mint outlines mark satisfied pads. The exit turns mint when all pads agree.")
                    if reveal { Text(room.hint).foregroundColor(warm) }
                    else { primary("Reveal hint") { reveal = true } }
                }.frame(maxWidth:.infinity,alignment:.leading).padding(.bottom,18)
            }
        }.padding(.horizontal,22)
    }
    var body:some View {
        ZStack {
            night.ignoresSafeArea()
            GeometryReader { geo in
                Group {
                    if panel == 1 { library }
                    else if panel == 2 { guide }
                    else if geo.size.width > 600 && geo.size.height < 730 { widePlay }
                    else { play(geo.size.height<715 || geo.size.width<360) }
                }.frame(maxWidth:geo.size.height < 730 ? 1080 : 760,maxHeight:.infinity)
                    .frame(width:geo.size.width,height:geo.size.height)
            }
        }.foregroundColor(paper).buttonStyle(.plain)
    }
}
