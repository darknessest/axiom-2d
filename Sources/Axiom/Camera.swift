import Foundation
import SwiftUI

struct FlightDeck {
    var points:[Cell] = []
    var floor:[Cell] = []
    var pads:[Cell] = []
    var fields:[(Cell,Cell)] = []
    var exit = Cell(0,0)
    init(_ room:Room) {
        for y in 0...6 {
            for x in 0...6 {
                let p = Cell(x,y)
                if room.tile(p) == " " { continue }
                points.append(p)
                for d in vectors where room.field(p,d) { fields.append((p,d)) }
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
    let floorLimit:CGFloat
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
        let wide=size.width>size.height
        let viewWidth=max(100,size.width-(wide ? 94:0))
        let viewHeight=max(100,size.height-(wide ? 24:80))
        tilt = wide ? 0.53:0.63
        let w = max(9.8,right-left+2.55)
        // Allow for the robot above the rear tile and the support below the front tile.
        let h = (front-back)*tilt+6.6
        unit = max(1,min(viewWidth/w,viewHeight/h))
        floorLimit=size.height-(wide ? 10:28)
        a=ax
        b=bx
        cx=size.width/2 - unit*(left+right)*0.5
        cy=size.height/2 - unit*(front+back)*0.5*tilt - unit*0.77
    }
    func center(_ p:Cell) -> CGPoint {
        let x=CGFloat(p.x), y=CGFloat(p.y)
        return CGPoint(x:cx+unit*(a*x+b*y),y:cy+unit*tilt*(-b*x+a*y+CGFloat(tier(index,p))*4.8))
    }
    func pick(_ pt:CGPoint, _ run:Run) -> Cell {
        // The top of a raised wall projects above its footprint.
        // Match taps on the raised face before projecting onto the floor.
        for p in depth.reversed() where rooms[index].wall(p) && !run.rubble.contains(p) {
            let v=center(p)
            if abs(pt.x-v.x)+abs(pt.y-v.y+0.72*unit)/tilt < unit*0.81 { return p }
        }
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
    func pillar(_ camera:Camera,_ p:Cell,_ live:Bool,_ pulse:Double) {
        let id = (p.x*7+p.y*11)%5
        let room=max(1,(camera.floorLimit-y)/u)
        let nominal:CGFloat = isCliff(camera.index) ? 0.62+CGFloat(id)*0.2 : CGFloat(id)*0.45+1.25
        let height=min(nominal,max(0.42,room-1.6))
        let rim = live ? ice : ink(0xe92c20)
        if id==2 || id==4 {
            let taper:CGFloat=isCliff(camera.index) ? 0.16:0.27
            let shaft=min(4.5,max(0.6,room-height-0.95))
            slab(camera.corners(taper),height+0.4,shaft,ink(0x302829),ink(0x201c1f),ink(0x130f12))
            line(rim.opacity(0.4),0.018,taper,height+0.5,taper,height+shaft+0.28)
        }
        slab(camera.corners(0.82),0.38,height,ink(0x1e1d21),ink(0x393e3d),ink(0x161b1c))
        if id==2 || id==4 {
            slab(camera.corners(0.78),height+0.38,0.07,rim,rim.opacity(0.7),rim.opacity(0.5))
            slab(camera.corners(0.6),height+0.45,0.46,ink(0x1a191e),ink(0x302d2e),ink(0x131215))
            line(rim.opacity(0.33),0.022,0,height+0.9,0,height+1.41)
            dot(rim,0,height+1.41,0.08,0.08)
        }
        slab(camera.corners(0.98),0.10,0.41,ink(0x2b292a),ink(0x535051),ink(0x312d2f))
        slab(camera.corners(0.977),0.03,0.085,ink(0x121114),ink(0x121114),ink(0x121114))
        let border = live ? ink(0x8ddacf):ink(0xb7bbb4)
        slab(camera.corners(0.98),0,0.065,border,ink(0x8e8a88),ink(0x655d5a))
        slab(camera.corners(0.942),-0.005,0,ink(id==2 ? 0x8b908a:0x787e7a),ice,ice)
        if pulse>0 { slab(camera.corners(0.94),-0.007,0,ice.opacity(pulse*0.6),ice,ice) }
    }
    // Edge lights show the actual destination under the current law.
    func guardEdge(_ camera:Camera,_ direction:Cell,_ color:Color,_ width:CGFloat) {
        let nx = camera.a*CGFloat(direction.x)+camera.b*CGFloat(direction.y)
        let ny = -camera.b*CGFloat(direction.x)+camera.a*CGFloat(direction.y)
        let x=0.46*nx, y=0.46*ny*camera.tilt
        let dx=0.423*ny, dy=0.423*nx*camera.tilt
        line(color,width,x-dx,y+dy,x+dx,y-dy)
    }

    func wall(_ camera:Camera,_ damaged:Bool,_ highlighted:Double) {
        let steel=ink(0x1b2122)
        if damaged {
            // Concrete with exposed aggregate. The branching fracture wraps
            // over the near side and stays legible at all four headings.
            slab(camera.corners(0.96),-1.10,1.12,ink(0xded1b7),ink(0x968673),ink(0x65594f))
            slab(camera.corners(0.88),-1.104,0,ink(0xbeb39e),steel,steel)
            for k in 0...3 {
                let v=camera.corners(0.77)[k]
                line(ink(0x706456),0.052,v.x*0.8,v.y*0.8-1.11,v.x,v.y-1.11)
            }
            for w:CGFloat in [0.13,0.045] {
                let c=w>0.05 ? ink(0x33231b):ink(0xff9a52)
                line(c,w,-0.43,-1.29,-0.06,-1.09)
                line(c,w,-0.06,-1.09,0.23,-1.10)
                line(c,w,0.23,-1.10,-0.10,-0.79)
                line(c,w,-0.10,-0.79,0.12,-0.55)
                line(c,w,0.12,-0.55,-0.10,-0.12)
                line(c,w,-0.10,-0.12,0.06,0.31)
                line(c,w,-0.07,-1.10,0.32,-1.35)
                line(c,w*0.65,-0.10,-0.12,-0.47,-0.18)
            }
        } else {
            slab(camera.corners(0.965),-0.94,0.97,ink(0x646963),ink(0x363b3d),ink(0x191e20))
            slab(camera.corners(0.91),-0.95,0,steel,steel,steel)
            slab(camera.corners(0.77),-0.96,0,ink(0x373d40),steel,steel)
            for i in -1...1 {
                let k=CGFloat(i)*0.20
                let a=camera.a, b=camera.b
                let ax=a*k-0.24*b, ay=(-b*k-0.24*a)*camera.tilt
                let bx=a*k+0.24*b, by=(-b*k+0.24*a)*camera.tilt
                line(ink(0x121619),0.105,ax,ay-0.96,bx,by-0.96)
                line(ink(0xbfc4bd),0.047,ax,ay-1,bx,by-1)
            }
            for v in camera.corners(0.815) { dot(ink(0xc0c1ba),v.x,v.y-0.96,0.078,0.075) }
        }
        if highlighted>0 {
            slab(camera.corners(0.92),damaged ? -1.11:-0.98,0,ink(0xff443a,0.68*highlighted),steel,steel)
            glow(ink(0xff483a).opacity(highlighted),0,-0.75,2.4,1.3)
        }
    }

    // Only the guarded face carries a pair of steel emitters and a light curtain.
    func barrier(_ camera:Camera,_ d:Cell,_ time:Double,_ impact:Double) {
        let nx=camera.a*CGFloat(d.x)+camera.b*CGFloat(d.y)
        let ny = -camera.b*CGFloat(d.x)+camera.a*CGFloat(d.y)
        let x=0.49*nx, y=0.49*ny*camera.tilt
        let dx=0.44*ny, dy=0.44*nx*camera.tilt
        let ax=x-dx, ay=y+dy, bx=x+dx, by=y-dy
        let energy=ink(0x55caff)
        let h:CGFloat=0.63+0.14*CGFloat(impact)
        poly(energy.opacity(0.24+impact*0.44),ax,ay,bx,by,bx,by-h,ax,ay-h)
        line(energy,0.047,ax,ay-h,bx,by-h)
        line(ink(0xe1f6ff),0.034,ax,ay,bx,by)
        let z=h*CGFloat((time*0.66).truncatingRemainder(dividingBy:1))
        line(energy.opacity(0.55),0.026,ax,ay-z,bx,by-z)
        for side:CGFloat in [-1,1] {
            let a=x+dx*side, b=y-dy*side
            line(ink(0x141d26),0.105,a,b+0.05,a,b-h-0.08)
            line(ink(0xc1ecff),0.044,a,b-h*0.25,a,b-h)
            glow(energy,a,b-h,0.33,0.38)
        }
    }
}
