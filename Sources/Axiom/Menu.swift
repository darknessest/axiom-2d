import SwiftUI

extension Console {
    private func row(_ title:String,_ icon:String,_ action:@escaping ()->Void) -> some View {
        Button(action:action) {
            HStack(spacing:18) {
                Glyph(shape:icon)
                Text(title).font(.system(size:20,weight:.medium))
                Spacer()
            }.padding(.horizontal,4).frame(height:54).contentShape(Rectangle())
        }
    }
    private func roomKey(_ n:Int) -> some View {
        Button(action:{ if n<=solved { load(n) } }) {
            Text(digits(n+1)).font(mono(16))
                .foregroundColor(n < solved ? ice : paper.opacity(n<=solved ? 1:0.35))
                .frame(maxWidth:.infinity).frame(height:48)
                .background(RoundedRectangle(cornerRadius:4).fill(n==index ? ink(0xeb4734,0.42):paper.opacity(0.075)))
        }.disabled(n>solved)
    }
    private var library:some View {
        VStack(alignment:.leading,spacing:22) {
            ForEach(0..<chapters.count,id:\.self) { ch in
                VStack(alignment:.leading,spacing:10) {
                    Text(chapters[ch]).font(.headline)
                    HStack(spacing:8) {
                        ForEach(0..<4,id:\.self) { column in roomKey(ch*4+column) }
                    }
                }
            }
        }
    }

    private var guide:some View {
        VStack(alignment:.leading,spacing:19) {
            Text(room.law).font(.title2).bold().foregroundColor(accent)
            Text(room.tip).font(.body)
            if decks[index].crystals>0 {
                Text("Each gold crystal fills one diamond on the exit. Collect them all, then enter when it glows mint.")
            }
            if isCliff(index) {
                Text("The view stays fixed. Swipe diagonally off a lip to fall. Swipe straight down when there is just one landing.")
            } else {
                Text("Swipe diagonally to move. Tap for an ordinary step to a neighbor. Drag sideways to rotate.")
            }
            Text("Tap the bolt to change the law. Drag it to swap sides.")
            if index<8 { Text("Blue fields hold. Open edges drop away.") }
            if !room.pads.isEmpty { Text("Launched cubes break cracked panels. Gold sockets catch them.") }
            if !message.isEmpty { Text(message).foregroundColor(ink(0xff9081)) }
            if reveal {
                Text(room.hint).font(.title3).foregroundColor(warm)
            } else {
                row("Listen for a clue","Hint",{withAnimation(.easeOut(duration:0.4)){ reveal=true }})
            }
        }
    }

    private var actions:some View {
        VStack(alignment:.leading,spacing:5) {
            row("Undo move","Undo",{undo();show(0)})
                .disabled(history.isEmpty || done || committed)
                .opacity(history.isEmpty || done || committed ? 0.36:1)
            row("Restart room","Reset",{load(index)})
            row("Chambers","Grid",{show(2)})
            row("Live experiments","Power",{silenceImpacts(); openLab()})
            row("Field notes","Hint",{show(3)})
            #if os(iOS)
            row(mute ? "Sound off":"Sound on",mute ? "Muted":"Sound",{silenceImpacts();mute.toggle();music(index,mute)})
            row(haptics ? "Haptics on":"Haptics off","Haptics",{
                silenceImpacts()
                haptics.toggle()
                if haptics { Feedback.shared.play(.step,after:0,strength:0.84,sound:false,touch:true) }
            })
            #endif
        }
    }

    func menu(_ page:Int,_ size:CGSize,_ cover:Double,_ phase:Double) -> some View {
        let width=min(430,size.width-60)
        let compact=size.height<490
        let label=page==2 ? "Chambers" : page==3 ? "Field notes":room.title
        return ZStack {
            night.opacity(cover*0.77).ignoresSafeArea()
            VStack(alignment:.leading,spacing:compact ? 12:22) {
                HStack {
                    roundKey(page==1 ? "Close":"Back",{show(page==1 ? 0:1)})
                    Spacer()
                    Text(digits(index+1)+"   /   36").font(mono(13)).foregroundColor(paper.opacity(0.78))
                }
                Text(label.uppercased()).font(.system(size:compact ? 25:32,weight:.heavy))
                    .lineLimit(1).minimumScaleFactor(0.60)
                Rectangle().fill(ink(0xff5646)).frame(width:40,height:3)
                ScrollView {
                    VStack(alignment:.leading,spacing:16) {
                        if page==2 { library }
                        else if page==3 { guide }
                        else { actions }
                    }.frame(maxWidth:.infinity,alignment:.leading).padding(.bottom,30)
                }
            }.frame(width:width,height:max(100,size.height-(compact ? 26:60)))
                .opacity(cover)
                .offset(x:CGFloat(1-cover)*(-34),y:CGFloat(1-phase)*16)
        }.frame(width:size.width,height:size.height)
            .contentShape(Rectangle()).allowsHitTesting(panel>0)
    }
}
