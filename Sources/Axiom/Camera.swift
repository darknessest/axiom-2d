import Foundation
import SwiftUI

struct FlightDeck {
    var points:[Cell] = []
    var floor:[Cell] = []
    var pads:[Cell] = []
    var exit = Cell(0,0)
    init(_ room:Room) {
        for y in 0...6 {
            for x in 0...6 {
                let p = Cell(x,y)
                if room.tile(p) == " " { continue }
                points.append(p)
                if room.open(p) { floor.append(p) }
                if room.tile(p) == "E" { exit = p }
                if "TN*".contains(room.tile(p)) { pads.append(p) }
            }
        }
    }
}
let decks = rooms.map { FlightDeck($0) }

// Orthographic camera. Unit vectors are the projected local tile axes.
struct Camera {
    let index:Int
    var a:CGFloat
    var b:CGFloat
    var cx:CGFloat
    var cy:CGFloat
    var unit:CGFloat
    var tilt:CGFloat
    var depth:[Cell]
    init(_ size:CGSize,_ index:Int,_ theta:Double) {
        self.index=index
        let c = CGFloat(cos(theta)), s = CGFloat(sin(theta))
        let ax = c-s, bx = -c-s
        var left:CGFloat = 100, right:CGFloat = -100, back:CGFloat = 100, front:CGFloat = -100
        let cells = decks[index].points
        for p in cells {
            let x = ax*CGFloat(p.x)+bx*CGFloat(p.y)
            let y = -bx*CGFloat(p.x)+ax*CGFloat(p.y)+CGFloat(tier(index,p))*4.8
            left = min(left,x)
            right = max(right,x)
            back = min(back,y)
            front = max(front,y)
        }
        depth = cells.sorted { l,r in
            if tier(index,l) != tier(index,r) { return tier(index,l)<tier(index,r) }
            let dz = -bx*CGFloat(l.x-r.x)+ax*CGFloat(l.y-r.y)
            return dz < 0
        }
        let tall = size.height > size.width*1.1
        tilt = tall ? 0.64:0.55
        let w = max(9.8,right-left+2.42)
        let h = (front-back)*tilt+5.0
        unit = max(1,min(size.width/w,size.height/h))
        a=ax
        b=bx
        cx=size.width/2 - unit*(left+right)*0.5
        cy=size.height/2 - unit*(front+back)*0.5*tilt - unit*0.15
    }
    func center(_ p:Cell) -> CGPoint {
        let x=CGFloat(p.x), y=CGFloat(p.y)
        return CGPoint(x:cx+unit*(a*x+b*y),y:cy+unit*tilt*(-b*x+a*y+CGFloat(tier(index,p))*4.8))
    }
    func pick(_ pt:CGPoint, _ run:Run) -> Cell {
        if isCliff(index) {
            for p in depth.reversed() {
                let v=center(p)
                if abs(pt.x-v.x)+abs(pt.y-v.y)/tilt < unit*1.04 { return p }
            }
            let v=center(run.bot)
            let x=(pt.x-v.x)/unit, y=(pt.y-v.y)/(unit*tilt)
            return run.bot+Cell(Int(((a*x-b*y)/2).rounded()),Int(((b*x+a*y)/2).rounded()))
        }
        for p in run.cubes {
            let pos = center(p)
            if abs(pt.x-pos.x) < unit*0.65 && pt.y < pos.y && pt.y > pos.y-unit*1.13 { return p }
        }
        let x=(pt.x-cx)/unit, y=(pt.y-cy)/(unit*tilt)
        return Cell(Int(((a*x-b*y)/2).rounded()),Int(((b*x+a*y)/2).rounded()))
    }
    func corners(_ scale:CGFloat) -> [CGPoint] {
        let x=(a+b)*scale*0.5, y=(a-b)*scale*0.5
        return [CGPoint(x:x,y:y*tilt),CGPoint(x:-y,y:x*tilt),
                CGPoint(x:-x,y:-y*tilt),CGPoint(x:y,y:-x*tilt)]
    }
}

extension Painter {
    func slab(_ corners:[CGPoint],_ z:CGFloat,_ h:CGFloat,_ top:Color,_ left:Color,_ right:Color) {
        if h>0 {
            for i in 0...3 {
                let p=corners[i], q=corners[(i+1)%4]
                if p.x <= q.x { continue }
                poly(p.y>q.y ? left:right,p.x,p.y+z,q.x,q.y+z,q.x,q.y+z+h,p.x,p.y+z+h)
            }
        }
        let a=corners[0], b=corners[1], c=corners[2], d=corners[3]
        poly(top,a.x,a.y+z,b.x,b.y+z,c.x,c.y+z,d.x,d.y+z)
    }
    func line(_ c:Color,_ width:CGFloat,_ a:CGFloat,_ b:CGFloat,_ d:CGFloat,_ e:CGFloat) {
        var path = Path()
        path.move(to:at(a,b))
        path.addLine(to:at(d,e))
        ctx.stroke(path,with:.color(c),lineWidth:width*u)
    }
    func ring(_ c:Color,_ radius:CGFloat,_ z:CGFloat,_ thickness:CGFloat) {
        let r = CGRect(x:x-u*radius,y:y+u*(z-radius*0.53),width:u*radius*2,height:u*radius*1.06)
        ctx.stroke(Path(ellipseIn:r),with:.color(c),lineWidth:u*thickness)
    }
    func pillar(_ camera:Camera,_ p:Cell,_ wall:Bool,_ live:Bool,_ pulse:Double) {
        let id = (p.x*7+p.y*11)%5
        let height:CGFloat = isCliff(camera.index) ? 0.62+CGFloat(id)*0.2 : CGFloat(id)*0.45+1.25
        let rim = live ? ice : ink(0xff6555)
        if id==2 || id==4 {
            let taper:CGFloat=isCliff(camera.index) ? 0.16:0.31
            slab(camera.corners(taper),height+0.4,6.8,ink(0x302829),ink(0x201c1f,0.65),ink(0x130f12,0.72))
            line(ink(0xff6047,0.4),0.018,taper,height+0.5,taper,height+5.9)
        }
        slab(camera.corners(0.82),0.38,height,ink(0x1e1d21),ink(0x363436),ink(0x1a191e))
        if id==2 || id==4 {
            slab(camera.corners(0.78),height+0.38,0.07,rim,rim.opacity(0.7),rim.opacity(0.5))
            slab(camera.corners(0.6),height+0.45,0.46,ink(0x1a191e),ink(0x302d2e),ink(0x131215))
            line(rim.opacity(0.33),0.022,0,height+0.9,0,height+1.67)
            dot(rim,0,height+1.67,0.08,0.08)
        }
        slab(camera.corners(0.98),0.10,0.41,ink(0x2b292a),ink(0x535051),ink(0x312d2f))
        slab(camera.corners(0.977),0.03,0.085,ink(0x121114),ink(0x121114),ink(0x121114))
        let border = live ? ink(0x8ddacf):ink(0xd4cbc2)
        slab(camera.corners(0.98),0,0.065,border,ink(0x8e8a88),ink(0x655d5a))
        slab(camera.corners(0.942),-0.005,0,ink(id==2 ? 0x8a8988:0x78787a),ice,ice)
        if pulse>0 { slab(camera.corners(0.94),-0.007,0,ice.opacity(pulse*0.6),ice,ice) }
        if wall {
            slab(camera.corners(0.96),-0.63,0.66,ink(0x666163),ink(0x373638),ink(0x211f23))
            slab(camera.corners(0.91),-0.635,0,ink(0x393839),ice,ice)
            slab(camera.corners(0.68),-0.648,0.02,ink(0x444345),ice,ice)
            for i in -1...1 {
                let x=CGFloat(i)*0.14
                line(ink(0x1a181b),0.065,x-0.17,-0.75+x*0.6,x+0.17,-0.55+x*0.6)
            }
        }
    }
}
