using System;
using V = System.Numerics.Vector2;

namespace Wisteria {
// Simulation time controls the pose. Neither the editor frame rate nor dropped
// draw calls can move the contact marker or advance a pose during hit stop.
public struct Motion {
    public string sheet;
    public int row;
    public float phase,lift,opacity;
    public V position;
    public bool mirror;
    public int Cell => row*4+Math.Min(3,(int)(phase*4));
    static float Clamp(float t) => Math.Min(1,Math.Max(0,t));
    static float Smooth(float t){t=Clamp(t);return t*t*(3-2*t);}
    public static string Direction(V v,out bool mirrored) {
        int octant=((int)Math.Round(Math.Atan2(v.Y,v.X)*4/Math.PI)+8)%8;
        mirrored=octant>=3 && octant<=5;
        switch(octant){
            case 1:case 3:return "Northeast";
            case 2:return "North";
            case 5:case 7:return "Southeast";
            case 6:return "South";
            default:return "East";
        }
    }
    public static Motion Read(Actor a) {
        bool fox=a.role==Role.Fox,hero=a.role==Role.Knight,bee=a.role==Role.Bee,down=a.pose==Pose.Fall;
        bool flip=a.heading.X<0;
        string sheet=hero?Direction(a.heading,out flip):fox?"Kitsune":bee?"Bloom":"Gilded";
        if(a.Enemy)flip=!flip;
        float t=a.clock;
        int row=0;float phase=(t*(bee?4:1.3f))%1;
        float lift=bee?.61f+.076f*(float)Math.Sin(t*10):0;
        V pos=a.pos;
        if(a.pose==Pose.Walk||a.pose==Pose.Run){
            row=a.pose==Pose.Run?2:1;
            phase=(t*(bee?5:2.65f))%1;
            if(a.role==Role.Toad)lift=(float)Math.Sin(phase*Math.PI)*.34f;
        } else if(a.pose==Pose.Attack||a.pose==Pose.Cast) {
            row=fox?3:a.pose==Pose.Cast?3:2;
            float ratio=t/Battle.Duration(a);
            float key=a.skill==2?.63f:.43f;
            phase=ratio<key?.5f*ratio/key:.5f+.5f*(ratio-key)/(1-key);
            if(fox)phase*=.5f;
            pos+=a.heading*((float)Math.Sin(ratio*Math.PI)*.13f);
        } else if(down||a.pose==Pose.Hurt){
            if(hero){sheet="Fall";row=Math.Abs(a.heading.Y)>.7f?(a.heading.Y>0?2:0):1;}
            else row=3;
            phase=down?Clamp(t/.57f):Math.Min(.47f,t*2);
            if(fox)phase=.5f+.5f*phase;
            pos-=a.pushed*(1-Smooth(t/.12f));
            if(down)lift=lift*(1-Smooth(t/.42f))+.25f*(float)Math.Sin(Math.PI*Clamp(t/.49f));
        }
        return new Motion{sheet=sheet,row=row,phase=Math.Min(.998f,phase),lift=lift,position=pos,
            opacity=down&&a.Enemy?1-Smooth((t-.74f)/.34f):1,mirror=flip};
    }
}
}
