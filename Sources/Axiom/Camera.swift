import Foundation
import SwiftUI

struct FlightDeck {
    var points:[Cell] = []
    var pads:[Cell] = []
    var fields:[(Cell,Cell)] = []
    var lips:[(Cell,Cell)] = []
    let crystals:Int
    var exit = Cell(0,0)
    init(_ index:Int) {
        let room=rooms[index]
        crystals=room.cells("+").count
        for y in 0...6 {
            for x in 0...6 {
                let p = Cell(x,y)
                if room.tile(p) == " " { continue }
                points.append(p)
                for d in vectors where room.field(p,d) { fields.append((p,d)) }
                if isCliff(index) && room.open(p) {
                    for d in vectors where launchEdge(index,p,d) { lips.append((p,d)) }
                }
                if room.tile(p) == "E" { exit = p }
                if "T*".contains(room.tile(p)) { pads.append(p) }
            }
        }
    }
}
let decks = rooms.indices.map { FlightDeck($0) }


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
    // Constant projected height for each deck. At the fixed heading
    // adjacent decks never overlap, including in landscape.
    static let deckHeight=CGFloat(Descent.deckHeight)
    func depthAt(_ x:CGFloat,_ y:CGFloat) -> CGFloat { a*y-b*x }
    func projected(_ x:CGFloat,_ y:CGFloat,_ level:CGFloat) -> CGPoint {
        CGPoint(x:cx+unit*(a*x+b*y),y:cy+unit*(tilt*depthAt(x,y)+level*Self.deckHeight))
    }
    // Draw the guide along the same parabola as the robot. The center
    // of mass is supported until the half-tile lip.
    func fallPoint(_ from:Cell,_ to:Cell,_ t:CGFloat) -> CGPoint {
        let start=center(from), end=center(to)
        let h=CGFloat(tier(index,to)-tier(index,from))*Self.deckHeight*unit
        if h<0 { return fallPoint(to,from,1-t) }
        let distance=CGFloat(max(1,abs(from.x-to.x)+abs(from.y-to.y)))
        let air=max(0,(distance*t-0.5)/(distance-0.5))
        return CGPoint(x:start.x+(end.x-start.x)*t,y:start.y+(end.y-start.y-h)*t+h*air*air)
    }
    init(_ size:CGSize,_ index:Int,_ theta:Double) {
        self.index=index
        let heading=isCliff(index) ? 0:theta
        let c = CGFloat(cos(heading)), s = CGFloat(sin(heading))
        let ax = c-s, bx = -c-s
        var left:CGFloat = 100, right:CGFloat = -100, back:CGFloat = 100, front:CGFloat = -100
        let cells = decks[index].points
        let wide=size.width>size.height
        let slope:CGFloat=wide ? 0.53:0.63
        tilt=slope
        for p in cells {
            let x = ax*CGFloat(p.x)+bx*CGFloat(p.y)
            let y = -bx*CGFloat(p.x)+ax*CGFloat(p.y)+CGFloat(tier(index,p))*Self.deckHeight/slope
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
        let viewWidth=max(100,size.width-(wide ? 94:0))
        let viewHeight=max(100,size.height-(wide ? 24:80))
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
        projected(CGFloat(p.x),CGFloat(p.y),CGFloat(tier(index,p)))
    }
    // Hit testing returns a world direction, so the orbit transform used
    // for screen-relative swipes must not be applied a second time.
    func tappedNeighbor(_ point:CGPoint,_ state:Run) -> Cell? {
        // Cargo is drawn over the floor and walls. A distant crate also
        // occludes the tile behind it, even if that tile is adjacent.
        for cell in depth.reversed() where state.cubes.contains(cell) {
            let at=center(cell)
            let x=(point.x-at.x)/unit, y=(point.y-at.y)/unit
            if abs(x)<0.65 && y >= -1.12 && y<=0.10 {
                return adjacentStep(index,state,cell)
            }
        }
        for cell in depth.reversed() {
            let at=center(cell)
            let x=(point.x-at.x)/unit, y=(point.y-at.y)/unit
            let raised=rooms[index].wall(cell) && !state.rubble.contains(cell)
            let dy=raised ? y+max(0,min(1.1,-y)):y
            // Invert the projected tile axes at the actual deck height.
            let i=(a*x-b*dy/tilt)*0.5
            let j=(b*x+a*dy/tilt)*0.5
            if abs(i)<=0.5 && abs(j)<=0.5 { return adjacentStep(index,state,cell) }
        }
        return nil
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
        // Draw supports from the bottom up. No exposed top caps or
        // signal colors below the deck, even when seen through a gap.
        if !isCliff(camera.index) && (id==2 || id==4) {
            let shaft=min(4.5,max(0.6,room-height-0.95))
            slab(camera.corners(0.32),height+0.29,shaft,ink(0x1b191d),ink(0x201c1f),ink(0x130f12))
        }
        let base=camera.corners(0.82)
        slab(base,0.38,height,ink(0x1e1d21),ink(0x393e3d),ink(0x161b1c))
        slab(camera.corners(0.98),0.10,0.41,ink(0x2b292a),ink(0x535051),ink(0x312d2f))
        slab(camera.corners(0.977),0.03,0.085,ink(0x121114),ink(0x121114),ink(0x121114))
        let border = live ? ink(0x8ddacf):ink(0xb7bbb4)
        slab(camera.corners(0.98),0,0.065,border,ink(0x8e8a88),ink(0x655d5a))
        slab(camera.corners(0.942),-0.005,0,ink(id==2 ? 0x8b908a:0x787e7a),ice,ice)
        if pulse>0 { slab(camera.corners(0.94),-0.007,0,ice.opacity(pulse*0.6),ice,ice) }
    }
    // Rim lights rotate with the marked edge.
    func guardEdge(_ camera:Camera,_ direction:Cell,_ color:Color,_ width:CGFloat) {
        let nx = camera.a*CGFloat(direction.x)+camera.b*CGFloat(direction.y)
        let ny = -camera.b*CGFloat(direction.x)+camera.a*CGFloat(direction.y)
        let x=0.46*nx, y=0.46*ny*camera.tilt
        let dx=0.423*ny, dy=0.423*nx*camera.tilt
        line(color,width,x-dx,y+dy,x+dx,y-dy)
    }

    // Each fracture is a tapered ribbon in face coordinates. Width is
    // measured along the rim, so it foreshortens with the concrete.
    private func crackedConcrete(_ camera:Camera) {
        let rim=camera.corners(0.96)
        let height:CGFloat=1.10
        let stone=ink(0xded1b7)
        // Blend the side lighting continuously as a face turns through
        // head-on. A left/right color switch would flash under the fissure.
        for i in rim.indices {
            let p=rim[i], q=rim[(i+1)%4]
            guard p.x>q.x else { continue }
            let light=clamp01(0.5+Double((p.y-q.y)/camera.tilt)*0.52)
            let shade=Color(red:0.397+0.19*light,green:0.349+0.176*light,blue:0.31+0.14*light)
            poly(shade,p.x,p.y-height,q.x,q.y-height,q.x,q.y+0.02,p.x,p.y+0.02)
        }
        slab(rim,-height,0,stone,stone,stone)
        slab(camera.corners(0.88),-height,0,ink(0xbeb39e),stone,stone)

        typealias Knot = (across:CGFloat, down:CGFloat, radius:CGFloat)
        func fracture(_ start:CGPoint,_ end:CGPoint,_ far:CGPoint,_ knots:[Knot]) {
            let dx=end.x-start.x, dy=end.y-start.y
            let vx=far.x-start.x, vy=far.y-start.y
            for scale:CGFloat in [1,0.31] {
                func point(_ knot:Knot,_ side:CGFloat) -> CGPoint {
                    let t=knot.across+side*scale*knot.radius
                    return at(start.x+t*dx+knot.down*vx,start.y-height+t*dy+knot.down*vy)
                }
                var path=Path()
                path.move(to:point(knots[0],-1))
                for knot in knots.dropFirst() { path.addLine(to:point(knot,-1)) }
                for knot in knots.reversed() { path.addLine(to:point(knot,1)) }
                path.closeSubpath()
                ctx.fill(path,with:.color(scale==1 ? ink(0x38261e):ink(0xff9a52)))
            }
        }

        // Each rim knot is shared by the cap and its corresponding side.
        // On the cap, "down" runs inward. On the sides it runs vertically.
        let seams:[Knot]=[(0.28,0,0.056),(0.44,0,0.037),(0.39,0,0.049),(0.62,0,0.034)]
        for i in rim.indices {
            let p=rim[i], q=rim[(i+1)%4]
            let seam=seams[i]
            let far=rim[(i+3)%4]
            switch i {
            case 0:
                fracture(p,q,far,[seam,(0.46,0.18,0.049),(0.40,0.32,0.068),(0.58,0.58,0.053),(0.49,0.73,0.045),(1-seams[2].across,1,seams[2].radius)])
            case 1:
                // The two branches terminate on bends of the main split.
                fracture(p,q,far,[seam,(0.54,0.18,0.030),(0.47,0.25,0.037),(0.58,0.42,0.018)])
            case 3:
                fracture(p,q,far,[seam,(0.74,0.18,0.043),(0.68,0.40,0.021)])
            default: break
            }
            // Same back-face test as slab. A hidden face never paints over the cap.
            guard p.x>q.x else { continue }
            let base=CGPoint(x:p.x,y:p.y+height)
            let x=seam.across
            let bend:CGFloat=i%2==0 ? 1:-1
            fracture(p,q,base,[seam,(x+0.12*bend,0.21,0.047),(x+0.05*bend,0.37,0.038),
                               (x+0.21*bend,0.61,0.048),(x+0.13*bend,0.76,0.023),(x+0.23*bend,1,0)])
            fracture(p,q,base,[(x+0.05*bend,0.37,0.025),(x-0.09*bend,0.46,0.021),(x-0.14*bend,0.65,0)])
        }
    }

    func wall(_ camera:Camera,_ damaged:Bool,_ highlighted:Double) {
        let steel=ink(0x1b2122)
        if damaged {
            crackedConcrete(camera)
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

extension Painter {
    func safetyRail(_ camera:Camera,_ direction:Cell,_ lift:CGFloat) {
        let nx=camera.a*CGFloat(direction.x)+camera.b*CGFloat(direction.y)
        let ny = -camera.b*CGFloat(direction.x)+camera.a*CGFloat(direction.y)
        let x=0.48*nx, y=0.48*ny*camera.tilt
        let dx=0.44*ny, dy=0.44*nx*camera.tilt
        let h=0.47*lift
        for sign:CGFloat in [-1,1] {
            let px=x+dx*sign, py=y-dy*sign
            line(night,0.115,px,py,px,py-h)
        }
        line(night,0.18,x-dx,y+dy-h,x+dx,y-dy-h)
        for k in -2...2 {
            let a=CGFloat(k)*0.4
            line(warm,0.103,x+dx*(a-0.135),y-dy*(a-0.135)-h,x+dx*(a+0.135),y-dy*(a+0.135)-h)
        }
    }

    func guide(_ camera:Camera,_ from:Cell,_ to:Cell,_ ready:Bool,_ time:Double) {
        let light=ready ? ice:warm
        let sweep=CGFloat((time*0.82).truncatingRemainder(dividingBy:1))
        var mark=self
        for i in 2...9 {
            let t=CGFloat(i)/10
            let point=camera.fallPoint(from,to,t)
            mark.x=point.x
            mark.y=point.y
            let size:CGFloat=0.092+max(0,1-abs(sweep-t)*6)*0.09
            mark.dot(night.opacity(0.7),0,0,size+0.05,size+0.05)
            mark.dot(light,0,0,size,size)
        }
        if !ready {
            let at=camera.fallPoint(from,to,0.68)
            mark.x=at.x
            mark.y=at.y
            mark.u=max(u,27)
            mark.dot(night,0,0,0.69,0.69)
            mark.poly(warm,0.07,-0.27,-0.17,0.04,-0.026,0.04,-0.08,0.27,0.18,-0.05,0.03,-0.05)
        }
        let target=camera.center(to)
        mark.x=target.x
        mark.y=target.y
        mark.u=u
        mark.ring(night.opacity(0.8),0.66,-0.04,0.129)
        mark.ring(light,0.66,-0.04,0.069)
        if ready { mark.ring(ice.opacity(Double(1-sweep)),0.66+sweep*0.32,-0.04,0.048) }
    }
}

extension Camera {
    // First step to the intended coordinate, then rotate the world-space
    // radius. Undo traces exactly the same arc in the other direction.
    func quarterTurn(_ from:Cell,_ to:Cell,_ t:CGFloat) -> CGPoint {
        let aim=Cell(to.y,6-to.x)
        if !vectors.contains(aim-from) && vectors.contains(Cell(from.y,6-from.x)-to) {
            return quarterTurn(to,from,1-t)
        }
        let stride=min(1,t/0.32)
        let angle=Double.pi*0.5*Double(max(0,(t-0.32)/0.68))
        let dx=CGFloat(aim.x-3), dy=CGFloat(aim.y-3)
        let x=dx*CGFloat(cos(angle))-dy*CGFloat(sin(angle))
        let y=dx*CGFloat(sin(angle))+dy*CGFloat(cos(angle))
        let hub=center(Cell(3,3)), start=center(from)
        let endX=hub.x+unit*(a*x+b*y)
        let endY=hub.y+unit*tilt*(a*y-b*x)
        return CGPoint(x:start.x+(endX-start.x)*stride,y:start.y+(endY-start.y)*stride)
    }
}
