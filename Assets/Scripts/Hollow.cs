using UnityEngine;
using System.IO;
using System.Text;
using UnityEngine.Rendering;
using N = System.Numerics.Vector2;
namespace Wisteria {
public static class Hollow {
    public static readonly Vector2[] Torches={new Vector2(-3.28f,-1.03f),new Vector2(2.08f,2.45f),new Vector2(5.4f,3.31f),new Vector2(2.42f,7.08f),new Vector2(5.15f,7.11f),new Vector2(-5.09f,-3.26f)};
    public static Field Populate(Transform root,SceneBank bank) {
        Field field=new Field();
        using(var file=new BinaryReader(new MemoryStream(Resources.Load<TextAsset>("Hollow").bytes))){
            int count=file.ReadInt32(),obs=file.ReadInt32();
            for(int i=0;i<obs;i++)field.props.Add(new Field.Obstacle{
                center=new N(file.ReadSingle(),file.ReadSingle()),radius=file.ReadSingle()});
            for(int i=0;i<count;i++){
                var name=Encoding.ASCII.GetString(file.ReadBytes(16)).TrimEnd('\0');
                int vc=file.ReadInt32(),ic=file.ReadInt32();
                var verts=new Vector3[vc]; var uv=new Vector2[vc];var triangles=new int[ic];
                for(int j=0;j<vc;j++){
                    float east=file.ReadSingle(),north=file.ReadSingle(),height=file.ReadSingle();
                    verts[j]=new Vector3(east,height,north);
                    uv[j]=new Vector2(file.ReadSingle(),file.ReadSingle());
                }
                for(int j=0;j<ic;j+=3){
                    triangles[j]=file.ReadInt32();triangles[j+2]=file.ReadInt32();triangles[j+1]=file.ReadInt32();
                }
                var mesh=new Mesh{name=name,vertices=verts,uv=uv,triangles=triangles};
                var white=new Color32[vc];for(int k=0;k<vc;k++)white[k]=new Color32(255,255,255,255);
                mesh.colors32=white;
                mesh.RecalculateNormals();mesh.RecalculateBounds();mesh.RecalculateTangents();
                var obj=new GameObject(name,typeof(MeshFilter),typeof(MeshRenderer));
                obj.transform.SetParent(root,false);
                obj.GetComponent<MeshFilter>().sharedMesh=mesh;
                var renderer=obj.GetComponent<MeshRenderer>();renderer.sharedMaterial=bank.Surface(name);
                renderer.shadowCastingMode=name=="Water"?ShadowCastingMode.Off:ShadowCastingMode.TwoSided;
                renderer.receiveShadows=true;
            }
        }
        return field;
    }
    public static Vector3 Point(N p,float rise=0) => new Vector3(p.X,Field.Floor(p)+rise,p.Y);
}
}
