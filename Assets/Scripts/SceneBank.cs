using UnityEngine;
namespace Wisteria {
public sealed class SceneBank : ScriptableObject {
    public Material ground,stone,moss,bark,vine,bronze,trim,grass,grove,flowers,water,actors,fire,shadow,embers;
    public Texture2D icons;
    public RuntimeAnimatorController animationSet;
    public Sprite[] arc,cut,eruption,sigil,ignite,impact;
    public Sprite penumbra;
    public Material Surface(string name) {
        switch(name){
            case "Ground":return ground;
            case "Moss":return moss;
            case "Bark":return bark;
            case "Vine":return vine;
            case "Bronze":return bronze;
            case "Trim":return trim;
            case "Grass":return grass;
            case "Grove":return grove;
            case "Petals":return flowers;
            case "Water":return water;
            default:return stone;
        }
    }
}
}
