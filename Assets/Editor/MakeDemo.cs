using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using UnityEditor;
using UnityEditor.Animations;
using UnityEditor.Build.Reporting;
using UnityEditor.U2D.Sprites;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;

namespace Wisteria.Editor {
public static class MakeDemo {
    const string Dir="Assets/Generated";
    const string Scene="Assets/Shrine.unity";
    const string Bank="Assets/Resources/SceneBank.asset";
    const string Package="Packages/com.unity.render-pipelines.universal";
    [InitializeOnLoadMethod] static void Prepare() {
        if(Application.isBatchMode)return;
        EditorApplication.delayCall+=()=>{
            if(!EditorApplication.isPlayingOrWillChangePlaymode &&
               !AssetDatabase.LoadAssetAtPath<SceneBank>(Bank) &&
               !SessionState.GetBool("Hollow.Attempt",false)) {
                SessionState.SetBool("Hollow.Attempt",true);
                Generate();
            }
        };
    }
    static void ConfigurePipeline(){
        var renderer=AssetDatabase.LoadAssetAtPath<UniversalRendererData>(Dir+"/Forward.asset");
        if(!renderer) {
            renderer=ScriptableObject.CreateInstance<UniversalRendererData>();
            renderer.postProcessData=AssetDatabase.LoadAssetAtPath<PostProcessData>(Package+"/Runtime/Data/PostProcessData.asset");
            AssetDatabase.CreateAsset(renderer,Dir+"/Forward.asset");
        }
        var rp=AssetDatabase.LoadAssetAtPath<UniversalRenderPipelineAsset>(Dir+"/Moonlight.asset");
        if(!rp){
            rp=UniversalRenderPipelineAsset.Create(renderer);
            AssetDatabase.CreateAsset(rp,Dir+"/Moonlight.asset");
        }
        rp.shadowDistance=42;rp.supportsHDR=true;rp.supportsCameraDepthTexture=true;rp.msaaSampleCount=1;
        var settings=new SerializedObject(rp);
        settings.FindProperty("m_SoftShadowsSupported").boolValue=true;
        settings.FindProperty("m_MainLightShadowsSupported").boolValue=true;
        settings.FindProperty("m_AdditionalLightsPerObjectLimit").intValue=8;
        settings.ApplyModifiedPropertiesWithoutUndo();
        GraphicsSettings.defaultRenderPipeline=rp;
        QualitySettings.renderPipeline=rp;
        PlayerSettings.companyName="Wisteria";
        PlayerSettings.productName="Wisteria Hollow";
        PlayerSettings.defaultScreenWidth=1600;PlayerSettings.defaultScreenHeight=900;
        PlayerSettings.fullScreenMode=FullScreenMode.Windowed;
        PlayerSettings.colorSpace=ColorSpace.Linear;
        EditorBuildSettings.scenes=new[]{new EditorBuildSettingsScene(Scene,true)};
    }
    static string FileFor(string key)=>"Assets/Art/"+key+".png";
    static TextureImporter Import(string key){
        var imp=(TextureImporter)AssetImporter.GetAtPath(FileFor(key));
        if(!imp)throw new FileNotFoundException(FileFor(key));
        imp.maxTextureSize=4096;imp.npotScale=TextureImporterNPOTScale.None;
        imp.textureCompression=TextureImporterCompression.Uncompressed;
        return imp;
    }
    static Texture2D Texture(string key,bool repeat=false) {
        var t=Import(key);t.textureType=TextureImporterType.Default;t.mipmapEnabled=true;
        t.wrapMode=repeat?TextureWrapMode.Repeat:TextureWrapMode.Clamp;t.alphaIsTransparency=!repeat;
        t.SaveAndReimport();
        return AssetDatabase.LoadAssetAtPath<Texture2D>(FileFor(key));
    }
    static Sprite[] Slice(string key,List<SpriteRect> rects,float ppu,bool pixel) {
        var imp=Import(key);
        imp.textureType=TextureImporterType.Sprite;imp.spriteImportMode=SpriteImportMode.Multiple;
        imp.spritePixelsPerUnit=ppu;imp.filterMode=pixel?FilterMode.Point:FilterMode.Bilinear;
        imp.alphaIsTransparency=true;imp.mipmapEnabled=false;imp.wrapMode=TextureWrapMode.Clamp;
        var st=new TextureImporterSettings();imp.ReadTextureSettings(st);
        st.spriteMeshType=SpriteMeshType.FullRect;st.spriteExtrude=0;imp.SetTextureSettings(st);
        imp.SaveAndReimport();imp=Import(key);
        var factories=new SpriteDataProviderFactories();factories.Init();
        var provider=factories.GetSpriteEditorDataProviderFromObject(imp);
        provider.InitSpriteEditorDataProvider();
        var ids=provider.GetSpriteRects().ToDictionary(x=>x.name,x=>x.spriteID);
        for(int i=0;i<rects.Count;i++){
            var r=rects[i];r.name=key+"_"+i.ToString("D2");r.alignment=SpriteAlignment.Custom;
            r.spriteID=ids.TryGetValue(r.name,out GUID id)?id:GUID.Generate();
        }
        provider.SetSpriteRects(rects.ToArray());
        var nameMap=provider.GetDataProvider<ISpriteNameFileIdDataProvider>();
        nameMap.SetNameFileIdPairs(rects.Select(r=>new SpriteNameFileIdPair(r.name,r.spriteID)).ToArray());
        provider.Apply();imp.SaveAndReimport();
        var sprites=AssetDatabase.LoadAllAssetsAtPath(FileFor(key)).OfType<Sprite>().OrderBy(v=>v.name,StringComparer.Ordinal).ToArray();
        if(sprites.Length!=rects.Count)throw new Exception(key+" expected "+rects.Count+" got "+sprites.Length);
        return sprites;
    }
    static Sprite[] Grid(string key,int cols,int rows,int w,int h,Vector2 pivot){
        var rects=new List<SpriteRect>();
        for(int row=rows-1;row>=0;row--)for(int i=0;i<cols;i++)
            rects.Add(new SpriteRect{rect=new Rect(i*w,row*h,w,h),pivot=pivot});
        return Slice(key,rects,100,false);
    }
    static float Number(string s)=>float.Parse(s,CultureInfo.InvariantCulture);
    static AnimatorController Motions(){
        var file=Dir+"/Party.controller";
        var ctrl=AssetDatabase.LoadAssetAtPath<AnimatorController>(file);
        if(!ctrl)ctrl=AnimatorController.CreateAnimatorControllerAtPath(file);
        var sm=ctrl.layers[0].stateMachine;
        var all=File.ReadAllLines("Assets/Resources/Cells.csv").Select(line=>line.Split(',')).GroupBy(x=>x[0]);
        foreach(var group in all){
            string key=group.Key;
            float size=key=="Bloom"?1.34f:key=="Gilded"?1.73f:key=="Kitsune"?1.28f:1.72f;
            var cells=group.Select(r=>new SpriteRect{
                rect=new Rect(Number(r[2]),Number(r[3]),Number(r[4]),Number(r[5])),
                pivot=new Vector2(Number(r[6]),Number(r[7]))}).ToList();
            var sheet=Slice(key,cells,Number(group.First()[8])/size,true);
            for(int row=0;row<4;row++){
                var name=key+row;var path=Dir+"/"+name+".anim";
                var clip=AssetDatabase.LoadAssetAtPath<AnimationClip>(path);
                if(!clip){clip=new AnimationClip{name=name};AssetDatabase.CreateAsset(clip,path);}
                clip.frameRate=24;
                var frames=new ObjectReferenceKeyframe[5];
                for(int i=0;i<=4;i++)frames[i]=new ObjectReferenceKeyframe{time=i/24f,value=sheet[row*4+Math.Min(i,3)]};
                var binding=EditorCurveBinding.PPtrCurve("",typeof(SpriteRenderer),"m_Sprite");
                AnimationUtility.SetObjectReferenceCurve(clip,binding,frames);
                var state=sm.states.Select(s=>s.state).FirstOrDefault(x=>x.name==name);
                if(!state)state=sm.AddState(name);
                state.motion=clip;EditorUtility.SetDirty(clip);
            }
        }
        EditorUtility.SetDirty(ctrl);
        return ctrl;
    }
    static Material Mat(string name,string shader,Texture2D texture=null,string color="ffffff"){
        var assetPath=Dir+"/"+name+".mat";
        var m=AssetDatabase.LoadAssetAtPath<Material>(assetPath);
        Shader sh=Shader.Find(shader);
        if(!sh)throw new Exception("Missing shader "+shader);
        if(!m){m=new Material(sh);AssetDatabase.CreateAsset(m,assetPath);}
        m.shader=sh;
        if(texture)m.SetTexture(shader=="Hollow/Canopy"?"_MainTex":"_BaseMap",texture);
        if(m.HasProperty("_BaseColor") && ColorUtility.TryParseHtmlString("#"+color,out var tint))m.SetColor("_BaseColor",tint);
        if(m.HasProperty("_Smoothness"))m.SetFloat("_Smoothness",.13f);
        EditorUtility.SetDirty(m);return m;
    }
    static Sprite ContactShadow(){
        var path=Dir+"/Contact.png";
        var tex=new Texture2D(96,96,TextureFormat.RGBA32,false);
        for(int x=0;x<96;x++)for(int y=0;y<96;y++){
            float q=(new Vector2(x-47.5f,y-47.5f)/48).sqrMagnitude;
            tex.SetPixel(x,y,new Color(.032f,.016f,.09f,.85f*Mathf.Pow(Mathf.Clamp01(1-q),2)));
        }
        tex.Apply();File.WriteAllBytes(path,tex.EncodeToPNG());UnityEngine.Object.DestroyImmediate(tex);
        AssetDatabase.ImportAsset(path);
        var t=(TextureImporter)AssetImporter.GetAtPath(path);t.textureType=TextureImporterType.Sprite;
        t.spriteImportMode=SpriteImportMode.Single;t.spritePixelsPerUnit=96;t.SaveAndReimport();
        return AssetDatabase.LoadAssetAtPath<Sprite>(path);
    }
    [MenuItem("Wisteria/1  Prepare URP and animation assets")]
    public static void Generate(){
        if(!AssetDatabase.IsValidFolder(Dir))AssetDatabase.CreateFolder("Assets","Generated");
        ConfigurePipeline();
        var db=AssetDatabase.LoadAssetAtPath<SceneBank>(Bank);
        if(!db)db=ScriptableObject.CreateInstance<SceneBank>();
        db.animationSet=Motions();
        const string lit="Universal Render Pipeline/Lit",canopy="Hollow/Canopy";
        db.ground=Mat("Meadow",lit,Texture("Meadow",true));
        db.stone=Mat("Lichen",lit,Texture("Stone",true));
        db.moss=Mat("Moss",lit,null,"4a834a");db.bark=Mat("Bark",lit,null,"513845");
        db.grass=Mat("Grass",lit,null,"6ca452");db.vine=Mat("Vines",lit,null,"224b30");
        db.bronze=Mat("Bronze",lit,null,"5a321d");db.trim=Mat("Brass",lit,null,"dea348");
        db.trim.SetFloat("_Metallic",.65f);
        var gilt=AssetDatabase.LoadAssetAtPath<Shader>("Assets/Shaders/Gilt.shadergraph");
        if(gilt && !ShaderUtil.ShaderHasError(gilt))db.trim.shader=gilt;
        else Debug.LogWarning("Gilt shader graph unavailable. Using the URP Lit brass material.");
        var tree=Texture("Grove");
        db.grove=Mat("Canopy",canopy,tree);db.grove.SetFloat("_Wind",.044f);
        db.flowers=Mat("Blossoms",canopy,tree);db.flowers.SetFloat("_Wind",.028f);db.flowers.SetFloat("_Glow",1.06f);
        db.actors=Mat("Actors",canopy);db.actors.SetFloat("_Pixel",388);db.actors.SetFloat("_Glow",.38f);
        db.water=Mat("Stream","Hollow/Stream");db.icons=Texture("Icons");
        db.fire=Mat("Fire","Hollow/Flare");db.shadow=Mat("Shadow","Hollow/Flare");db.shadow.SetFloat("_Gain",1);
        db.embers=Mat("Embers","Hollow/Flare");db.embers.SetFloat("_IsParticle",1);
        db.penumbra=ContactShadow();
        db.arc=Grid("arc",6,4,320,480,new Vector2(.34f/1.66f,.5f));
        db.cut=Grid("cut",4,4,160,240,new Vector2(.34f/1.66f,.5f));
        db.eruption=Grid("eruption",8,4,400,480,new Vector2(.5f,.17f));
        db.sigil=Grid("sigil",4,4,384,384,Vector2.one*.5f);
        db.impact=Grid("impact",4,3,160,160,Vector2.one*.5f);
        db.ignite=Grid("ignite",4,4,96,160,new Vector2(.5f,.17f));
        if(!AssetDatabase.Contains(db))AssetDatabase.CreateAsset(db,Bank);
        EditorUtility.SetDirty(db);AssetDatabase.SaveAssets();
        Debug.Log("Wisteria: URP, animation and flipbooks prepared. Open Assets/Shrine.unity.");
    }
    [MenuItem("Wisteria/2  Build Windows x64")]
    public static void Windows(){
        Generate();
        Directory.CreateDirectory("Builds/Windows");
        BuildReport result=BuildPipeline.BuildPlayer(new[]{Scene},"Builds/Windows/Wisteria.exe",BuildTarget.StandaloneWindows64,BuildOptions.None);
        if(result.summary.result!=BuildResult.Succeeded)throw new Exception(result.summary.result.ToString());
    }
}
}
