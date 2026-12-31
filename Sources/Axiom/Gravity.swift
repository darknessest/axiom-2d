import Foundation
#if !AXIOM_TEST
import SwiftUI
#endif

// A sealed collector. The finger supplies a moving gravity well. A small
// tangential component keeps the fragments circulating around its core.
struct Gravity {
    private struct Shard {
        var x:Double, y:Double, vx:Double, vy:Double
        var live=true
    }
    private static let mouths:[(Double,Double)] = [(0,-1),(0.8660254038,0.5),(-0.8660254038,0.5)]
    private static let capacity=10
    private var shards:[Shard] = []
    private var fill = [0,0,0]
    private var flash = [0.0,0.0,0.0]
    private var focusX=0.0, focusY=0.0, pull=0.0
    private(set) var energy=0.0
    private(set) var hits=0
    var won:Bool { hits==Self.capacity*Self.mouths.count }

    init() {
        for i in 0..<45 {
            let a=Double(i)*2.39996323
            let r=106*sqrt((Double(i)+0.4)/45)
            let v=Double(10+i*7%11)
            shards.append(Shard(x:r*cos(a),y:r*sin(a),vx: -v*sin(a),vy:v*cos(a)))
        }
    }

    mutating func tick(_ dt:Double,_ x:Double,_ y:Double,_ down:Bool) {
        let active=down && !won
        if active {
            // Touching the surrounding frame pulls toward its inner face.
            let k=134/max(134,sqrt(x*x+y*y))
            focusX=x*k
            focusY=y*k
        }
        pull=clamp01(pull+dt*(active ? 9 : -4))
        for j in flash.indices { flash[j]=max(0,flash[j]-dt*2.7) }
        for i in shards.indices where shards[i].live {
            var p=shards[i]
            if active {
                let dx=focusX-p.x, dy=focusY-p.y
                let r2=dx*dx+dy*dy
                let force=Double(755+(i%7)*24)/sqrt(r2+400)
                let spin=0.14+Double(i%5)*0.021+684/(760+r2)
                p.vx+=dt*((dx-dy*spin)*force-2.65*p.vx)
                p.vy+=dt*((dy+dx*spin)*force-2.65*p.vy)
            }
            // Releasing leaves velocity intact. Only a collision changes it.
            p.x+=dt*p.vx
            p.y+=dt*p.vy
            let radius2=p.x*p.x+p.y*p.y
            if radius2>=123*123 {
                for j in Self.mouths.indices where fill[j]<Self.capacity {
                    let (a,b)=Self.mouths[j]
                    // The initial slow drift cannot push through a membrane.
                    if p.x*a+p.y*b>=123 && abs(p.x*b-p.y*a)<28 && p.vx*a+p.vy*b>26 {
                        fill[j]+=1
                        flash[j]=1
                        hits+=1
                        p.live=false
                        break
                    }
                }
                if radius2>135*135 {
                    let r=sqrt(radius2)
                    let nx=p.x/r, ny=p.y/r
                    let bounce=1.76*max(0,p.vx*nx+p.vy*ny)
                    p.vx-=nx*bounce
                    p.vy-=ny*bounce
                    p.x=nx*135
                    p.y=ny*135
                }
            }
            shards[i]=p
        }
        let lamp=flash.max() ?? 0
        energy=won ? 1:min(1,Double(hits)*0.016+0.29*pull+0.28*lamp)
    }

    #if !AXIOM_TEST
    func draw(_ brush:Painter,_ time:Double) {
        vessel(brush)
        let x=CGFloat(focusX), y=CGFloat(focusY)
        if pull>0 {
            brush.glow(ice.opacity(pull*0.68),x,y,90,90)
            for i in 0..<3 {
                let t=CGFloat((time*1.35+Double(i)/3).truncatingRemainder(dividingBy:1))
                circle(brush,ice.opacity(pull*Double(t)*0.8),x,y,38-32*t,1)
            }
            brush.dot(paper.opacity(pull),x,y,5,5)
        }
        // Batch all facets into a few paths. At high speed every fragment
        // has a velocity trail, but the number of draw calls stays fixed.
        var halos=Path(), trails=Path(), faces=Path(), facets=Path()
        for i in shards.indices where shards[i].live {
            let p=shards[i]
            let a=CGFloat(p.x), b=CGFloat(p.y)
            let speed=sqrt(p.vx*p.vx+p.vy*p.vy)
            let m=CGFloat(p.vx/max(1,speed)), n=CGFloat(p.vy/max(1,speed))
            let r=CGFloat(1.45+Double(i%4)*0.29)
            let length=CGFloat(min(25,speed*0.085))
            if length>3 {
                trails.move(to:brush.at(a,b))
                trails.addLine(to:brush.at(a-m*length,b-n*length))
            }
            let d=brush.u*5*r
            halos.addEllipse(in:CGRect(origin:brush.at(a-2.5*r,b-2.5*r),size:CGSize(width:d,height:d)))
            let dx=m*r, dy=n*r
            let tip=brush.at(a+dx*2,b+dy*2), tail=brush.at(a-dx*1.6,b-dy*1.6)
            faces.move(to:tip)
            faces.addLine(to:brush.at(a-dy,b+dx))
            faces.addLine(to:tail)
            faces.closeSubpath()
            facets.move(to:tip)
            facets.addLine(to:brush.at(a+dy,b-dx))
            facets.addLine(to:tail)
            facets.closeSubpath()
        }
        brush.ctx.stroke(trails,with:.color(ice.opacity(0.35)),lineWidth:1.25*brush.u)
        brush.ctx.fill(halos,with:.color(ice.opacity(0.14)))
        brush.ctx.fill(faces,with:.color(ink(0x66d8d0)))
        brush.ctx.fill(facets,with:.color(ink(0xf2fff9)))
        for j in Self.mouths.indices { intake(brush,j,time) }
    }

    private func circle(_ p:Painter,_ c:Color,_ x:CGFloat,_ y:CGFloat,_ r:CGFloat,_ width:CGFloat) {
        let d=2*r*p.u
        let box=CGRect(origin:p.at(x-r,y-r),size:CGSize(width:d,height:d))
        p.ctx.stroke(Path(ellipseIn:box),with:.color(c),lineWidth:width*p.u)
    }

    private func vessel(_ p:Painter) {
        // A forged rim around a dark, partially transparent observation well.
        p.dot(ink(0x030b0f,0.42),0,5,338,338)
        p.dot(ink(0x021317,0.56),0,0,305,305)
        circle(p,night,0,0,152,28)
        let bounds=CGRect(origin:p.at(-153,-153),size:CGSize(width:306*p.u,height:306*p.u))
        let metal=Gradient(colors:[ink(0x9ca49d),ink(0x414f51),ink(0x758588),ink(0x263035),ink(0x122126)])
        p.ctx.stroke(Path(ellipseIn:bounds),with:.linearGradient(metal,startPoint:p.at(-115,-132),endPoint:p.at(90,145)),lineWidth:20*p.u)
        circle(p,ink(0xc2cec9,0.66),0,0,163,1)
        circle(p,ink(0x0a1417),0,0,151,7)
        circle(p,ice.opacity(0.28+energy*0.5),0,0,151,1)
        circle(p,ink(0x021015),0,0,142,4)
        circle(p,ice.opacity(0.48),0,0,139,1.3)
        circle(p,ice.opacity(0.13),0,0,116,0.65)
        circle(p,ice.opacity(0.10),0,0,69,0.65)
        var bolts=Path(), slots=Path()
        for i in 0..<72 {
            let angle=CGFloat(i)*CGFloat.pi/36
            let a=cos(angle), b=sin(angle)
            if i%4==0 {
                bolts.addEllipse(in:CGRect(x:p.x+p.u*(a*158-1.6),y:p.y+p.u*(b*158-1.6),width:p.u*3.2,height:p.u*3.2))
            }
            slots.move(to:p.at(a*136,b*136))
            let length:CGFloat=i%6==0 ? 128:133
            slots.addLine(to:p.at(a*length,b*length))
        }
        p.ctx.fill(bolts,with:.color(ink(0x101c20)))
        p.ctx.stroke(slots,with:.color(ink(0xbeffee,0.45)),lineWidth:p.u*0.85)
    }

    private func intake(_ p:Painter,_ j:Int,_ time:Double) {
        let a=CGFloat(Self.mouths[j].0), b=CGFloat(Self.mouths[j].1)
        let full=fill[j]==Self.capacity
        let light=full ? ice:warm
        let pulse=0.5+0.5*sin(time*3.6)
        // Local coordinates run across the intake, then radially outward.
        func bar(_ c:Color,_ s:CGFloat,_ t:CGFloat,_ r:CGFloat,_ width:CGFloat) {
            p.line(c,width,a*r-b*s,b*r+a*s,a*r-b*t,b*r+a*t)
        }
        p.poly(ink(0x101416),a*123+b*31,b*123-a*31,a*123-b*31,b*123+a*31,
               a*145-b*41,b*145+a*41,a*174-b*33,b*174+a*33,a*174+b*33,b*174-a*33,a*145+b*41,b*145-a*41)
        bar(ink(0x778484),-33,33,151,35)
        bar(ink(0x39464a),-32,32,152,32)
        bar(ink(0x222b2e),-29,29,148,34)
        bar(ink(0x0b1317),-27,27,145,27)
        bar(light.opacity(0.6),-27,27,167,1.6)
        bar(light.opacity(0.28),-28,28,130,9)
        bar(light,-28,28,124,3)
        bar(paper.opacity(0.75),-28,28,123,1)
        for k in 0..<Self.capacity {
            let x=CGFloat(k)*5.1-23
            let color=k<fill[j] ? light:ink(0x354649)
            bar(color,x-1.7,x+1.7,146,16)
        }
        if !full {
            let r=CGFloat(105+8*pulse)
            p.line(light,2.4,a*r+9*b,b*r-9*a,a*(r+5),b*(r+5))
            p.line(light,2.4,a*r-9*b,b*r+9*a,a*(r+5),b*(r+5))
        }
        let surge=flash[j]
        p.glow(light.opacity(0.38+0.4*pulse+surge*0.22),a*132,b*132,73,73)
        if surge>0 { circle(p,light.opacity(surge),a*125,b*125,CGFloat(41-34*surge),1.6) }
    }
    #endif
}
