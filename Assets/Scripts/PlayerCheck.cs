using System;
using System.IO;
using System.Collections;
using System.Collections.Generic;
using System.Globalization;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;

namespace Wisteria {
// Standalone opt-in verification. Never starts during an ordinary play session.
public sealed partial class GardenDemo {
    string checkRoot;
    bool measuring;
    int checkFrame;
    int directHits;
    readonly HashSet<Signal> impacts=new HashSet<Signal>();
    static readonly string[] CheckNames={"Cut","Arc","Flame"};
    void BeginCheck(){
        var args=Environment.GetCommandLineArgs();
        int i=Array.IndexOf(args,"-hollowCheck");
        if(i<0 || i+1>=args.Length || Application.isEditor)return;
        checkRoot=Path.GetFullPath(args[i+1]);
        measuring=Array.IndexOf(args,"-timings")>=0;
        Directory.CreateDirectory(checkRoot);
        Application.logMessageReceived+=WatchErrors;
        Application.runInBackground=true;QualitySettings.vSyncCount=0;Application.targetFrameRate=-1;
        if(!measuring)Time.captureFramerate=60;
        StartCoroutine(CheckFrames());
    }
    void WatchErrors(string message,string trace,LogType type){
        if(type==LogType.Exception||type==LogType.Error||type==LogType.Assert){
            Application.logMessageReceived-=WatchErrors;
            File.WriteAllText(Path.Combine(checkRoot,"error.txt"),message+"\n"+trace);
            Application.Quit(2);
        }
    }
    void ResetTake(int skill){
        sim=Take.Setup(sim.field,skill);sparks.Clear();seen.Clear();impacts.Clear();
        directHits=0;tracking=new Vector3(0,.24f,0);
    }
    void CheckInput(){
        if(measuring) {
            if(sim.hero.life==0||sim.time>6)ResetTake(1);
            var aim=new System.Numerics.Vector2(2.07f,-.11f);
            if(!sim.Use(1,aim) && !sim.Use(2,aim))sim.Use(0,aim);
            sim.Step(Mathf.Min(Time.deltaTime,.08f),System.Numerics.Vector2.Zero);
        }else{
            int frame=checkFrame%Take.Length,skill=checkFrame/Take.Length;
            if(skill>=3)return;
            if(frame==0)ResetTake(skill);
            if(!Take.Step(sim,skill,frame))throw new Exception("Scheduled cast was not accepted.");
            foreach(var effect in sim.fx)if(effect.type==Flash.Impact&&
                effect.amount==Battle.Damage[skill]&&impacts.Add(effect))directHits++;
        }
    }
    IEnumerator CheckFrames(){
        var end=new WaitForEndOfFrame();
        var samples=new List<float>();double start=-1;
        while(true){
            yield return end;
            if(!(GraphicsSettings.currentRenderPipeline is UniversalRenderPipelineAsset))
                throw new Exception("URP pipeline was not active.");
            if(!figures.TryGetValue(sim.hero,out Figure view)||!view.body.sprite)
                throw new Exception("No knight sprite.");
            if(!measuring) {
                foreach(var pair in figures) {
                    var m=Motion.Read(pair.Key);
                    var expected=m.sheet+"_"+m.Cell.ToString("D2");
                    var frameSprite=pair.Value.body.sprite;
                    if(!frameSprite||frameSprite.name!=expected)
                        throw new Exception("Unexpected animation sample at frame "+checkFrame+" for "+pair.Key.role+
                            ": expected "+expected+", got "+(frameSprite?frameSprite.name:"<missing>"));
                }
            }
            if(measuring) {
                if(++checkFrame<61)continue;
                if(start<0){start=Time.realtimeSinceStartupAsDouble;continue;}
                samples.Add(Time.unscaledDeltaTime*1000);
                double seconds=Time.realtimeSinceStartupAsDouble-start;
                if(seconds<20)continue;
                samples.Sort();
                var report=string.Format(CultureInfo.InvariantCulture,"{0} | {1}x{2} | {3} frames | {4:F2} FPS | median {5:F2} ms | p95 {6:F2} ms | max {7:F2} ms",
                    SystemInfo.graphicsDeviceName,Screen.width,Screen.height,samples.Count,samples.Count/seconds,
                    samples[samples.Count/2],samples[(int)(samples.Count*.95f)],samples[samples.Count-1]);
                File.WriteAllText(Path.Combine(checkRoot,"timing.txt"),report);break;
            }
            int shot=checkFrame/Take.Length,frame=checkFrame%Take.Length;
            string directory=Path.Combine(checkRoot,CheckNames[shot]);
            if(frame==0)Directory.CreateDirectory(directory);
            var image=ScreenCapture.CaptureScreenshotAsTexture();
            if(!image || image.width!=1600||image.height!=900)throw new Exception("Unexpected capture dimensions.");
            File.WriteAllBytes(Path.Combine(directory,frame.ToString("D4")+".png"),image.EncodeToPNG());
            Destroy(image);
            if(frame==Take.Length-1 && directHits!=new[]{1,3,2}[shot])throw new Exception("Direct hit count mismatch: "+directHits);
            if(++checkFrame==3*Take.Length){File.WriteAllText(Path.Combine(checkRoot,"complete.txt"),"432 frames, 1/3/2 direct hits.");break;}
        }
        Application.logMessageReceived-=WatchErrors;Application.Quit(0);
    }
}
}
