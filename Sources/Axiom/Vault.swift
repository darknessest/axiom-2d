import Foundation
import SwiftUI

// Cross section of the plant. All distances are relative to the machine,
// including the height of the observation deck and the vanishing light.
private struct ShaftLight {
    let haze:Color
    let furnace:Color
    let rim:Color

    init(_ act:Int) {
        switch act {
        case 1:
            haze=ink(0x102e36); furnace=ink(0x298a94); rim=ink(0xbafff3)
        case 2:
            haze=ink(0x391e16); furnace=ink(0xd76c25); rim=ink(0xffe6a4)
        case 3:
            haze=ink(0x43182b); furnace=ink(0xeb4948); rim=ink(0xffc7a2)
        default:
            haze=ink(0x3e1019); furnace=ink(0xc0181c); rim=ink(0xffab7d)
        }
    }
}

extension Painter {
    func vault(_ act:Int,_ time:Double,_ energy:Double,_ extent:CGFloat,_ halfWidth:CGFloat) {
        let light=ShaftLight(act)
        let power=clamp01(energy)
        let w=halfWidth+5, h=extent+5
        let void=ink(0x0a0a0f)
        let bounds=Path(CGRect(x:x-w*u,y:y-h*u,width:2*w*u,height:2*h*u))
        let air=Gradient(colors:[void,light.haze,light.furnace,light.haze,void])
        ctx.fill(bounds,with:.linearGradient(air,startPoint:at(0,-267),endPoint:at(0,369)))

        // Separate shafts of light from a high opening. Fade their ends in haze.
        let drift=CGFloat(sin(time*0.17))*3
        func ray(_ a:CGFloat,_ width:CGFloat,_ intensity:Double) {
            let tx=a+drift, bx=tx-199
            var beam=Path()
            beam.move(to:at(tx,-228))
            beam.addLine(to:at(tx+width,-228))
            beam.addLine(to:at(bx+width*2.7,210))
            beam.addLine(to:at(bx,210))
            beam.closeSubpath()
            let color=light.rim.opacity(intensity*(1+0.9*power))
            let ramp=Gradient(colors:[color.opacity(0),color,color.opacity(0)])
            ctx.fill(beam,with:.linearGradient(ramp,startPoint:at(0,-228),endPoint:at(0,210)))
        }
        ray(88,76,0.076)
        ray(97,22,0.052)
        ray(130,3,0.059)
        ray(171,16,0.036)

        // At this distance the piers lose their color to the air.
        for i in 0..<12 {
            let center=CGFloat(i*43-243)
            let top=CGFloat((i*71)%113+24)
            let span=CGFloat(10+i*7%17)
            let bevel=span*0.38
            let opacity=0.15+Double(i%3)*0.065
            poly(void.opacity(opacity),center-span,top+bevel,center,top,
                 center+span,top+bevel,center+span,h,center-span,h)
            poly(void.opacity(opacity),center,top,center+span,top+bevel,center+span,h,center,h)
            line(light.rim.opacity(0.18),0.7,center-span,top+bevel,center,top)
            if i%2==0 {
                for j in 0...2 {
                    dot(light.rim.opacity(0.42),center+4,top+CGFloat(j*4+10),1,1.8)
                }
            }
        }
        // Furnace light wells up between the towers.
        let heat=light.furnace.opacity(0.25+power*0.31)
        let glow=Gradient(colors:[heat.opacity(0),heat,heat.opacity(0)])
        ctx.fill(bounds,with:.linearGradient(glow,startPoint:at(0,-64),endPoint:at(0,245)))

        for side:CGFloat in [-1,1] {
            var edge=self
            edge.x+=side*173*u
            edge.vaultWall(side,light,h,w,time,power)
        }

        // Two banks of nearer ribs emerge below the instruments.
        for i in 0..<7 {
            let center=CGFloat(i*62-180)
            let span=CGFloat(13+i*11%21)
            let top=CGFloat(121+i*59%88)
            let cut=span*0.42
            poly(void.opacity(0.59),center-span,top+cut,center,top,
                 center+span,top+cut,center+span,h,center-span,h)
            poly(void.opacity(0.43),center,top,center+span,top+cut,center+span,h,center,h)
            line(light.rim.opacity(0.26),0.7,center-span,top+cut,center,top)
            let beacon=0.51+sin(time*1.6+Double(i))*0.23
            dot(light.rim.opacity(beacon),center+5,top+11,1.3,1.3)
        }

        var dust=Path()
        for i in 0..<27 {
            let f=Double(i)
            let phase=f*0.38197-time*(0.012+Double(i%4)*0.005)
            let z=phase-floor(phase)
            let px=CGFloat(i*113%435-217)+CGFloat(sin(time*0.46+f))*8
            let py=CGFloat(z*477-232)
            let r=CGFloat(0.7+Double(i%5)*0.21)*u*CGFloat(sin(z*Double.pi))
            dust.addEllipse(in:CGRect(origin:at(px,py),size:CGSize(width:r,height:r)))
        }
        ctx.fill(dust,with:.color(light.rim.opacity(0.43)))
        vaultCatwalk(w,h,time,power,light)
    }

    private func vaultWall(_ side:CGFloat,_ light:ShaftLight,_ h:CGFloat,_ w:CGFloat,
                           _ time:Double,_ power:Double) {
        let steel=ink(0x111016)
        let shade=ink(0x09090d)
        let depth=w-173
        let far=side*depth
        let lower:CGFloat=side<0 ? 93:36
        let upper:CGFloat=side<0 ? -127:-185
        // Hanging elevator core, its inner corner catching the furnace.
        let back=side * -29
        poly(steel.opacity(0.5),back,-h,far,-h,far,upper,0,upper,back,upper-12)
        line(light.rim.opacity(0.18),0.8,back,-h,back,upper-12)
        for k in 0..<3 {
            let p=side*CGFloat(k*6-15)
            line(steel.opacity(0.76),k==1 ? 1.6:0.66,p,upper-9,p,lower+52)
            let stop=CGFloat(k*13)-32
            line(steel,2.4,p,stop,p,stop+6)
        }
        poly(steel,0,-h,far,-h,far,upper+42,side*16,upper+42,0,upper+35)
        poly(shade,side*16,-h,far,-h,far,upper+42,side*16,upper+42)
        poly(light.rim.opacity(0.11),0,upper+35,side*16,upper+42,side*16,upper+37,0,upper+30)
        line(light.rim.opacity(0.26),0.85,0,upper-103,0,upper+35)
        line(light.furnace,1.3,side*5,upper-30,side*5,upper+23)
        line(light.rim,1.2,side*5,upper+17,side*5,upper+23)
        let ping=0.22+0.12*sin(time*1.4+Double(side))+0.27*power
        dot(light.rim.opacity(ping),side*5,upper+21,4,8)

        let near=side * -9
        poly(steel,near,lower+9,side*12,lower,far,lower,far,h,near,h)
        poly(shade,side*12,lower,far,lower,far,h,side*12,h)
        line(light.rim.opacity(0.50),1,near,lower+9,side*12,lower)
        line(light.rim.opacity(0.23),0.9,near,lower+9,near,h)
        for i in 0..<4 {
            let lampY=lower+CGFloat(21+5*i)
            line(light.rim.opacity(0.62),1.1,side*5,lampY,side*5,lampY+2)
        }
        // Lateral outriggers visible when the device is opened or rotated.
        if depth>40 {
            let end=side*30
            for i in 0..<5 {
                let t=CGFloat(i*68-150)
                let offset=(depth-30)*0.20
                poly(shade,end,t,far,t-offset,far,t+14-offset,end,t+7)
                line(light.rim.opacity(0.28),0.8,end,t,far,t-offset)
                line(steel,2,end,t,end,t+68)
            }
        }
    }

    private func vaultCatwalk(_ w:CGFloat,_ h:CGFloat,_ time:Double,_ power:Double,
                              _ light:ShaftLight) {
        let metal=ink(0x1e1d21), edge=ink(0x77736a), shadow=ink(0x090a0d)
        let lip:CGFloat = -108
        poly(shadow,-w,210,lip,210,lip,226,-163,262,-163,h,-w,h)
        poly(metal,-w,211,lip,211,lip,221,-w,221)
        poly(edge,-w,208,lip-9,208,lip,211,-w,211)
        line(ink(0xffecd4,0.75),0.94,-167,209,lip-8,209)
        line(shadow,2,-w,214,lip-4,214)
        for i in 0..<5 {
            let p=lip-CGFloat(6+i*6)
            line(light.rim.opacity(0.68),2.3,p,216,p-2,219)
        }
        line(metal,2,-159,248,lip-14,223)
        line(metal,1.5,-153,200,-w,200)
        line(edge,0.7,-153,199,-w,199)
        for i in 0..<4 {
            let p=CGFloat(-153-i*12)
            line(metal,1.9,p,199,p,212)
        }
        line(metal,2,lip-5,198,lip-5,211)
        dot(light.rim,lip-5,198,2.4,2.4)
        dot(light.rim.opacity(0.19),lip-5,198,7,7)
        dot(shadow.opacity(0.76),-135,210,16,2)
        // A twenty-point silhouette. Preserve the robot's amber slit,
        // shoulder plates and moving head at observation-deck distance.
        let shell=ink(0xc5c5b7)
        let signal=power>0.67 ? ice:warm
        let lift=CGFloat(sin(time*2.35))*0.33
        for side:CGFloat in [-1,1] {
            let x:CGFloat = -135+2.7*side
            line(shadow,4,x,208,x,199+lift)
            line(edge,2,x,206,x,203)
            line(metal,3,x+3*side,201+lift,x+2*side,195+lift)
            plate(shell,x+2*side,195+lift,2.8,3,0.6)
            line(shadow,3,x-1,208,x+2,208)
        }
        plate(metal,-135,197+lift,8,9,1.3)
        plate(shell,-134,196+lift,5,6,0.7)
        let look=CGFloat(sin(time*0.88))*0.84
        plate(shadow,-134+look,190+lift,8,6,1)
        plate(shell,-134+look,188+lift,7,2.1,0.5)
        line(signal,1.4,-134+look,190+lift,-130+look,190+lift)
    }
}
