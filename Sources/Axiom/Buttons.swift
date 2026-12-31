import SwiftUI

struct Glyph:View {
    let shape:String
    var body:some View {
        Path { p in
            func move(_ x:CGFloat,_ y:CGFloat) { p.move(to:CGPoint(x:x,y:y)) }
            func line(_ x:CGFloat,_ y:CGFloat) { p.addLine(to:CGPoint(x:x,y:y)) }
            switch shape {
            case "Chambers":
                for i:CGFloat in [5,12,19] { move(3,i); line(i==12 ? 16:21,i) }
            case "Sound","Muted":
                move(4,17);line(4,6);line(16,3);line(16,14)
                p.addEllipse(in:CGRect(x:0,y:15,width:4,height:4))
                p.addEllipse(in:CGRect(x:12,y:12,width:4,height:4))
                if shape=="Muted" { move(1,1);line(23,23) }
            case "Power":
                move(13,1);line(4,14);line(11,14);line(10,23);line(20,9);line(13,9);line(13,1)
            default:
                move(4,20);line(20,4);move(5,4);line(20,4);line(20,19)
            }
        }.stroke(paper,lineWidth:1.9).frame(width:24,height:24)

    }
}
extension Console {
    func roundKey(_ symbol:String,_ action:@escaping ()->Void) -> some View {
        Button(action:action) {
            ZStack {
                Circle().fill(ink(0x1c191d,0.82))
                Circle().stroke(ink(0xece5dd,0.22),lineWidth:1)
                if symbol=="Help" { Text("?").font(.system(size:20,weight:.medium)) }
                else { Glyph(shape:symbol) }
            }.frame(width:44,height:44)
        }.accessibilityLabel(symbol)
    }
}
