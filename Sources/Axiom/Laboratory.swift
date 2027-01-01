import SwiftUI
import Foundation

struct AxiomRoot:View {
    @AppStorage("liveExperiments") var lab=true
    var body:some View {
        if lab { Laboratory(openChambers:{lab=false}) } else { Console(openLab:{lab=true}) }
    }
}

private let names=["The Bell","Undertow","Eclipse","The Ascent"]
private let laws=["Dissipation","Gravitation","Time","Reciprocity"]
private let revelations=["Friction can feed a swing.","Gravity followed your hand.","Three clocks. One instant.","A closed engine moved itself."]
private let fieldNotes=[
    "Friction usually steals energy. Hold anywhere to make it feed the pendulum instead. The same field reinforces the glass. Let go while the core burns white and break both panes.",
    "Gravity has no fixed source. Rest your finger on the glass to draw the fragments in. Lift it and they coast. Feed all three amber intakes until they glow mint.",
    "Time used to pass equally on all three tracks. Hold anywhere on one track to stop its clock. When two moons line up they lock together and release the brake. Lift and catch the third.",
    "Pull down anywhere. The weight descends and the hull rises in reaction. Lift your finger to let the weight return without pushing the hull back. Reach the upper clamps."
]

extension Experiment {
    var instruction:String {
        if won {
            if phase<3 { return finger==nil ? "":"Lift to continue" }
            return act==3 ? "Tap to revisit the experiments":"Tap to descend"
        }
        if let anomaly { return anomaly.instruction }
        switch act {
        case 0:
            if finger != nil && bell.charge>0.96 { return "Release to break the glass" }
            if bell.breaks.contains(where:{$0>=0}) { return "Break the remaining pane" }
            return finger==nil ? "Hold to feed the swing":"Keep holding"
        case 1:return "Draw fragments into the amber ports"
        case 2:
            if orrery.held>=0 { return "Hold until the moons align" }
            if orrery.joined { return "Hold again to align the third" }
            return "Hold a ring to stop its clock"
        default:
            if drive.piston>35 { return "Lift to cancel the reaction" }
            return "Pull down to raise the capsule"
        }
    }
}

struct Laboratory:View {
    let openChambers:()->Void
    @AppStorage("liveObservation") var saved=0
    @AppStorage("liveFindings") var legacy=0
    @AppStorage("lawsObserved") var findings = -1
    @AppStorage("lawCheckpoint") var savedPhase = -1
    @AppStorage("axiomMute") var mute=false
    @AppStorage("axiomHaptics") var haptics=true
    @State private var motor=LabClock()
    @State private var paused=false
    @State private var openTime=0.0
    @State private var active=false
    @State private var tracking=false
    @GestureState private var touching=false

    private func audio(_ i:Int) {
        #if os(iOS)
        Feedback.shared.cancel()
        Soundtrack.shared.play(room:i,muted:mute)
        #endif
    }
    private func sound(_ cue:Cue,_ strength:Double) {
        #if os(iOS)
        Feedback.shared.play(cue,after:0,strength:strength,sound:!mute,touch:haptics)
        #endif
    }
    private func begin(_ i:Int,_ stage:Int=0,_ descent:Bool=false) {
        tracking=false
        motor.start(i,stage)
        motor.descending=descent
        saved=i
        savedPhase=stage
        paused=false
        audio(i)
        #if os(iOS)
        if !mute { Soundtrack.shared.arrive() }
        #endif
    }
    private func suspend(_ stop:Bool) {
        tracking=false
        if motor.scene.finger != nil { motor.scene.lift() }
        motor.last=0
        openTime=now()
        paused=stop
    }
    private func tool(_ shape:String,_ label:String,_ perform:@escaping ()->Void) -> some View {
        Button(action:perform) {
            ZStack {
                Circle().fill(ink(0x151519,0.65))
                Circle().stroke(paper.opacity(0.25),lineWidth:1)
                Glyph(shape:shape)
            }.frame(width:44,height:44)
        }.accessibilityLabel(label)
    }
    private func chapter(_ i:Int,_ s:Experiment,_ width:CGFloat) -> some View {
        let record=Record(mask:max(0,findings))
        let diameter=min(46,width/6.7)
        return HStack(spacing:0) {
            Button(action:{begin(i,record.next(i))}) {
                Text(names[i]).font(.system(size:20,weight:.semibold))
                    .foregroundColor(i==s.act ? warm:paper)
                    .lineLimit(1).minimumScaleFactor(0.65)
                    .frame(maxWidth:.infinity,alignment:.leading).frame(height:48)
                    .contentShape(Rectangle())
            }
            ForEach(0..<4,id:\.self) { j in
                Button(action:{ if record.accessible(i,j) { begin(i,j) } }) {
                    ZStack {
                        if i==s.act && s.phase==j {
                            Circle().stroke(warm,lineWidth:1.2).frame(width:diameter-6,height:diameter-6)
                        }
                        if record.accessible(i,j) {
                            Text(digits(j+1)).font(mono(14))
                                .foregroundColor(record.complete(i,j) ? ice:paper)
                        } else {
                            Circle().fill(muted.opacity(0.36)).frame(width:5,height:5)
                        }
                    }.frame(width:diameter,height:48).contentShape(Rectangle())
                }.disabled(!record.accessible(i,j))
                 .accessibilityLabel(names[i]+" "+digits(j+1))
            }
        }
    }

    private func sheet(_ s:Experiment,_ size:CGSize,_ time:Double) -> some View {
        let w=min(400,size.width-50)
        let a=eased((time-openTime)/0.28)
        return ZStack {
            night.opacity(0.91).ignoresSafeArea()
            VStack(spacing:16) {
                HStack {
                    tool("Close","Resume",{suspend(false)})
                    Spacer()
                    tool("Reset","Restart stage",{begin(s.act,s.phase)})
                    #if os(iOS)
                    tool(mute ? "Muted":"Sound","Sound",{mute.toggle();audio(s.act)})
                    tool("Haptics","Haptics",{haptics.toggle();sound(.step,0.7)}).opacity(haptics ? 1:0.38)
                    #endif
                }
                ScrollView {
                    VStack(alignment:.leading,spacing:15) {
                        Text("FIELD NOTES     /     "+digits(s.phase+1)+" OF 04").font(mono(12)).foregroundColor(warm)
                        Text(s.anomaly?.note ?? fieldNotes[s.act]).font(.body).fixedSize(horizontal:false,vertical:true)
                            .padding(.bottom,10)
                        ForEach(0..<4,id:\.self) { i in
                            chapter(i,s,w)
                            Rectangle().fill(paper.opacity(0.14)).frame(height:1)
                        }
                        Button(action:openChambers) {
                            HStack {
                                Glyph(shape:"Grid")
                                Text("Original chambers").font(.headline)
                                Spacer()
                                Text("36").font(mono(13))
                            }.frame(height:54).contentShape(Rectangle())
                        }
                    }.frame(width:w).padding(.bottom,24)
                }
            }.frame(width:w,height:max(140,size.height-42)).offset(y:CGFloat(1-a)*18)
        }.frame(width:size.width,height:size.height).opacity(a)
    }

    private func field(_ s:Experiment,_ size:CGSize,_ scale:CGFloat) -> some View {
        Canvas { context,area in
            let t=s.age
            let tremor=s.act==0 ? max(0,1-(s.age-s.bell.strike)/0.19):0
            let dx=CGFloat(sin(t*100)*tremor*2.7)
            let dy=CGFloat(cos(t*88)*tremor*2.1)
            let drop=motor.descending ? 1-CGFloat(eased(t/0.85)):0
            let crossing=s.phase<3 && s.finale>0 && s.finger==nil
            let beyond=crossing ? eased((s.finale-1.42)/0.70):0
            let arrival=s.phase>0 ? 1-eased(t/0.72):0
            var p=Painter(ctx:context,u:scale,x:area.width/2+dx,y:area.height/2+dy+drop*area.height*0.34)
            p.vault(s.act,t,s.energy,max(260,area.height/scale/2),area.width/scale/2)
            p.u *= CGFloat(1+0.65*beyond-0.21*arrival)
            if let anomaly=s.anomaly {
                anomaly.draw(p)
            } else {
            switch s.act {
            case 0:
                let dates=s.bell.breaks.map { $0<0 ? -1:t-$0 }
                p.hammer(s.bell.angle,s.bell.speed,s.bell.charge,dates[0],dates[1],t,s.finger != nil && !s.won)
            case 1:s.swarm.draw(p,t)
            case 2:p.eclipse(s.orrery,t,s.finale)
            default:p.capsule(s.drive,t,s.finale)
            }
            }
            if arrival+beyond>0 {
                let fade=max(arrival,beyond)
                context.fill(Path(CGRect(origin:.zero,size:area)),with:.color(night.opacity(fade)))
                let outline=CGFloat(1-fade)
                let aperture=Painter(ctx:context,u:scale,x:area.width/2,y:area.height/2)
                for i in 0...2 {
                    let r=CGFloat(13+i*5)+280*outline*outline
                    aperture.circleLine(ice.opacity(fade*0.46),0,0,r,1)
                }
            }
            if drop>0 {
                context.fill(Path(CGRect(origin:.zero,size:area)),with:.color(night.opacity(Double(drop))))
                // Crossing the service girders between shafts.
                for j in 0...2 {
                    let y=area.height*(drop*1.68-CGFloat(j)*0.27)-14
                    context.fill(Path(CGRect(x:0,y:y,width:area.width,height:12)),with:.color(night))
                }
            }
            if s.won && s.finale<1.6 {
                let v=CGFloat(eased(s.finale/1.6))
                p.circleLine(paper.opacity(Double(1-v)*0.66),0,0,350*v,0.6)
                p.glow(paper.opacity(Double(1-v)*0.65),0,0,480,480)
            }
        }.allowsHitTesting(false)
    }

    private func readout(_ s:Experiment,_ size:CGSize) -> some View {
        let portrait=size.height>size.width*1.35
        let wide=size.width>size.height*1.27
        let w=size.width,h=size.height
        let lift=CGFloat(eased(s.age/0.55))
        let appeared=s.finger != nil || s.released>=0
        let titleAlpha=appeared ? 1-eased((s.age-s.firstTouch)/0.38):1.0
        let chapterTag=digits(s.act+1)+"   /   "+laws[s.act].uppercased()+"   ·   "+digits(s.phase+1)
        let heading=(s.anomaly?.title ?? names[s.act]).uppercased()
        let titleWidth=wide ? min(214,w*0.32):(portrait ? w-36:w-114)
        let fontSize=min(portrait ? CGFloat(38):22,titleWidth/(CGFloat(heading.count)*0.75))
        let top=portrait ? max(70,h*0.126):CGFloat(39)
        let y=wide ? h-32 : h-max(39,h*0.094)
        let hint=s.instruction
        return ZStack {
            if !s.won {
                VStack(spacing:6) {
                    Text(chapterTag).font(mono(portrait ? 12:(wide ? 9:10))).foregroundColor(ink(0xffcf9f))
                    Text(heading).font(.system(size:fontSize,weight:.heavy))
                        .lineLimit(1).minimumScaleFactor(0.56)
                }.frame(width:titleWidth)
                    .position(x:wide ? w-titleWidth/2-12:w/2,y:top+(1-lift)*12)
                    .opacity(Double(lift)*titleAlpha)
            } else {
                VStack(spacing:6) {
                    Text(laws[s.act].uppercased()).font(mono(12)).foregroundColor(ice)
                    Text(s.anomaly?.discovery ?? revelations[s.act]).font(.system(size:portrait ? 22:16,weight:.bold))
                        .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.67)
                }.frame(width:wide ? 155:w-110).position(x:wide ? w-88:w/2,y:top)
                    .opacity(eased((s.finale-0.18)/0.58))
            }
            VStack(spacing:10) {
                if !wide && !hint.isEmpty {
                    Path { p in
                        p.addEllipse(in:CGRect(x:6,y:6,width:10,height:10))
                        let r=CGFloat(7+3*sin(s.age*3))
                        p.addEllipse(in:CGRect(x:11-r,y:11-r,width:2*r,height:2*r))
                    }.stroke(s.won ? ice:paper.opacity(0.85),lineWidth:1.2).frame(width:22,height:22)
                }
                Text(hint).font(.system(size:15,weight:.medium))
                    .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.72)
            }.frame(width:wide ? max(114,w*0.23):w-26)
                .position(x:wide ? w*0.853:w/2,y:y)
                .opacity(s.won ? eased((s.finale-1.08)/0.43):eased((s.age-0.3)/0.4))
        }.allowsHitTesting(false)
    }
    private func surface(_ time:Double,_ size:CGSize) -> some View {
        let scale=min(size.width/390,size.height/520)
        let s=snapshot(time)
        return ZStack {
            field(s,size,scale).ignoresSafeArea()
            Color.black.opacity(0.001).contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance:0)
                    .updating($touching) { _,state,_ in state=true }
                    .onChanged { v in
                        guard !paused && !motor.scene.won else { return }
                        if !tracking {
                            sound(.step,0.42)
                            motor.scene.touch(point(v.startLocation,size,scale))
                        }
                        tracking=true
                        motor.scene.touch(point(v.location,size,scale))
                    }.onEnded { v in
                        guard !paused else { return }
                        if tracking && !motor.scene.won {
                            motor.scene.touch(point(v.location,size,scale))
                        }
                        motor.scene.lift()
                        if !tracking && motor.scene.finale>=1.15 {
                            if s.phase<3 { begin(s.act,s.phase+1) }
                            else if s.act==3 { suspend(true) }
                            else { begin(s.act+1,0,true) }
                        }
                        tracking=false
                    })
                .allowsHitTesting(!paused)
            if !paused { readout(s,size) }
            tool("Chambers","Experiments",{suspend(true)})
                .position(x:39,y:36).opacity(paused ? 0:1).allowsHitTesting(!paused)
            if s.won {
                Color.clear.frame(width:1,height:1).allowsHitTesting(false)
                    .onAppear {
                        findings=max(findings,0) | (1<<(4*s.act+s.phase))
                        if s.phase<3 { savedPhase=s.phase+1 }
                    }
                if s.phase<3 && s.finale>=2.12 && !paused && !tracking {
                    Color.clear.frame(width:1,height:1).allowsHitTesting(false)
                        .onAppear {
                            if motor.scene.won && motor.scene.phase==s.phase { begin(s.act,s.phase+1) }
                        }
                }
            }
            if paused { sheet(s,size,time) }
        }.frame(width:size.width,height:size.height)
    }
    private func point(_ p:CGPoint,_ size:CGSize,_ scale:CGFloat) -> TouchPoint {
        TouchPoint(x:Double((p.x-size.width/2)/scale),y:Double((p.y-size.height/2)/scale))
    }
    private func snapshot(_ time:Double) -> Experiment {
        if !paused {
            if tracking && !touching && motor.scene.finger != nil { motor.scene.lift() }
            if let event=motor.advance(time) { sound(event,event == .step ? 0.32:0.96) }
        }
        return motor.scene
    }
    var body:some View {
        ZStack {
            night.ignoresSafeArea()
            GeometryReader { geo in
                TimelineView(.animation(minimumInterval:paused ? 0.08:labInterval)) { clock in
                    surface(clock.date.timeIntervalSince1970,geo.size)
                }
            }
        }.foregroundColor(paper).buttonStyle(.plain)
        .onAppear {
            if !active {
                active=true
                let mask=findings<0 ? Record.migrate(legacy):findings
                findings=mask
                let i=min(3,max(0,saved))
                let record=Record(mask:mask)
                let resume=(0...3).contains(savedPhase) && record.accessible(i,savedPhase)
                begin(i,resume ? savedPhase:record.next(i))
            }
        }
        .onDisappear {
            #if os(iOS)
            Feedback.shared.cancel()
            #endif
        }
    }
    private var labInterval:Double {
        #if os(iOS)
        return 1.0/60
        #else
        return 1.0/16
        #endif
    }
}
