// SPDX-License-Identifier: MIT
// Original parametric surfaces. Mobius convention: one half twist, reversed seam.
// https://mathworld.wolfram.com/MoebiusStrip.html (mathematical definition only).
#ifndef MT_MORPH_GEOMETRY_H
#define MT_MORPH_GEOMETRY_H
#include <math.h>
#define MF_PI 3.14159265358979323846

typedef struct { double x,y,z; } MFV;
typedef struct { MFV p,u,v; } MFFrame;
static inline MFV mf_v(double x,double y,double z) { return (MFV){x,y,z}; }
static inline MFV mf_add(MFV a,MFV b) {return mf_v(a.x+b.x,a.y+b.y,a.z+b.z);}
static inline MFV mf_scale(MFV a,double s) {return mf_v(a.x*s,a.y*s,a.z*s);}
static inline double mf_dot(MFV a,MFV b) {return a.x*b.x+a.y*b.y+a.z*b.z;}
static inline MFV mf_cross(MFV a,MFV b) {return mf_v(a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x);}
static inline double mf_clamp(double x,double a,double b) {return fmin(b,fmax(a,x));}
static inline MFV mf_unit(MFV a) {double n=sqrt(mf_dot(a,a));return n>1e-9?mf_scale(a,1/n):mf_v(1,0,0);}
static inline MFV mf_mix(MFV a,MFV b,double t) {return mf_add(mf_scale(a,1-t),mf_scale(b,t));}
static inline double mf_ease(double t) {t=mf_clamp(t,0,1);return t*t*(3-2*t);}
static inline MFV mf_rotate(MFV a,double yaw,double pitch) {
    double x=cos(yaw)*a.x+sin(yaw)*a.z,z=-sin(yaw)*a.x+cos(yaw)*a.z;
    return mf_v(x,cos(pitch)*a.y-sin(pitch)*z,sin(pitch)*a.y+cos(pitch)*z);
}
// Sphere: u is longitude in turns, v is colatitude in [0,1].
// Mobius: u is a turn, v is across the ribbon in [-1,1]. Wave/Fold: both [-1,1].
static inline MFV mf_surface(int mode,double u,double v,double time,double amount,MFV touch) {
    double a=2*MF_PI*u;
    if (mode==0) {double b=MF_PI*v;return mf_v(sin(b)*cos(a),-cos(b),sin(b)*sin(a));}
    if (mode==1) {double w=.34*v,r=.88+w*cos(a*.5);return mf_v(r*cos(a),r*sin(a),w*sin(a*.5));}
    if (mode==2) {
        double dx=u-touch.x,dy=v-touch.y,d=sqrt(dx*dx+dy*dy);
        double z=amount*(.16*sin(3.8*u+time*1.5)+.12*cos(4*v-time*1.2)-.62*touch.z*exp(-3*d*d));
        return mf_v(u*1.12,v*1.42,z);
    }
    double q=(u+1)*2,j=fmin(3,floor(q)),f=q-j,angle=mf_clamp(amount,.1,1.25)*1.03;
    double length=.56,dx=length*cos(angle),dz=length*sin(angle);
    return mf_v((q-2)*dx,v*1.50,((int)j%2?1-f:f)*dz-dz*.5);
}
static inline MFFrame mf_frame(int mode,double u,double v,double time,double amount,MFV touch) {
    double e=1e-5;MFV p=mf_surface(mode,u,v,time,amount,touch);
    MFV du=mf_add(mf_surface(mode,u+e,v,time,amount,touch),mf_scale(mf_surface(mode,u-e,v,time,amount,touch),-1));
    MFV dv=mf_add(mf_surface(mode,u,v+e,time,amount,touch),mf_scale(mf_surface(mode,u,v-e,time,amount,touch),-1));
    MFV x=mf_unit(du);if (mode==0) x=mf_scale(x,-1);
    MFV y=mf_unit(mf_add(dv,mf_scale(x,-mf_dot(dv,x))));
    return (MFFrame){p,x,y};
}
static inline MFFrame mf_frame_mix(MFFrame a,MFFrame b,double t) {
    return (MFFrame){mf_mix(a.p,b.p,t),mf_mix(a.u,b.u,t),mf_mix(a.v,b.v,t)};
}
static inline MFFrame mf_frame_rotate(MFFrame a,double yaw,double pitch) {
    return (MFFrame){mf_rotate(a.p,yaw,pitch),mf_rotate(a.u,yaw,pitch),mf_rotate(a.v,yaw,pitch)};
}
static inline MFFrame mf_frame_stretch(MFFrame a,double x,double z) {
    a.p.x*=x;a.p.z*=z;a.u.x*=x;a.u.z*=z;a.v.x*=x;a.v.z*=z;
    a.u=mf_unit(a.u);a.v=mf_unit(mf_add(a.v,mf_scale(a.u,-mf_dot(a.u,a.v))));return a;
}
#endif
