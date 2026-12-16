// This CLI exercises only C# gameplay and motion. Its output is consumed by Study.py.
using System;
using System.IO;
using System.Globalization;
using Wisteria;
class Trace {
 static void Main(){
    CultureInfo.CurrentCulture=CultureInfo.InvariantCulture;
    Field map=new Field();
    using(var r=new BinaryReader(File.OpenRead("Assets/Resources/Hollow.bytes"))){
        r.ReadInt32();int count=r.ReadInt32();
        for(int i=0;i<count;i++)map.props.Add(new Field.Obstacle{center=new System.Numerics.Vector2(r.ReadSingle(),r.ReadSingle()),radius=r.ReadSingle()});
    }
    for(int i=0;i<3;i++){
        Battle b=Take.Setup(map,i);
        var hits=new System.Collections.Generic.HashSet<Signal>();
        for(int f=0;f<Take.Length;f++){
            if(!Take.Step(b,i,f))throw new Exception("Cast rejected");
            Console.WriteLine("F {0} {1} {2}",i,f,b.time);
            foreach(var u in b.actors){
                var m=Motion.Read(u);
                Console.WriteLine("A {0} {1} {2} {3} {4} {5} {6} {7} {8}",m.sheet,m.Cell,m.position.X,m.position.Y,
                    Field.Floor(m.position)+m.lift,m.mirror?1:0,m.opacity,u.flash,u.life);
                if(u==b.hero && u.Busy && !u.struck && i<2){
                    float lead=i==0?.08f:.12f;
                    if(i==1)Console.WriteLine("S Ignite 0 0 1 0 {0} 0",u.clock/Battle.Contact[i]);
                    if(u.clock>=Battle.Contact[i]-lead)
                        Console.WriteLine("S {0} 0 0 {1} {2} {3} 0",(Flash)i,u.heading.X,u.heading.Y,(u.clock-Battle.Contact[i]+lead)/(i==1?.72f:.4f));
                }
            }
            foreach(var e in b.fx){
                float k=e.age/e.lifetime;
                if(e.type==Flash.Cut)k=(e.age+.08f)/.40f;
                if(e.type==Flash.Arc)k=(e.age+.12f)/.72f;
                if(e.type==Flash.Impact && e.age==0 && e.amount==Battle.Damage[i])hits.Add(e);
                Console.WriteLine("S {0} {1} {2} {3} {4} {5} {6}",e.type,e.pos.X,e.pos.Y,e.dir.X,e.dir.Y,k,e.amount);
            }
        }
        Console.Error.WriteLine("{0}: {1} direct hits", (Flash)i,hits.Count);
        if(hits.Count!=new[]{1,3,2}[i])throw new Exception("Missing hits");
    }
 }
}
