using System;
using System.IO;
using System.Diagnostics;
using System.Numerics;
using Wisteria;
class Exercise {
 static int n;
 static void Assert(bool test,string msg) {
   if(!test)throw new Exception(msg);
   n++;
 }
 static Field Load(){
   var field=new Field();
   using(var reader=new BinaryReader(File.OpenRead("Assets/Resources/Hollow.bytes"))){
     int chunks=reader.ReadInt32(),items=reader.ReadInt32(),vc=0,tc=0;
     for(int i=0;i<items;i++)field.props.Add(new Field.Obstacle{center=new Vector2(reader.ReadSingle(),reader.ReadSingle()),radius=reader.ReadSingle()});
     for(int i=0;i<chunks;i++){
       reader.ReadBytes(16);int v=reader.ReadInt32(),ix=reader.ReadInt32();vc+=v;tc+=ix/3;
       for(int j=0;j<v*5;j++)if(float.IsNaN(reader.ReadSingle()))throw new Exception("vertex");
       for(int j=0;j<ix;j++)if(reader.ReadUInt32()>=v)throw new Exception("index");
     }
     Assert(reader.BaseStream.Position==reader.BaseStream.Length,"trailing data");
     Console.WriteLine("{0} sections, {1} vertices, {2} triangles, {3} obstacles",chunks,vc,tc,items);
   }
   return field;
 }
 static void Main(){
   var map=Load();
   var world=new Battle(map);
   foreach(var unit in world.actors)Assert(map.Free(unit.pos,unit.role==Role.Bee),"spawn "+unit.role);
   for(int i=0;i<8;i++){
     var axis=new Vector2((float)Math.Cos(i*Math.PI/4),(float)Math.Sin(i*Math.PI/4));
     string sheet=new[]{"East","Northeast","North","Northeast","East","Southeast","South","Southeast"}[i];
     bool flip=i>=3 && i<=5;
     var actor=new Actor {role=Role.Knight,heading=axis};
     foreach(var pose in new[]{Pose.Idle,Pose.Walk,Pose.Attack,Pose.Cast}){
       actor.pose=pose;actor.skill=pose==Pose.Cast?1:0;
       int row=pose==Pose.Walk?1:pose==Pose.Attack?2:pose==Pose.Cast?3:0;
       int mask=0;
       float cycle=pose==Pose.Idle?1/1.3f:pose==Pose.Walk?1/2.65f:Battle.Duration(actor);
       for(int f=0;f<60;f++){
         actor.clock=f*cycle/60;
         var m=Motion.Read(actor);
         if(m.sheet!=sheet||m.mirror!=flip||m.row!=row||m.Cell<row*4||m.Cell>row*4+3)
           throw new Exception("Wrong direction or frame: "+i+" "+pose+" "+f);
         mask|=1<<(m.Cell-row*4);
       }
       Assert(mask==15,"missing pose "+i+" "+pose);
     }
     for(int k=0;k<3;k++){
       var b=new Battle(new Field(),false);
       var center=k==2?axis*1.3f:Vector2.Zero;
       var range=new[]{1.62f,3.10f,1.90f}[k];
       int hit=new[]{48,104,120}[k];
       var front=b.Spawn(Role.Toad,0,0);front.pos=center+axis*(range-.01f);
       var far=b.Spawn(Role.Toad,0,0);far.pos=center+axis*(range+.01f);
       var back=b.Spawn(Role.Toad,0,0);back.pos=center-axis;
       Assert(b.Use(k,axis*1.3f),"cast");
       Assert(b.wait[k]==new[]{.48f,2.6f,4.2f}[k] && b.mp==new[]{100,82,70}[k],"cost");
       Assert(!b.Use(k,axis),"cooldown");
       b.TickActor(b.hero,new[]{.1978f,.3096f,.4536f}[k]-.0001f,Vector2.Zero);
       Assert(front.life==145,"early");
       Assert(Motion.Read(b.hero).Cell%4==1,"second anticipation cel");
       b.TickActor(b.hero,.0002f,Vector2.Zero);
       Assert(Motion.Read(b.hero).Cell%4==2,"first contact cel");
       Assert(front.life==145-hit && front.pose==Pose.Hurt && b.freeze==.052f,"contact");
       Assert(back.life==(k==2?145-hit:145) && far.life==145,"cone");
       Assert(Vector2.Dot(front.pushed,axis)>.189f,"knockback "+i+" "+k+" at "+front.pos+" delta "+front.pushed);
       b.TickActor(b.hero,.4f,Vector2.Zero);
       Assert(front.life==145-hit,"duplicate damage");
       b.TickActor(front,.239f,Vector2.Zero);
       Assert(front.pose==Pose.Hurt,"stagger");
       b.TickActor(front,.002f,Vector2.Zero);
       Assert(front.pose==Pose.Idle,"recover");
     }
   }
   var group=new Battle(new Field(),false);
   var frog=group.Spawn(Role.Toad,1,0);
   var bee=group.Spawn(Role.Bee,1,1);
   group.Use(1,Vector2.UnitX);group.TickActor(group.hero,.31f,Vector2.Zero);
   Assert(frog.life==41 && bee.life==0 && bee.pose==Pose.Fall,"group");
   group.hero.life=50;
   Assert(group.Use(3,Vector2.Zero) && group.potions==3 && group.hero.life==190,"potion");
   var test=new Battle(map,false);var enemy=test.Spawn(Role.Toad,-1.5f,-.7f);
   for(int i=0;i<45;i++)test.Step(1/60f,Vector2.Zero);
   Assert(enemy.life==117,"fox attack");
   var bolt=new Battle(map,false);bolt.Spawn(Role.Bee,2.9f,0);
   for(int i=0;i<70;i++)bolt.Step(1/60f,Vector2.Zero);
   Assert(bolt.hero.life==345,"bee missile");
   test=new Battle(map,false);test.hero.pos=new Vector2(3.82f,7.42f);
   for(int i=0;i<450;i++)test.TickActor(test.fox,1/60f,Vector2.Zero);
   Console.WriteLine("Companion after crossing: "+test.fox.pos);
   Assert(test.fox.pos.Y>6.85f,"bridge");
   Assert(!map.Free(new Vector2(.5f,5)) && map.Free(new Vector2(3.8f,5)),"bridge boundaries");
   var bank=new Battle(map,false);var shore=bank.Spawn(Role.Toad,0,3.51f);map.Move(shore,Vector2.UnitY*.19f);Assert(shore.pos.Y==3.51f,"bank blocks knockback");
   for(int skill=0;skill<3;skill++){
     var scene=Take.Setup(map,skill);
     var hits=new System.Collections.Generic.HashSet<Signal>();
     bool fired=false,ended=false;
     for(int frame=0;frame<Take.Length;frame++){
       if(!Take.Step(scene,skill,frame))throw new Exception("capture cast rejected");
       foreach(var a in scene.actors){
          var m=Motion.Read(a);
          if(m.Cell<0||m.Cell>=16||m.opacity<0||m.opacity>1)throw new Exception("invalid sample");
       }
       bool active=false;
       foreach(var effect in scene.fx){
         if(effect.type==Flash.Impact && effect.amount==Battle.Damage[skill])hits.Add(effect);
         if(effect.type==(Flash)skill)active=true;
       }
       if(active)fired=true;
       if(fired&&!active)ended=true;
     }
     Assert(fired && ended,"effect lifetime");
     Assert(hits.Count==new[]{1,3,2}[skill],"capture impact count");
     Console.WriteLine("{0}: {1} frames, {2} direct hits, effect ended.",(Flash)skill,Take.Length,hits.Count);
   }
   var timer=Stopwatch.StartNew();
   int strikes=0;
   for(int i=0;i<36000;i++){
     if(i%600==0)world=new Battle(map);
     if(i%15==0&&world.Use(i%180==0?1:i%105==0?2:0,new Vector2(2,0)))strikes++;
     world.Step(1/60f,i%110<55?Vector2.UnitX:-Vector2.UnitX);
   }
   Console.WriteLine("{0} checks passed. 36000 simulation steps in {1} ms, {2} actions. CPU logic only, no Unity, no graphics.",n,timer.ElapsedMilliseconds,strikes);
 }
}
