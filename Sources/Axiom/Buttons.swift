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
            case "Close": move(5,5);line(19,19);move(5,19);line(19,5)
            case "Back": move(15,4);line(7,12);line(15,20)
            case "Undo": move(9,4);line(3,10);line(9,16);move(3,10);line(16,10);line(20,14);line(20,21)
            case "Reset": move(3,4);line(3,11);line(10,11);move(3,11);line(10,4);line(17,4);line(21,9);line(21,16);line(16,21);line(8,21);line(5,18)
            case "Hint": move(12,2);line(21,12);line(12,22);line(3,12);line(12,2);move(12,8);line(12,16)
            case "Grid":
                for x:CGFloat in [3,14] { for y:CGFloat in [3,14] { move(x,y);line(x+7,y);line(x+7,y+7);line(x,y+7);line(x,y) } }
            case "Haptics":
                move(2,12);line(6,12);line(8,5);line(12,20);line(16,3);line(18,12);line(22,12)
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
                Glyph(shape:symbol)
            }.frame(width:44,height:44)
        }.accessibilityLabel(symbol)
    }
}
