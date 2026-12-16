using System;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;
using N = System.Numerics.Vector2;
using Rng = UnityEngine.Random;

namespace Wisteria {
public sealed partial class GardenDemo : MonoBehaviour {
    const float Tilt=40.5416f;
    static readonly Quaternion Upright=Quaternion.Euler(Tilt,0,0),Flat=Quaternion.Euler(90,0,0);
    SceneBank bank;
    Battle sim;
    Camera lens;
    ParticleSystem sparks;
    Light flare;
    readonly List<Light> torches=new List<Light>();
    readonly List<SpriteRenderer> fire=new List<SpriteRenderer>();
    readonly List<SpriteRenderer> pool=new List<SpriteRenderer>();
    readonly HashSet<Signal> seen=new HashSet<Signal>();
    class Figure {public Animator animator;public SpriteRenderer body,shade;}
    readonly Dictionary<Actor,Figure> figures=new Dictionary<Actor,Figure>();
    readonly List<Actor> expired=new List<Actor>();
    int used,panel=-1;
    Vector3 tracking;
    readonly KeyCode[] keys={KeyCode.Space,KeyCode.Q,KeyCode.E,KeyCode.Alpha1,KeyCode.B,KeyCode.P,KeyCode.M};
    GameObject Child(string title) {
        var obj=new GameObject(title);obj.transform.SetParent(transform,false);return obj;
    }
    Light Local(string title,Vector3 p,Color tint,float power,float radius){
        var l=Child(title).AddComponent<Light>();l.transform.position=p;
        l.type=LightType.Point;l.range=radius;l.color=tint;l.intensity=power;return l;
    }
    SpriteRenderer Card(string title,Material mat) {
        var sr=Child(title).AddComponent<SpriteRenderer>();sr.sharedMaterial=mat;return sr;
    }
    void Awake(){
        bank=Resources.Load<SceneBank>("SceneBank");
        if(!bank){if(Array.IndexOf(Environment.GetCommandLineArgs(),"-hollowCheck")>=0)Application.Quit(2);Debug.LogError("Run Wisteria > 1 Prepare URP and animation assets before Play.");enabled=false;return;}
        sim=new Battle(Hollow.Populate(transform,bank));
        lens=Child("Ortho").AddComponent<Camera>();lens.tag="MainCamera";
        lens.transform.rotation=Upright;lens.orthographic=true;
        lens.orthographicSize=4.725f;lens.nearClipPlane=.15f;lens.farClipPlane=56;
        lens.clearFlags=CameraClearFlags.SolidColor;lens.backgroundColor=new Color(.14f,.18f,.32f);
        lens.allowHDR=true;
        var data=lens.GetUniversalAdditionalCameraData();data.renderPostProcessing=true;data.requiresDepthTexture=true;
        var ambient=Child("Twilight").AddComponent<Volume>();ambient.isGlobal=true;
        var profile=ScriptableObject.CreateInstance<VolumeProfile>();ambient.sharedProfile=profile;
        var bloom=profile.Add<Bloom>();bloom.threshold.Override(.98f);bloom.intensity.Override(.34f);bloom.scatter.Override(.65f);
        var depth=profile.Add<DepthOfField>();depth.mode.Override(DepthOfFieldMode.Gaussian);
        depth.gaussianStart.Override(26.2f);depth.gaussianEnd.Override(31.8f);depth.gaussianMaxRadius.Override(.8f);
        var vignette=profile.Add<Vignette>();vignette.intensity.Override(.23f);vignette.smoothness.Override(.56f);
        profile.Add<Tonemapping>().mode.Override(TonemappingMode.ACES);
        RenderSettings.fog=true;RenderSettings.fogMode=FogMode.Linear;RenderSettings.fogStartDistance=23;
        RenderSettings.fogEndDistance=43;RenderSettings.fogColor=new Color(.28f,.36f,.6f);
        RenderSettings.ambientMode=AmbientMode.Trilight;
        RenderSettings.ambientSkyColor=new Color(.65f,.71f,1);
        RenderSettings.ambientEquatorColor=new Color(.34f,.43f,.68f);
        RenderSettings.ambientGroundColor=new Color(.19f,.13f,.32f);
        var sun=Child("Late sun").AddComponent<Light>();sun.type=LightType.Directional;
        sun.transform.rotation=Quaternion.Euler(49,133,0);sun.color=new Color(1,.88f,.75f);sun.intensity=1.83f;
        sun.shadows=LightShadows.Soft;sun.shadowStrength=.8f;sun.shadowBias=.025f;sun.shadowNormalBias=.24f;
        RenderSettings.sun=sun;
        foreach(var p in Hollow.Torches) {
            var origin=new Vector3(p.x,p.y>6?.06f:0,p.y);
            torches.Add(Local("Amber",origin+Vector3.up*1.38f,new Color(1,.32f,.065f),4,3.6f));
            var flame=Card("Brazier",bank.fire);
            flame.transform.SetPositionAndRotation(origin+Vector3.up*1.21f,Upright);
            flame.transform.localScale=Vector3.one*.6f;fire.Add(flame);
        }
        Local("Gate",new Vector3(3.82f,2,8),new Color(.43f,.38f,1),6,5);
        flare=Local("Firelight",Vector3.zero,new Color(1,.29f,.04f),0,5.6f);
        sparks=Particles("Sparks",false);Particles("Wisteria",true);
        tracking=new Vector3(0,.24f,0);Follow(0);BeginCheck();
    }
    ParticleSystem Particles(string name,bool rain){
        var ps=Child(name).AddComponent<ParticleSystem>();
        ps.Stop(true,ParticleSystemStopBehavior.StopEmittingAndClear);
        var main=ps.main;main.simulationSpace=ParticleSystemSimulationSpace.World;
        main.maxParticles=rain?130:220;main.startLifetime=rain?7:.54f;
        main.startColor=rain?new Color(.74f,.48f,.92f,.75f):new Color(1,.58f,.09f);
        main.startSpeed=0;main.startSize=new ParticleSystem.MinMaxCurve(.024f,rain?.074f:.059f);
        main.startRotation=new ParticleSystem.MinMaxCurve(0,6.28f);
        main.gravityModifier=rain?0:.68f;
        var emission=ps.emission;emission.rateOverTime=rain?18:0;emission.enabled=rain;
        var shape=ps.shape;shape.enabled=rain;
        if(rain){
            shape.shapeType=ParticleSystemShapeType.Box;shape.scale=new Vector3(22,2,19);
            ps.transform.position=new Vector3(0,5,1);
            var drift=ps.velocityOverLifetime;drift.enabled=true;drift.x=.26f;drift.y=-.91f;drift.z=.15f;
            var wind=ps.noise;wind.enabled=true;wind.strength=.24f;wind.frequency=.57f;wind.scrollSpeed=.25f;
            main.prewarm=true;
        }
        var size=ps.sizeOverLifetime;size.enabled=true;
        size.size=new ParticleSystem.MinMaxCurve(1,AnimationCurve.EaseInOut(0,1,1,0));
        var renderer=ps.GetComponent<ParticleSystemRenderer>();renderer.sharedMaterial=bank.embers;
        renderer.renderMode=ParticleSystemRenderMode.Stretch;renderer.lengthScale=rain?1.65f:2;renderer.velocityScale=.056f;
        ps.Play();return ps;
    }
    void Burst(Vector3 p,int count,float speed,Color tint){
        for(int i=0;i<count;i++){
            Vector3 d=Rng.onUnitSphere;d.y=Mathf.Abs(d.y)+.23f;
            var e=new ParticleSystem.EmitParams{position=p,velocity=d*Rng.Range(speed*.22f,speed),startColor=tint};
            sparks.Emit(e,1);
        }
    }
    void Follow(float dt){
        tracking=Vector3.Lerp(tracking,Hollow.Point(sim.hero.pos,.16f),1-Mathf.Exp(-8*dt));
        Vector2 tremor=Rng.insideUnitCircle*sim.shake;
        lens.transform.position=tracking-lens.transform.forward*24+new Vector3(tremor.x,0,tremor.y);
    }
    N Aim(){
        var ray=lens.ScreenPointToRay(Input.mousePosition);
        float t=-ray.origin.y/ray.direction.y;
        Vector3 hit=ray.GetPoint(t);
        t=(Field.Floor(new N(hit.x,hit.z))-ray.origin.y)/ray.direction.y;
        hit=ray.GetPoint(t);return new N(hit.x,hit.z);
    }
    void Action(int i,N target){
        if(i<4)sim.Use(i,target);else panel=panel==i?-1:i;
    }
    void LiveInput(){
        if(Input.GetKeyDown(KeyCode.R)){
            sim=new Battle(sim.field);panel=-1;sparks.Clear();tracking=Hollow.Point(sim.hero.pos,.16f);
        }
        if(Input.GetKeyDown(KeyCode.Escape))panel=-1;
        for(int i=0;i<keys.Length;i++)if(Input.GetKeyDown(keys[i]))Action(i,Aim());
        Vector2 mouse=new Vector2(Input.mousePosition.x*1600/Screen.width,900-Input.mousePosition.y*900/Screen.height);
        if(Input.GetMouseButton(0)){
            if(mouse.y>=803&&mouse.x>=492&&mouse.x<1108){
                if(Input.GetMouseButtonDown(0))Action((int)((mouse.x-492)/88),sim.hero.pos+sim.hero.heading*1.7f);
            }else sim.Use(0,Aim());
        }
        int x=(Input.GetKey(KeyCode.D)||Input.GetKey(KeyCode.RightArrow)?1:0)-(Input.GetKey(KeyCode.A)||Input.GetKey(KeyCode.LeftArrow)?1:0);
        int z=(Input.GetKey(KeyCode.W)||Input.GetKey(KeyCode.UpArrow)?1:0)-(Input.GetKey(KeyCode.S)||Input.GetKey(KeyCode.DownArrow)?1:0);
        float dt=Mathf.Min(Time.deltaTime,.08f);
        sim.Step(dt,new N(x,z/.65f));
    }
    void Update(){
        if(checkRoot!=null)CheckInput();else LiveInput();
        Follow(Mathf.Min(Time.deltaTime,.08f));
        expired.Clear();
        foreach(var pair in figures)if(!sim.actors.Contains(pair.Key)){
            Destroy(pair.Value.body.gameObject);Destroy(pair.Value.shade.gameObject);expired.Add(pair.Key);
        }
        foreach(var a in expired)figures.Remove(a);
        foreach(var a in sim.actors)Show(a);
        for(int i=0;i<fire.Count;i++){
            fire[i].sprite=bank.ignite[(i*3+(int)(Time.time*26))%16];
            torches[i].intensity=4.7f+.68f*Mathf.Sin(Time.time*17+i*5);
        }
        Effects();
    }
    void Show(Actor a){
        if(!figures.TryGetValue(a,out var f)){
            f=new Figure();figures.Add(a,f);
            f.body=Card(a.role.ToString(),bank.actors);
            f.body.shadowCastingMode=ShadowCastingMode.TwoSided;
            f.animator=f.body.gameObject.AddComponent<Animator>();
            f.animator.runtimeAnimatorController=bank.animationSet;f.animator.speed=0;
            f.animator.cullingMode=AnimatorCullingMode.AlwaysAnimate;
            f.animator.Rebind();
            f.animator.Update(0);
            f.shade=Card("Footprint",bank.shadow);f.shade.sprite=bank.penumbra;
            f.shade.transform.rotation=Flat;
        }
        var cel=Motion.Read(a);
        f.body.transform.SetPositionAndRotation(Hollow.Point(cel.position,cel.lift),Upright);
        f.body.transform.localScale=new Vector3(cel.mirror?-1:1,1,1);
        f.body.color=new Color(1,a.flash>0?.51f:1,a.flash>0?.37f:1,cel.opacity);
        f.animator.Play(Animator.StringToHash("Base Layer."+cel.sheet+cel.row),0,cel.phase);
        f.animator.Update(0);
        f.shade.transform.position=Hollow.Point(cel.position,.027f);
        f.shade.transform.localScale=new Vector3(a==sim.fox?.92f:1.42f,.71f,1);
        f.shade.color=new Color(1,1,1,(a.role==Role.Bee?.56f:1)*cel.opacity);
    }
    SpriteRenderer Frame(Sprite[] cells,float t,Vector3 p,Quaternion angle,Vector3 scale,Color tint) {
        if(used==pool.Count)pool.Add(Card("Flipbook",bank.fire));
        var sr=pool[used++];sr.enabled=true;sr.color=tint;sr.sortingOrder=10+used;
        sr.sprite=cells[Mathf.Clamp((int)(t*cells.Length),0,cells.Length-1)];
        sr.transform.SetPositionAndRotation(p,angle);sr.transform.localScale=scale;
        return sr;
    }
    void Firelight(Vector3 p,float amount){
        if(amount>flare.intensity){flare.intensity=amount;flare.transform.position=p+Vector3.up*1.4f;}
    }
    void Sweep(N origin,N dir,float k,bool hot){
        Vector3 p=Hollow.Point(origin,.54f);
        var angle=Quaternion.Euler(0,-Mathf.Atan2(dir.Y,dir.X)*Mathf.Rad2Deg,0)*Flat;
        float scale=(hot?3.1f/3.2f:1.62f/1.6f)*1.66f;
        Frame(hot?bank.arc:bank.cut,k,p,angle,new Vector3(scale,dir.X<0?-scale:scale,1),Color.white);
        if(hot)Firelight(Hollow.Point(origin+dir*1.45f),13*Mathf.Sin(Mathf.Clamp01(k)*Mathf.PI));
    }
    void Effects(){
        used=0;flare.intensity=0;
        var hero=sim.hero;
        if((hero.pose==Pose.Attack||hero.pose==Pose.Cast) && !hero.struck && hero.skill<2) {
            bool hot=hero.skill==1;
            float lead=hot?.12f:.08f,contact=Battle.Contact[hero.skill];
            float t=hero.clock/contact;
            if(hot){
                var p=Hollow.Point(hero.pos+hero.heading*(t>.68f?.66f:-.38f),t>.68f?.88f:1.37f);
                Frame(bank.ignite,t,p,Upright,Vector3.one*.49f,new Color(1,1,1,t));
                Firelight(p,3*t);
            }
            if(hero.clock>contact-lead)Sweep(hero.pos,hero.heading,(hero.clock-contact+lead)/(hot?.72f:.40f),hot);
        }
        seen.RemoveWhere(s=>!sim.fx.Contains(s));
        foreach(var e in sim.fx){
            bool first=seen.Add(e);
            float k=e.age/e.lifetime;
            var p=Hollow.Point(e.pos,.17f);
            switch(e.type){
                case Flash.Cut:case Flash.Arc:
                    bool q=e.type==Flash.Arc;
                    Sweep(e.pos,e.dir,(e.age+(q?.12f:.08f))/(q?.72f:.40f),q);
                    if(first)Burst(Hollow.Point(e.pos+e.dir*1.16f,.64f),q?65:17,q?4.2f:2.7f,new Color(1,.64f,.12f));
                    break;
                case Flash.Mark:
                    Frame(bank.sigil,e.age/.4536f,p,Quaternion.Euler(0,e.age*113,0)*Flat,Vector3.one*1.03f,
                        new Color(1,1,1,1-Mathf.SmoothStep(0,1,(e.age-.45f)/.45f)));
                    if(!first && e.age<.44f && sim.freeze<=0){
                        var offset=Rng.insideUnitCircle.normalized*1.79f;
                        sparks.Emit(new ParticleSystem.EmitParams{position=p+new Vector3(offset.x,0,offset.y),
                            velocity=new Vector3(-offset.x*3,1.6f,-offset.y*3),startLifetime=.32f},2);
                    }
                    break;
                case Flash.Flame:
                    Frame(bank.eruption,k,p,Upright,Vector3.one*1.07f,Color.white);
                    if(first)Burst(p,94,6.6f,new Color(1,.56f,.075f));
                    if(k<.37f)Frame(bank.impact,k/.37f,p,Flat,Vector3.one*3.58f,Color.white);
                    Firelight(p,24*(1-Mathf.SmoothStep(0,1,k*1.38f)));
                    break;
                case Flash.Impact:
                    if(first)Burst(p+Vector3.up*.53f,13,3.1f,new Color(1,.78f,.38f));
                    if(e.age<.28f)Frame(bank.impact,e.age/.28f,p+Vector3.up*.52f,Upright,Vector3.one*.83f,Color.white);
                    break;
                case Flash.Bite:Sweep(e.pos,e.dir,k,false);break;
                case Flash.Bolt:
                    Frame(bank.ignite,k,Hollow.Point(e.pos+e.dir*k,.64f+Mathf.Sin(k*Mathf.PI)*.53f),
                        Upright,Vector3.one*.34f,new Color(1,.23f,1));break;
                case Flash.Heal:
                    if(first)Burst(p,30,2,new Color(.21f,1,.48f));break;
            }
        }
        for(int i=used;i<pool.Count;i++)pool[i].enabled=false;
    }
    static Color Brass=new Color(.83f,.65f,.39f);
    static Color Ink=new Color(.036f,.045f,.096f,.91f);
    static readonly string[] Hints={"LMB","Q","E","1","B","P","M"};
    static void Fill(Rect r,Color c) {
        GUI.color=c;GUI.DrawTexture(r,Texture2D.whiteTexture);GUI.color=Color.white;
    }
    static void Rim(Rect r,Color edge) {
        Fill(r,edge);Fill(new Rect(r.x+2,r.y+2,r.width-4,r.height-4),Ink);
    }
    static void Label(Rect r,string message,int size,Color color) {
        var style=new GUIStyle(GUI.skin.label){fontSize=size,alignment=TextAnchor.MiddleCenter,fontStyle=FontStyle.Bold};
        style.normal.textColor=Color.black;GUI.Label(new Rect(r.x+1,r.y+2,r.width,r.height),message,style);
        style.normal.textColor=color;GUI.Label(r,message,style);
    }
    void Icon(Rect r,int i){
        GUI.DrawTextureWithTexCoords(r,bank.icons,new Rect((i%4)*.25f,i<4?.5f:0,.25f,.5f));
    }
    Vector2 ScreenPos(N v,float height){
        Vector3 q=lens.WorldToViewportPoint(Hollow.Point(v,height));
        return new Vector2(q.x*1600,(1-q.y)*900);
    }
    static void Vitals(float y,float value,float cap,Color color) {
        Fill(new Rect(125,y,208,19),Color.black);
        Fill(new Rect(126,y+1,206*value/cap,17),color);
        Label(new Rect(125,y,208,19),(int)value+" / "+(int)cap,14,Color.white);
    }
    void Map(Rect r){
        Rim(r,Brass);
        Fill(new Rect(r.x+4,r.y+4,r.width-8,r.height-8),new Color(.077f,.17f,.18f));
        Fill(new Rect(r.x+4,r.y+r.height*.15f,r.width-8,r.height*.17f),new Color(.14f,.26f,.42f));
        Fill(new Rect(r.x+r.width*.68f,r.y+r.height*.1f,r.width*.1f,r.height*.25f),new Color(.47f,.48f,.6f));
        foreach(var a in sim.actors){
            if(a.life==0)continue;
            float x=r.x+r.width*(.5f+a.pos.X/17),y=r.y+r.height*(.6f-a.pos.Y/15.7f);
            Fill(new Rect(x-4,y-4,8,8),a.Enemy?new Color(.97f,.26f,.3f):a==sim.fox?Brass:Color.cyan);
        }
    }
    void OnGUI(){
        if(!bank||sim==null||Event.current.type!=EventType.Repaint)return;
        var old=GUI.matrix;GUI.matrix=Matrix4x4.Scale(new Vector3(Screen.width/1600f,Screen.height/900f,1));
        foreach(var a in sim.actors){
            if(!a.Enemy||a.life<=0)continue;
            var p=ScreenPos(a.pos,a.role==Role.Bee?2.11f:1.73f);
            Fill(new Rect(p.x-36,p.y,72,8),Ink);
            Fill(new Rect(p.x-34,p.y+2,68f*a.life/a.capacity,4),new Color(.9f,.12f,.21f));
        }
        foreach(var e in sim.fx)if(e.type==Flash.Impact){
            var p=ScreenPos(e.pos,2.07f+e.age*1.09f);
            Label(new Rect(p.x-42,p.y-30,84,36),e.amount.ToString(),26,new Color(1,.84f,.55f,1-e.age));
        }
        Rim(new Rect(27,24,324,98),Brass);Icon(new Rect(35,32,82,82),7);
        Label(new Rect(126,29,206,26),"ASTER    ·    Lv. 12",18,Brass);
        Vitals(62,sim.hero.life,360,new Color(.69f,.09f,.17f));Vitals(86,sim.mp,100,new Color(.12f,.35f,.76f));
        Map(new Rect(1360,27,208,136));
        Rim(new Rect(490,801,620,95),Brass);
        for(int i=0;i<7;i++){
            var slot=new Rect(498+88*i,809,78,78);Icon(slot,i);
            if(i<4 && sim.wait[i]>0){
                float h=slot.height*sim.wait[i]/Battle.Cool[i];
                Fill(new Rect(slot.x,slot.yMax-h,slot.width,h),new Color(0,0,.09f,.76f));
                Label(slot,sim.wait[i].ToString("0.0"),21,Color.white);
            }
            if(panel==i || (i<4 && sim.wait[i]>Battle.Cool[i]-.18f))Fill(slot,new Color(1,.72f,.18f,.29f));
            Label(new Rect(slot.x+1,slot.yMax-24,39,24),Hints[i],15,Color.white);
        }
        if(panel==6)Map(new Rect(533,210,534,396));
        if(panel==4||panel==5){
            var r=new Rect(613,705,374,82);Rim(r,Brass);
            Icon(new Rect(622,713,66,66),panel==4?3:5);
            Label(new Rect(691,706,290,80),panel==4?"Elixir x "+sim.potions+"   /   +140 HP":"Kitsune    "+sim.fox.life+" / 155",20,Color.white);
        }
        if(sim.hero.life==0)Label(new Rect(500,403,600,95),"Fallen   ·   Press R to restart",29,Color.white);
        GUI.matrix=old;
    }
}
}
