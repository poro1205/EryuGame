using V=System.Numerics.Vector2;
namespace Wisteria {
// Controlled starting positions only. Damage, AI, stun and cooldowns use Battle.
public static class Take {
    public const int Length=144;
    public static Battle Setup(Field map,int skill){
        var b=new Battle(map,false);
        b.Spawn(Role.Toad,skill==0?1.47f:2.07f,-.11f);
        b.Spawn(Role.Bee,skill==2?2.56f:1.27f,skill==2?1.34f:2.12f);
        if(skill==1)b.Spawn(Role.Toad,.91f,-2.67f);
        return b;
    }
    public static bool Step(Battle b,int skill,int frame){
        bool good=true;
        if(frame==19)good=b.Use(skill,new V(2.3f,-.03f));
        b.Step(1f/60,V.Zero);
        return good;
    }
}
}
