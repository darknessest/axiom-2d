import SwiftUI

func ink(_ hex:Int, _ alpha:Double = 1) -> Color {
    Color(red:Double(hex >> 16)/255, green:Double((hex >> 8) & 255)/255, blue:Double(hex & 255)/255, opacity:alpha)
}
let ice = ink(0x54f3dc)
let muted = ink(0x9caec6)
let paper = ink(0xeff6ff)
let warm = ink(0xffb449)
let night = ink(0x090f1c)
let violet = ink(0xb18bff)

struct Projector {
    let size:CGSize
    let u:CGFloat
    let stretch:CGFloat
    let shiftX:CGFloat
    let shiftY:CGFloat
    init(size:CGSize, room:Room) {
        self.size = size
        var left = 0, right = 0, top = 6, bottom = 6
        for y in 0...6 {
            for x in 0...6 where room.tile(Cell(x,y)) != " " {
                left = min(left,x-y)
                right = max(right,x-y)
                top = min(top,x+y)
                bottom = max(bottom,x+y)
            }
        }
        let span = max(10.6,CGFloat(right-left)+2.35)
        let height = CGFloat(bottom-top)*0.55+3.95
        self.u = min(size.width/span,size.height/height)
        self.stretch = max(1,min(1.33,size.height/(height*self.u)))
        self.shiftX = CGFloat(left+right)*0.5
        self.shiftY = CGFloat(top+bottom)*0.5
    }
    func center(_ p:Cell) -> CGPoint {
        CGPoint(x:size.width/2 + (CGFloat(p.x-p.y)-shiftX)*u, y:size.height/2 + ((CGFloat(p.x+p.y)-shiftY)*u*0.55 + u*0.35)*stretch)
    }
    func cell(_ pt:CGPoint) -> Cell {
        let c = center(Cell(0,0))
        let a = (pt.x-c.x)/u
        let b = (pt.y-c.y)/(u*0.55*stretch)
        return Cell(Int(((b+a)/2).rounded()),Int(((b-a)/2).rounded()))
    }
}

struct Painter {
    var ctx:GraphicsContext
    let u:CGFloat
    var stretch:CGFloat = 1
    var x:CGFloat = 0
    var y:CGFloat = 0
    func at(_ a:CGFloat,_ b:CGFloat) -> CGPoint { CGPoint(x:x+a*u,y:y+b*u*stretch) }
    func poly(_ color:Color,_ values:CGFloat...) {
        var path = Path()
        path.move(to:at(values[0],values[1]))
        var i=2
        while i<values.count { path.addLine(to:at(values[i],values[i+1])); i+=2 }
        path.closeSubpath()
        ctx.fill(path,with:.color(color))
    }
    func dot(_ color:Color,_ a:CGFloat,_ b:CGFloat,_ w:CGFloat,_ h:CGFloat) {
        let r = CGRect(x:x+(a-w/2)*u,y:y+(b-h/2)*u*stretch,width:u*w,height:u*h*stretch)
        ctx.fill(Path(ellipseIn:r),with:.color(color))
    }
    func glow(_ color:Color,_ a:CGFloat,_ b:CGFloat,_ w:CGFloat,_ h:CGFloat) {
        for i in 1...8 {
            let k = CGFloat(i)/8
            dot(color.opacity(0.055),a,b,w*k,h*k)
        }
    }
    func diamond(_ c:Color,_ w:CGFloat,_ z:CGFloat) {
        let h = w*0.55
        poly(c,-w,z,0,z-h,w,z,0,z+h)
    }
    func block(_ w:CGFloat,_ z:CGFloat,_ height:CGFloat,_ top:Color,_ left:Color,_ right:Color) {
        let h = w*0.55
        poly(left,-w,z,0,z+h,0,z+h+height,-w,z+height)
        poly(right,0,z+h,w,z,w,z+height,0,z+h+height)
        diamond(top,w,z)
    }
    func tile(_ p:Cell, _ symbol:Character, _ active:Bool) {
        let edge = (p.x+p.y)%3==0
        block(0.997,0,edge ? 0.88:0.76,ink(0x617592),ink(0x263953),ink(0x17243b))
        block(0.99,0.15,0.053,ink(0x243650),ink(0x101b31),ink(0x101828))
        block(0.983,0,0.12,ink(0x627797),ink(0x3c5171),ink(0x304462))
        diamond(ink(edge ? 0x3a506e:0x364966),0.93,0.007)
        diamond(ink(edge ? 0x364b68:0x324561),0.83,0.007)
        if edge {
            poly(active ? ice : ink(0x6683aa),0.19,0.61,0.69,0.335,0.69,0.39,0.19,0.665)
        }
        if symbol == "#" {
            block(0.97,-0.6,0.64,ink(0x566785),ink(0x202c44),ink(0x131f36))
            diamond(ink(0x26334c),0.92,-0.59)
            diamond(ink(0x33415b),0.76,-0.59)
            for i in 0...2 {
                let t = CGFloat(i)*0.15
                poly(ink(0x627598),-0.79+t,-0.32+t*0.55,-0.72+t,-0.28+t*0.55,-0.72+t,-0.09+t*0.55,-0.79+t,-0.13+t*0.55)
            }
        }
        if symbol == "X" {
            diamond(ink(0x321f37),0.9,0)
            for a:CGFloat in [-1,1] {
                poly(ink(0xff647d),-0.5*a,-0.19,-0.36*a,-0.265,0.5*a,0.19,0.36*a,0.265)
            }
        }
    }
    func socket(_ full:Bool) {
        diamond(warm,0.91,0)
        diamond(ink(0x5e4433),0.8,0)
        diamond(ink(0xffaa34),0.54,0)
        diamond(ink(0x44333b),0.43,0)
        glow(warm,0,0,2.1,1.2)
        if full { diamond(ice,0.96,0) }
    }
    func cube(_ full:Bool) {
        let c = full ? ice:warm
        let dark = full ? ink(0x176060):ink(0x97411c)
        let side = full ? ink(0x219e8c):ink(0xe27424)
        dot(ink(0x000818,0.4),0,0.1,1.8,0.86)
        block(0.72,-0.83,0.86,c,side,dark)
        diamond(full ? ink(0xb9fff1):ink(0xffd989),0.60,-0.84)
        diamond(side,0.38,-0.84)
        diamond(c,0.27,-0.84)
        for a:CGFloat in [-1,1] {
            poly(ink(0x342c36),a*0.1,-0.48,a*0.61,-0.76,a*0.61,-0.14,a*0.1,0.14)
            poly(c,a*0.19,-0.44,a*0.52,-0.62,a*0.52,-0.2,a*0.19,-0.02)
            poly(dark,a*0.26,-0.4,a*0.45,-0.505,a*0.45,-0.24,a*0.26,-0.135)
        }
        glow(c,0,-0.75,2,1.7)
    }
    func gate(_ powered:Bool) {
        let light = powered ? ice:violet
        block(0.87,-0.1,0.16,light,ink(0x493790),ink(0x302762))
        diamond(ink(0x211c47),0.77,-0.1)
        for i in 0...9 {
            let b = CGFloat(i)*0.14
            poly(light.opacity(Double(10-i)*0.017),-0.59,-b,0.59,-b,0.59,-b-0.15,-0.59,-b-0.15)
        }
        dot(light,0,-0.12,1.19,0.64)
        dot(ink(0x393263),0,-0.12,0.94,0.47)
        glow(light,0,-0.65,2.4,2.7)
        for a:CGFloat in [-1,1] {
            poly(light,a*0.5,-0.12,a*0.54,-0.12,a*0.54,-1.23,a*0.5,-1.23)
            poly(light,0,-1.27,a*0.34,-0.97,a*0.34,-0.81,0,-1.1)
        }
    }
    func chip() {
        glow(warm,0,-0.54,1.5,2)
        poly(warm,0,-1.08,-0.32,-0.61,0,-0.12,0.32,-0.61)
        poly(ink(0xfff7ce),0,-1.08,-0.32,-0.61,0,-0.53)
        poly(ink(0xe97f1d),0,-0.53,0,-0.12,0.32,-0.61)
    }
    func bot(_ active:Bool) {
        let lamp = active ? ice:ink(0x6fdcff)
        let trim = ink(0x101c34)
        dot(ink(0x06102a,0.6),0,0.09,1.48,0.67)
        for a:CGFloat in [-1,1] {
            dot(trim,a*0.24,-0.05,0.42,0.48)
            dot(ink(0xa6c0dc),a*0.24,-0.08,0.34,0.29)
            dot(trim,a*0.45,-0.49,0.31,0.5)
            dot(paper,a*0.46,-0.55,0.25,0.35)
        }
        dot(trim,0,-0.55,0.88,0.87)
        dot(paper,0,-0.55,0.76,0.67)
        dot(lamp,0,-0.5,0.21,0.2)
        poly(trim,-0.23,-1.45,-0.33,-1.97,-0.25,-1.97,-0.15,-1.45)
        dot(lamp,-0.29,-1.99,0.22,0.22)
        glow(lamp,-0.29,-1.99,0.8,0.8)
        dot(trim,0,-1.19,1.44,1.21)
        dot(ink(0xb3cce4),0,-1.23,1.33,1.07)
        dot(paper,-0.04,-1.31,1.26,0.94)
        dot(trim,0.1,-1.13,1.07,0.68)
        for a:CGFloat in [-1,1] {
            dot(lamp,0.1+a*0.2,-1.13,0.12,0.27)
        }
        glow(lamp,0.1,-1.13,1.1,0.7)
    }
}

struct Diorama: View {
    let index:Int
    let run:Run
    let tap:(Cell)->Void
    var body: some View {
        GeometryReader { geo in
            Canvas { context,size in
                let room = rooms[index]
                let projection = Projector(size:size,room:room)
                var brush = Painter(ctx:context,u:projection.u)
                let on = run.powered(room)
                let moves = vectors.map { advance(index,run,$0).bot }
                brush.x=size.width/2
                brush.y=size.height/2
                brush.glow(ink(0x1b5180),0,0,17,13)
                for j in -8...8 {
                    for i in -7...7 {
                        brush.dot(ink(0x719fcd,0.26),CGFloat(i)+CGFloat(j%2)*0.5,CGFloat(j)*0.55,0.055,0.055)
                    }
                }
                for n in 0...12 {
                    for i in 0...6 {
                        let p = Cell(i,n-i)
                        let t = room.tile(p)
                        if t == " " { continue }
                        let pt = projection.center(p)
                        brush.x=pt.x
                        brush.y=pt.y
                        brush.stretch=projection.stretch
                        brush.tile(p,t,run.active)
                        if index >= 24 && (t == "T" || t == "N") {
                            let good = run.reaches(p,room) == run.wantsSignal(p,room)
                            let color = t == "N" ? ink(0xff5970) : warm
                            brush.diamond(good ? ice:color,0.98,0)
                            brush.diamond(ink(0x28213a),0.84,0)
                            brush.diamond(color,0.68,0)
                            brush.diamond(ink(0x28213a),0.5,0)
                            if run.wantsSignal(p,room) { brush.diamond(color,0.28,0) }
                        } else if t == "T" || t == "*" { brush.socket(run.cubes.contains(p)) }
                        if t == "E" { brush.gate(on) }
                        if moves.contains(p) && p != run.bot && t != "E" {
                            brush.dot(ice,0,0,0.24,0.13)
                            brush.glow(ice,0,0,0.96,0.52)
                        }
                    }
                }
                // Place moving pieces above static light shafts and ledges.
                for p in (run.chips + run.cubes + [run.bot]).sorted(by: { $0.x+$0.y < $1.x+$1.y }) {
                    brush.stretch=1
                    let t = room.tile(p)
                    let pt = projection.center(p)
                    brush.x = pt.x
                    brush.y = pt.y
                    if run.chips.contains(p) { brush.chip() }
                    if run.cubes.contains(p) { brush.cube((t=="T" || t=="*" || t=="N") && run.wantsSignal(p,room)) }
                    if run.bot == p { brush.bot(run.active) }
                }
            }.contentShape(Rectangle()).gesture(DragGesture(minimumDistance:0).onEnded { v in
                let proj = Projector(size:geo.size,room:rooms[index])
                let p = proj.cell(v.location)
                for cube in run.cubes {
                    let center = proj.center(cube)
                    if abs(center.x-v.location.x)<proj.u*0.68 && v.location.y<center.y && v.location.y>center.y-proj.u*1.14 {
                        tap(cube)
                        return
                    }
                }
                if p.inside { tap(p) }
            })
        }
    }
}
