using System;
using System.Collections.Generic;
using V = System.Numerics.Vector2;

namespace Wisteria {
public enum Role { Knight, Fox, Toad, Bee }
public enum Pose { Idle, Walk, Run, Attack, Cast, Hurt, Fall }
public enum Flash { Cut, Arc, Flame, Mark, Impact, Bite, Bolt, Heal }
public sealed class Actor {
    public Role role;
    public Pose pose;
    public V pos, aim, pushed, heading = -V.UnitY, home;
    public int life, capacity, skill;
    public float clock, cooldown, flash;
    public bool struck;
    public bool Enemy => role==Role.Bee || role==Role.Toad;
    public bool Busy => pose>=Pose.Attack;
    public void State(Pose p) { if(p==pose)return; pose=p; clock=0; }
}
public sealed class Signal {
    public V pos, dir;
    public Flash type;
    public float age, lifetime;
    public int amount;
}
public sealed class Field {
    public struct Obstacle { public V center; public float radius; }
    public List<Obstacle> props=new List<Obstacle>();
    public static float Floor(V p) {
        if(p.Y>3.16f && p.Y<7.22f && Math.Abs(p.X-3.82f)<1.46f)
            return .1f+.42f*(float)Math.Sin(Math.PI*Math.Min(1,Math.Max(0,(p.Y-3.3f)/3.78f)));
        float path=3*(float)Math.Tanh(p.Y*.31)+.31f*p.Y-.31f;
        if(p.Y>7.15f && Math.Abs(p.X-3.82f)<2.4f)return .24f;
        return Math.Abs(p.X-path)<1.31f && p.Y<3.74f ? .097f:.014f;
    }
    public bool Free(V p,bool fly=false) {
        if(Math.Abs(p.X)>7.88f || p.Y< -5.7f || p.Y>8.7f)return false;
        if(fly)return true;
        if(p.Y>3.55f && p.Y<6.85f && Math.Abs(p.X-3.82f)>1.01f)return false;
        foreach(var tree in props) if(V.DistanceSquared(tree.center,p)<tree.radius*tree.radius)return false;
        return true;
    }
    public void Move(Actor a,V displacement) {
        bool fly=a.role==Role.Bee;
        if(Free(a.pos+displacement,fly)){a.pos+=displacement;return;}
        V dx=new V(displacement.X,0),dy=new V(0,displacement.Y);
        if(Free(a.pos+dx,fly))a.pos+=dx;
        if(Free(a.pos+dy,fly))a.pos+=dy;
    }
    public V Guide(Actor actor,V goal) {
        V p=actor.pos;
        if(actor.role==Role.Bee)return goal-p;
        // The bridge is the only connection between the two banks.
        if((p.Y<6.85f && goal.Y>3.55f && goal.Y>p.Y) ||
           (p.Y>3.55f && goal.Y<6.85f && goal.Y<p.Y)) {
            bool north=goal.Y>p.Y;
            if(Math.Abs(p.X-3.82f)>.9f) goal=new V(3.82f,north?3.14f:7.12f);
            else goal=new V(3.82f,north?7.13f:3.12f);
        }
        V d=Battle.Unit(goal-p);
        if(Free(p+d*.28f))return d;
        for(int i=1;i<=5;i++) {
            float x=(float)Math.Cos(i*.44), y=(float)Math.Sin(i*.44);
            V left=d*x+new V(-d.Y,d.X)*y;
            V right=d*x-new V(-d.Y,d.X)*y;
            if(Free(p+left*.3f))return left;
            if(Free(p+right*.3f))return right;
        }
        return d;
    }
}
public sealed class Battle {
    // One metre equals 100 ground-plane units before the V5 camera projection.
    public static readonly float[] Cool={.48f,2.6f,4.2f,5f},Contact={.1978f,.3096f,.4536f};
    public static readonly float[] Range={1.62f,3.1f,1.9f};
    public static readonly int[] Damage={48,104,120},Cost={0,18,30};
    static readonly float[] Speed={2.85f,3.18f,.87f,1.18f},Cadence={0,1.1f,2.15f,2.9f};
    public readonly float[] wait=new float[4];
    public readonly List<Actor> actors=new List<Actor>();
    public readonly List<Signal> fx=new List<Signal>();
    public readonly Field field;
    public readonly Actor hero,fox;
    public float mp=100,freeze,shake,time;
    float quiet;
    public int potions=4,wave;
    public Battle(Field map,bool populate=true) {
        field=map;
        hero=Spawn(Role.Knight,0,0);
        fox=Spawn(Role.Fox,-1.22f,-.57f);
        if(populate)Wave();
    }
    public Actor Spawn(Role k,float x,float z) {
        int health=k==Role.Knight?360:k==Role.Fox?155:k==Role.Toad?145:95;
        var a=new Actor{role=k,pos=new V(x,z),life=health,capacity=health};
        a.home=a.pos;actors.Add(a);return a;
    }
    void Wave() {
        wave++;
        Spawn(Role.Toad,2.07f,-.11f);Spawn(Role.Toad,.91f,-2.67f);
        Spawn(Role.Bee,1.27f,2.12f);Spawn(Role.Bee,-2.96f,1.52f);Spawn(Role.Toad,4.56f,1.46f);
    }
    public static V Unit(V a) => a.LengthSquared()<.000001f?V.Zero:V.Normalize(a);
    void Emit(Flash type,V p,V d,float seconds,int amount=0) {
        fx.Add(new Signal{type=type,pos=p,dir=d,lifetime=seconds,amount=amount});
    }
    public bool Use(int n,V at) {
        if(n<0 || n>3 || hero.life<=0 || wait[n]>0)return false;
        if(n==3) {
            if(potions==0 || hero.life==hero.capacity)return false;
            potions--;hero.life=Math.Min(hero.capacity,hero.life+140);
            wait[n]=Cool[n];Emit(Flash.Heal,hero.pos,V.UnitY,.65f);return true;
        }
        if(hero.Busy || mp<Cost[n])return false;
        mp-=Cost[n];wait[n]=Cool[n];Start(hero,at,n);
        return true;
    }
    void Start(Actor a,V at,int i) {
        a.heading=Unit(at-a.pos);
        if(a.heading==V.Zero)a.heading=V.UnitX;
        a.aim=at;a.skill=i;a.struck=false;
        a.State(i==0?Pose.Attack:Pose.Cast);
        if(a==hero && i==2)Emit(Flash.Mark,at,V.UnitX,Contact[2]+.45f);
    }
    public static float Duration(Actor a) {
        if(a.role==Role.Knight)return a.skill==0?.46f:.72f;
        return a.role==Role.Fox?.56f:a.role==Role.Toad?.84f:.8f;
    }
    void Hurt(Actor a,int n,V from) {
        if(a.life<=0)return;
        a.life=Math.Max(0,a.life-n);a.flash=.14f;
        V dir=Unit(a.pos-from),before=a.pos;
        Emit(Flash.Impact,a.pos,dir,.79f,n);
        field.Move(a,dir*.19f); a.pushed=a.pos-before;
        if(a.life==0)a.State(Pose.Fall);
        else if(a!=hero || (a.pose!=Pose.Attack && a.pose!=Pose.Cast)){a.State(Pose.Hurt);a.clock=0;}
        if(a.Enemy){freeze=.052f;shake=Math.Max(.04f,shake);}
    }
    void Strike(Actor a) {
        if(a==hero) {
            int i=a.skill;
            V p=i==2?a.aim:a.pos;
            Emit((Flash)i,p,a.heading,i==0?.32f:i==1?.60f:.96f);
            shake=i==0?.02f:i==1?.06f:.08f;
            foreach(var b in actors) {
                if(!b.Enemy || b.life<=0)continue;
                V delta=b.pos-p;
                float dist=delta.Length();
                if(dist<=Range[i] && (i==2 || dist<.48f || V.Dot(Unit(delta),a.heading)>.04f))
                    Hurt(b,Damage[i],p);
            }
        } else if(a.role==Role.Bee)Emit(Flash.Bolt,a.pos,a.aim-a.pos,.65f);
        else {
            field.Move(a,a.heading*.24f);
            Emit(Flash.Bite,a.pos,a.heading,.34f);
            foreach(var b in actors)if(a.Enemy!=b.Enemy && V.Distance(a.pos,b.pos)<1.34f &&
                V.Dot(a.heading,Unit(b.pos-a.pos))>-.25f) Hurt(b,a==fox?28:21,a.pos);
        }
    }
    public void TickActor(Actor a,float dt,V input) {
        a.clock+=dt; a.cooldown-=dt; a.flash-=dt;
        if(a.pose==Pose.Fall)return;
        if(a.pose==Pose.Hurt){if(a.clock>.24f)a.State(Pose.Idle);return;}
        if(a.Busy) {
            float contact=a==hero?Contact[a.skill]:Duration(a)*.43f;
            if(!a.struck && a.clock>=contact){a.struck=true;Strike(a);}
            if(a.clock>=Duration(a))a.State(Pose.Idle);
            return;
        }
        V d=input;
        if(a!=hero) {
            d=V.Zero;Actor target=hero;float distance=V.Distance(a.pos,hero.pos);
            if(a==fox) {
                distance=3.7f;
                foreach(var b in actors) {
                    if(!b.Enemy || b.life<=0 || V.Distance(hero.pos,b.pos)>4.3f)continue;
                    float sep=V.Distance(a.pos,b.pos);
                    if(sep<distance){distance=sep;target=b;}
                }
            } else if(fox.life>0 && V.Distance(a.pos,fox.pos)<distance*.78f) {
                target=fox;distance=V.Distance(a.pos,fox.pos);
            }
            if(a==fox && target==hero) {
                V home=hero.pos+new V(-.89f,-.55f);
                if(!field.Free(home))home=hero.pos;
                if(V.Distance(a.pos,home)>.26f)d=field.Guide(a,home);
            } else if(target.life>0 && distance<6.30f) {
                float reach=a==fox?1.07f:a.role==Role.Bee?3.32f:1.05f;
                if(distance<reach) {
                    if(a.cooldown<=0){Start(a,target.pos,0);a.cooldown=Cadence[(int)a.role];return;}
                    if(a.role==Role.Bee && distance<1.8f)d=a.pos-target.pos;
                } else d=field.Guide(a,target.pos);
            } else if(a.role==Role.Toad) {
                V patrol=a.home+new V((float)Math.Cos(time*.54),.63f*(float)Math.Sin(time*.54));
                if(V.Distance(a.pos,patrol)>.2f)d=field.Guide(a,patrol);
            }
            foreach(var b in actors)if(b!=a && b.life>0 && V.Distance(b.pos,a.pos)<.79f)
                field.Move(a,Unit(a.pos-b.pos)*.85f*dt);
        }
        if(d==V.Zero){a.State(Pose.Idle);return;}
        a.State(a==fox && V.Distance(a.pos,hero.pos)>1.65f?Pose.Run:Pose.Walk);
        a.heading=Unit(d);
        field.Move(a,a.heading*(dt*Speed[(int)a.role]));
    }
    public void Step(float dt,V input) {
        shake=Math.Max(0,shake-.35f*dt);freeze-=dt;
        if(freeze>0)return;
        time+=dt;
        for(int i=0;i<4;i++)wait[i]=Math.Max(0,wait[i]-dt);
        mp=Math.Min(100,mp+dt*6);
        int count=fx.Count;
        foreach(var a in actors)TickActor(a,dt,input);
        for(int i=count-1;i>=0;i--) {
            var f=fx[i];f.age+=dt;
            if(f.age<f.lifetime)continue;
            fx.RemoveAt(i);
            if(f.type!=Flash.Bolt)continue;
            V end=f.pos+f.dir;
            if(V.Distance(end,hero.pos)<.72f)Hurt(hero,15,f.pos);
            if(V.Distance(end,fox.pos)<.72f)Hurt(fox,15,f.pos);
        }
        actors.RemoveAll(a=>a.Enemy&&a.life<=0&&a.clock>1.1f);
        if(actors.Count==2 && (quiet+=dt)>2){quiet=0;Wave();}
        if(fox.life<=0 && fox.clock>8 && hero.life>0){
            fox.life=fox.capacity;fox.pos=hero.pos;fox.State(Pose.Idle);
        }
    }
}
}
