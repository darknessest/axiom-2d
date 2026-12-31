import SwiftUI
import Foundation

extension Painter {
    func hammer(_ angle:Double,_ speed:Double,_ energy:Double,
                _ left:Double,_ right:Double,_ time:Double,_ sealed:Bool) {
        let s=CGFloat(sin(angle)), c=CGFloat(cos(angle))
        let heat=clamp01(energy)
        let glow=ink(0xff6a21)
        hammerBearing()
        glassSeal(-1,left,time)
        glassSeal(1,right,time)

        // The same driven field that pumps the arm reinforces the panes.
        if sealed {
            for side:CGFloat in [-1,1] where (side<0 ? left:right)<0 {
                let x=side*156
                line(ice.opacity(0.67),3,x,-51,x,86)
                for k in 0..<12 {
                    let y=CGFloat(k*11-49)
                    line(ice,1.5,x,y+7,x+side*17,y)
                }
                let scan=CGFloat((time*1.8).truncatingRemainder(dividingBy:1))
                self.glow(ice,x+8*side,scan*128-49,31,56)
            }
        }

        // Trace just the leading mass's swept arc. Rapid reversal shortens it.
        let trail=clamp01(abs(speed)*0.43)*heat
        if trail>0.02 {
            for j in 0..<3 {
                let r=CGFloat(167+j*10)
                var arc=Path()
                for k in 0...8 {
                    let a=angle-speed*Double(k)*0.022
                    let p=at(CGFloat(sin(a))*r,CGFloat(cos(a))*r-128)
                    if k==0 { arc.move(to:p) } else { arc.addLine(to:p) }
                }
                ctx.stroke(arc,with:.color(glow.opacity(trail*0.26)),lineWidth:u*(j==1 ? 8:1))
            }
        }

        // Orthogonal basis along and across the rigid arm. The two drawbars
        // narrow at the head. They and the counterweight share one rotation.
        func rod(_ color:Color,_ width:CGFloat,_ a:CGFloat,_ b:CGFloat,_ d:CGFloat,_ e:CGFloat) {
            line(color,width,c*a+s*b,c*b-s*a-128,c*d+s*e,c*e-s*d-128)
        }
        let shadow=ink(0x101114), steel=ink(0x55575a), light=ink(0xe4ddca)
        rod(shadow,14,0,-44,0,45)
        rod(shadow,32,0,-49,0,-30)
        rod(steel,30,0,-48,0,-35)
        rod(light,30,0,-48,0,-46)
        rod(shadow,23,0,-44,0,-40)
        rod(shadow,8,0,32,0,159)
        rod(steel,4,0,42,0,154)
        for side:CGFloat in [-1,1] {
            rod(shadow,4,side*12,12,side*6,154)
            rod(side<0 ? light:ink(0xad7060),1.2,side*12-1,12,side*6-1,154)
        }
        rod(shadow,19,0,30,0,59)
        rod(steel,16,0,32,0,56)
        rod(light,2,-6,32,-6,56)
        rod(shadow,7,0,32,0,56)
        rod(ink(0xc03c19),3,0,35,0,52)
        rod(shadow,16,0,129,0,157)
        rod(steel,13,0,132,0,154)
        for k:CGFloat in [64,119,136,146] {
            let w:CGFloat=k<100 ? 24:18
            rod(shadow,w,0,k-2,0,k+3)
            rod(ink(0xa6a198),w,0,k-2,0,k)
        }
        if heat>0 {
            rod(glow.opacity(heat),2,0,56,0,136)
            let t=CGFloat((time*1.6).truncatingRemainder(dividingBy:1))
            rod(paper.opacity(heat),1.5,0,56+67*t,0,68+67*t)
        }

        dot(shadow,0,-127,50,50)
        hammerSteel(0,-128,44)
        dot(shadow,0,-128,35,35)
        dot(steel,0,-128,28,28)
        dot(shadow,0,-128,23,23)
        dot(ink(0xff5d2f,0.42+0.58*heat),0,-128,15,15)
        dot(shadow,0,-128,11,11)
        dot(light,0,-128,6,6)
        rod(paper,2,0,14,0,21)
        let x=177*s, y=177*c-128
        hammerHead(x,y,angle,heat)
    }

    // Broad bands of light reflected in the turned steel rims.
    private func hammerSteel(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat) {
        let box=CGRect(x:at(x-w/2,y-w/2).x,y:at(x-w/2,y-w/2).y,width:w*u,height:w*u)
        let bands=Gradient(colors:[ink(0xfbedd5),ink(0x797875),ink(0x383c3e),ink(0x969187),ink(0x443936)])
        ctx.fill(Path(ellipseIn:box),with:.linearGradient(bands,
            startPoint:at(x-w*0.27,y-w*0.4),endPoint:at(x+w*0.32,y+w*0.45)))
    }

    private func hammerBearing() {
        let dark=ink(0x0d0e11), edge=ink(0xaaa79a), red=ink(0xf86835)
        for side:CGFloat in [-1,1] {
            for p:CGFloat in [26,54] {
                let base=p*side, peak=(p-14)*side*6
                line(dark,4.2,base,-150,peak,-560)
                line(edge.opacity(0.7),0.85,base-1.6,-150,peak-1.6,-560)
            }
            plate(dark,side*41,-157,42,17,3)
            line(edge,1,side*22,-165,side*60,-165)
            line(ink(0x655f59),8,side*54,-159,side*23,-123)
            line(dark,5,side*54,-157,side*23,-121)
            for k:CGFloat in [0,1,2] {
                let a=side*(30+8*k)
                line(red,3,a,-162,a+side*5,-155)
            }
        }
        plate(dark,0,-143,60,55,9)
        plate(ink(0x585559),0,-146,53,45,7)
        plate(dark,0,-142,47,44,5)
        // The last two red teeth line up with the two destructive stops.
        for i in -6...6 {
            let a=CGFloat(i)*0.145
            let stop=abs(i)==6
            let r:CGFloat=stop || i==0 ? 53:49
            line(stop ? red:ink(0xf4dac4,0.62),stop ? 2:1,44*sin(a),44*cos(a)-128,
                 r*sin(a),r*cos(a)-128)
        }
    }

    private func hammerHead(_ a:CGFloat,_ b:CGFloat,_ angle:Double,_ heat:Double) {
        let black=ink(0x0a0b0d), flame=ink(0xff6321)
        dot(ink(0x240d09,0.45),a+1,b+3,50,50)
        dot(black,a,b,49,49)
        hammerSteel(a,b,46)
        dot(ink(0x28282a),a,b+0.4,39,39)
        for k in 0..<8 {
            let t=CGFloat(Double(k)*Double.pi/4-angle)
            let x=a+21*cos(t), y=b+21*sin(t)
            dot(black,x,y,2.7,2.7)
            dot(ink(0xdac6ae),x-0.18,y-0.35,1.4,1.4)
        }
        dot(black,a,b,35,35)
        dot(flame,a,b,31,31)
        dot(black,a,b,27,27)
        hammerSteel(a,b,23)
        dot(black,a,b,18,18)
        dot(flame,a,b,14,14)
        dot(ink(0xffd473),a,b,10,10)
        dot(paper,a,b,6,6)
        let radius=CGFloat(44+48*heat)
        glow(flame.opacity(0.46+0.54*heat),a,b,radius,radius)
        if heat>0 {
            dot(paper.opacity(heat*0.8),a,b,13,13)
            line(paper.opacity(heat*0.43),0.8,a-radius*0.55,b,a+radius*0.55,b)
        }
    }

    private func glassSeal(_ side:CGFloat,_ age:Double,_ time:Double) {
        let cyan=ink(0x74f4ff), glass=ink(0x315563), edge=ink(0xd6ffff)
        let dark=ink(0x111215)
        let inner=side*159, outer=side*177
        for y:CGFloat in [-63,98] {
            // Fixed clamps remain bolted to the wall after the release.
            let grip:CGFloat=y<0 ? 1:-1
            plate(dark,side*217,y,116,22,4)
            plate(ink(0x505054),side*189,y-3,58,14,2)
            line(ink(0xb9a797),1,side*164,y-10,side*218,y-10)
            plate(dark,side*169,y+5*grip,31,13,3)
            line(ink(0x8c8580),2,side*155,y+9*grip,side*181,y+9*grip)
            dot(ink(0xb6b8af),side*161,y+4*grip,3,3)
            line(age<0 ? cyan:ink(0xfa441c),2,side*170,y+4*grip,side*180,y+4*grip)
            if age>=0 {
                let t=y+10*grip
                poly(glass,inner,t,inner,t+14*grip,side*165,t+4*grip,side*173,t+9*grip,outer,t)
                line(cyan,1.3,inner,t,inner,t+14*grip)
            }
        }
        if age<0 {
            poly(ink(0x1d3946,0.94),inner,-52,outer,-52,outer,87,inner,87)
            line(ink(0x76cdd4,0.60),4,side*163,-52,side*163,87)
            line(ink(0x6da7bb),1,outer,-52,outer,87)
            for y:CGFloat in [-38,7,52] {
                poly(ink(0x81d3df,0.26),inner,y,outer,y-12,outer,y+1,inner,y+13)
                line(edge.opacity(0.5),0.8,inner,y+17,outer,y+5)
            }
            let pulse=0.76+0.22*sin(time*3)
            glow(cyan.opacity(pulse),inner,15,29,150)
            line(cyan,3,inner,-53,inner,88)
            line(edge,1,inner-side,-53,inner-side,88)
            // Laminated break plane precisely level with the striker.
            line(dark,2,inner,-14,outer,-14)
            line(edge,1,inner,-15,side*170,-15)
        } else if age<1.20 {
            glassBurst(side,age)
        }
    }

    private func glassBurst(_ side:CGFloat,_ age:Double) {
        let cyan=ink(0x8af5ff)
        let t=CGFloat(age)
        if age<0.24 {
            let f=1-age/0.24
            glow(cyan.opacity(f),side*159,-14,160,222)
            dot(paper.opacity(0.8*f*f),side*159,-14,50,62)
        }
        // Split each lamination diagonally into a pair of triangles. Velocity
        // is largest near the head. All pieces share the same acceleration.
        for i in 0..<18 {
            let k=CGFloat(i), r=CGFloat(i/2)
            let yy=r*13-41
            let impulse=max(0,1-abs(yy+14)/102)
            let vx=(sin(k*71+2)*99+24*impulse)*side
            let vy=cos(k*91+5)*87-139*impulse
            let xx=side*168+vx*t
            let y=yy+vy*t+327*t*t
            if y>215 { continue }
            let sign:CGFloat=i%2==0 ? 1:-1
            let theta=(k-7)*1.57*t*sign
            let s=sin(theta)*sign, c=cos(theta)*sign
            let a=side*9*c, b=side*9*s, d=6.5*s, e=6.5*c
            let opacity=1-eased((age-0.60)/0.55)
            let tint=i%2==0 ? 0x5dc2cc:0x335463
            poly(ink(tint,opacity),xx-a+d,y-b-e,xx+a+d,y+b-e,xx-a-d,y-b+e)
            line(cyan.opacity(opacity),1.2,xx-a+d,y-b-e,xx-a-d,y-b+e)
        }
        if age<0.58 {
            let fade=1-eased(age/0.58)
            for i in 0..<13 {
                let a=CGFloat(i)*2.399
                let l=CGFloat(i%4+3)*54
                let vx=cos(a)*l, vy=sin(a)*l-93
                let px=side*159+vx*t, py=vy*t+280*t*t-14
                line(ink(i%2==0 ? 0xffc679:0xf9fcff,fade),1,px,py,px-vx*0.026,py-(vy+560*t)*0.026)
            }
        }
    }
}
