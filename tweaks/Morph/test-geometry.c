// SPDX-License-Identifier: MIT
// Independent geometric invariants, including the non-orientable ribbon seam.
#include "MorphGeometry.h"
#include "Configuration.h"
#include <assert.h>
#include <stdio.h>
static double distance(MFV a,MFV b) {MFV d=mf_add(a,mf_scale(b,-1));return sqrt(mf_dot(d,d));}
int main(void) {
    for (unsigned mode=0;mode<4;mode++) {
        uint64_t state=mf_config_pack(mode,100,90,0,1);
        assert(mf_config_valid(state));assert((state&3)==mode);
        assert(!mf_config_valid(state^UINT64_C(0x100000000)));
    }
    assert(!mf_config_valid(0));

    MFV touch=mf_v(.3,-.2,0);
    for (int j=0;j<=100;j++) {
        double v=-1+j*.02;
        assert(distance(mf_surface(1,0,v,0,1,touch),mf_surface(1,1,-v,0,1,touch))<1e-10);
        assert(distance(mf_surface(1,.27,v,0,1,touch),mf_surface(1,2.27,v,0,1,touch))<1e-10);
    }
    for (int m=0;m<4;m++) for (int j=1;j<100;j++) for (int k=1;k<40;k++) {
        double u=m<2?j/100.0:2*j/100.0-1,v=m==0?k/40.0:2*k/40.0-1;
        MFFrame f=mf_frame(m,u,v,1.7,1.2,touch);
        assert(isfinite(f.p.x+f.p.y+f.p.z));
        assert(fabs(mf_dot(f.u,f.u)-1)<1e-8 && fabs(mf_dot(f.v,f.v)-1)<1e-8);
        assert(fabs(mf_dot(f.u,f.v))<1e-8);
        MFFrame stretched=mf_frame_stretch(f,2.2,m==3?2.2:1);
        assert(fabs(mf_dot(stretched.u,stretched.u)-1)<1e-8 && fabs(mf_dot(stretched.v,stretched.v)-1)<1e-8);
        assert(fabs(mf_dot(stretched.u,stretched.v))<1e-8);
        MFFrame r=mf_frame_rotate(f,.7,-.4);
        assert(fabs(mf_dot(r.p,r.p)-mf_dot(f.p,f.p))<1e-8);
        assert(5-r.p.z>2); // perspective denominator stays safely in front of camera
        MFFrame a=mf_frame_mix(f,r,0),b=mf_frame_mix(f,r,1);
        assert(distance(a.p,f.p)==0 && distance(b.p,r.p)==0);
    }
    MFFrame front=mf_frame(0,.25,.5,0,1,touch);
    assert(front.u.x>.99 && front.v.y>.99); // front-facing icons must be readable
    for (int j=1;j<4;j++) {
        double u=j*.5-1;
        assert(distance(mf_surface(3,u-1e-8,.4,0,1,touch),mf_surface(3,u+1e-8,.4,0,1,touch))<1e-6);
    }
    puts("PASS: Mobius reversed seam and double cover; 15,444 orthonormal frames, rotation and camera bounds; sphere readability; fold continuity");
}
