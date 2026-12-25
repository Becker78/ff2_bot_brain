// Minimal test implementations for the public natives used by the offline tests.
#include <cstring>
#include <cmath>
#include <map>
#include <string>
static FILE *sample;
static std::map<std::string,cell_t> ids;
using CX=IPluginContext*;
using A=const cell_t*;
static cell_t* addr(CX cx,cell_t p){ cell_t *v=nullptr; cx->LocalToPhysAddr(p,&v); return v; }
static char *str(CX cx,cell_t p){char *v=nullptr;cx->LocalToString(p,&v);return v;}
static float num(cell_t p){float a;memcpy(&a,&p,4);return a;}
static cell_t bits(float p){cell_t a;memcpy(&a,&p,4);return a;}
static cell_t dist(CX c,A p){float t=0;for(int k=0;k<3;k++){float x=num(addr(c,p[1])[k])-num(addr(c,p[2])[k]);t+=x*x;}return bits(p[3]?t:sqrtf(t));}
static cell_t lengthVec(CX c,A p){float t=0;for(int k=0;k<3;k++){float x=num(addr(c,p[1])[k]);t+=x*x;}return bits(p[2]?t:sqrtf(t));}
static cell_t dotVec(CX c,A p){float t=0;for(int k=0;k<3;k++)t+=num(addr(c,p[1])[k])*num(addr(c,p[2])[k]);return bits(t);}
static cell_t readN(CX c,A p,int count){cell_t a=0;if(!sample||fread(&a,1,count,sample)!=size_t(count))return 0;*addr(c,p[2])=a;return 1;}
#include <vector>
static std::map<std::pair<int,std::string>,std::vector<int>> values;
static std::map<std::pair<int,std::string>,int> world;
static int groundHit;
static cell_t landing[3];
// Optional sweep against static convex world brushes from a BSP file.
// This is a test approximation, not the Source server or player physics.
struct MockPlane {float n[3],d;int bevel;};
struct MockSolid {int contents;float low[3],high[3];std::vector<MockPlane> sides;};
static std::vector<MockSolid> solids;
static float fraction,norm7[3];
static int solid7;
static void GetBrushes(){
    if (!solids.empty()) return;
    const char *name=getenv("FF2_DESK_BRUSHES");
    if(!name) return;
    FILE* f=fopen(name,"rt"); if(!f)return;
    int content,n;
    while (fscanf(f,"%d %d",&content,&n)==2 && n>=6 && n<250){
        MockSolid b;b.contents=content;
        for(int k=0;k<n;k++){
            MockPlane pl;
            if(fscanf(f,"%f%f%f%f%d",&pl.n[0],&pl.n[1],&pl.n[2],&pl.d,&pl.bevel)!=5){fclose(f);return;}
            b.sides.push_back(pl);
        }
        for(int i=0;i<3;i++){b.low[i]=-b.sides[2*i].d;b.high[i]=b.sides[2*i+1].d;}
        solids.push_back(b);
    }
    fclose(f);
}
static MockSolid Block8(float x,float y,float z,float size,float height) {
    MockSolid m{};
    m.contents=1;
    float base[3]={x-size,y-size,z};
    float end[3]={x+size,y+size,z+height};
    for (int k=0;k<3;++k) {
        m.low[k]=base[k];m.high[k]=end[k];
        MockPlane a{},b{};
        a.n[k]=-1;a.d=-base[k];b.n[k]=1;b.d=end[k];
        m.sides.push_back(a);m.sides.push_back(b);
    }
    return m;
}
static cell_t BrushTrace(CX c,A p,bool hull) {
    GetBrushes();
    auto va=addr(c,p[1]),vb=addr(c,p[2]);
    auto lo=hull?addr(c,p[3]):nullptr,hi=hull?addr(c,p[4]):nullptr;
    float a[3],b[3];
    for(int k=0;k<3;k++){a[k]=num(va[k]);b[k]=num(vb[k]);}
    float low[3],high[3];
    for(int k=0;k<3;k++){
        low[k]=fminf(a[k],b[k])+(hull?num(lo[k]):0.f);
        high[k]=fmaxf(a[k],b[k])+(hull?num(hi[k]):0.f);
    }
    fraction=1.f;solid7=groundHit=0;
    std::vector<MockSolid> scene;
    if(world[{1,"fixtures"}]){
        scene.push_back(Block8(0,0,-32,4096,32));
        if(world[{1,"fixtures"}]==1){
            for(int e:{104,110}){
                if(e==p[hull?7:6])continue;
                scene.push_back(Block8(num(world[{e,"m_vecOrigin0"}]),num(world[{e,"m_vecOrigin1"}]),num(world[{e,"m_vecOrigin2"}]),20,e==104?66:55));
            }
        }else{
            auto incline=Block8(350,0,0,350,640);
            float slope=num(world[{1,"grade"}]),a=1.f/sqrtf(1.f+slope*slope);
            incline.sides.push_back(MockPlane{{-slope*a,0.f,a},0.f,0});
            scene.push_back(incline);
            if(world[{1,"fixtures"}]==3)scene.push_back(Block8(131,0,0,6,180));
        }
    }
    if (world[{1,"traceHit"}]==133) {
        // Inner plane of the BLU breakable on vsh_minegay_ff2, x=2400.
        scene.clear();scene.push_back(Block8(2384,956,64,16,96));
    }
    for(auto &m:(scene.empty()?solids:scene)){
        if(!(m.contents&p[hull?5:3]))continue;
        if(m.low[0]>high[0] || m.high[0]<low[0] || m.low[1]>high[1] || m.high[1]<low[1] || m.low[2]>high[2] || m.high[2]<low[2])continue;
        float enter=-1.f,leave=1.f;
        bool outside=false,skip=false;
        const MockPlane* first=nullptr;
        for(auto &plane:m.sides){
            if(!hull && plane.bevel) continue;
            float d1=-plane.d,d2=-plane.d;
            for(int j=0;j<3;j++){
                float extra=hull?num(plane.n[j]>0.f?lo[j]:hi[j]):0.f;
                d1+=(a[j]+extra)*plane.n[j];d2+=(b[j]+extra)*plane.n[j];
            }
            if(d1>0)outside=true;
            if(d1>0 && d2>0){skip=true;break;}
            if(d1<=0 && d2<=0)continue;
            float t=d1/(d1-d2);
            if(d1>d2 && t>enter){enter=t;first=&plane;}
            if(d1<d2 && t<leave)leave=t;
        }
        if(skip)continue;
        if(!outside){solid7=groundHit=1;fraction=0.f;break;}
        if(first && enter<leave && enter>=0.f && enter<fraction){
            fraction=enter;groundHit=1;
            memcpy(norm7,first->n,sizeof(norm7));
        }
    }
    for(int j=0;j<3;j++)landing[j]=bits(a[j]+(b[j]-a[j])*fraction);
    return 0;
}

static void TestBind(IPluginRuntime* rt){
  BindNative(rt,"GetVectorDistance",dist);
  BindNative(rt,"GetVectorLength",lengthVec);
  BindNative(rt,"GetVectorDotProduct",dotVec);
  BindNative(rt,"__FLOAT_MUL__",[](CX,A p){return bits(num(p[1])*num(p[2]));});
  BindNative(rt,"__FLOAT_DIV__",[](CX,A p){return bits(num(p[1])/num(p[2]));});
  BindNative(rt,"__FLOAT_SUB__",[](CX,A p){return bits(num(p[1])-num(p[2]));});
  BindNative(rt,"__FLOAT_ADD__",[](CX,A p){return bits(num(p[1])+num(p[2]));});
  BindNative(rt,"__FLOAT_GT__",[](CX,A p){return int(num(p[1])>num(p[2]));});
  BindNative(rt,"__FLOAT_GE__",[](CX,A p){return int(num(p[1])>=num(p[2]));});
  BindNative(rt,"__FLOAT_LT__",[](CX,A p){return int(num(p[1])<num(p[2]));});
  BindNative(rt,"__FLOAT_LE__",[](CX,A p){return int(num(p[1])<=num(p[2]));});
  BindNative(rt,"__FLOAT_EQ__",[](CX,A p){return int(num(p[1])==num(p[2]));});
  BindNative(rt,"__FLOAT_NE__",[](CX,A p){return int(num(p[1])!=num(p[2]));});
  BindNative(rt,"__FLOAT_NOT__",[](CX,A p){return int(!num(p[1]));});
  BindNative(rt,"float",[](CX,A p){return bits(float(p[1]));});
  BindNative(rt,"FloatAbs",[](CX,A p){return bits(fabsf(num(p[1])));});
  BindNative(rt,"Cosine",[](CX,A p){return bits(cosf(num(p[1])));});
  BindNative(rt,"Sine",[](CX,A p){return bits(sinf(num(p[1])));});
  BindNative(rt,"SquareRoot",[](CX,A p){return bits(sqrtf(num(p[1])));});
  BindNative(rt,"RoundToFloor",[](CX,A p){return int(floorf(num(p[1])));});
  BindNative(rt,"Pow",[](CX,A p){return bits(powf(num(p[1]),num(p[2])));});
  BindNative(rt,"StrContains",[](CX c,A p){char *s=str(c,p[1]);char *x=strstr(s,str(c,p[2]));return x?int(x-s):-1;});
  BindNative(rt,"IntToString",[](CX c,A p){return snprintf(str(c,p[2]),p[3],"%d",p[1]);});
  BindNative(rt,"File.ReadInt32",[](CX c,A p){return readN(c,p,4);});
  BindNative(rt,"File.ReadUint16",[](CX c,A p){return readN(c,p,2);});
  BindNative(rt,"File.ReadUint8",[](CX c,A p){return readN(c,p,1);});
  BindNative(rt,"File.Seek",[](CX,A p){return sample && fseek(sample,p[2],p[3])==0?1:0;});
  BindNative(rt,"StringMap.SetValue",[](CX c,A p){return ids.emplace(str(c,p[2]),p[3]).second?1:0;});
  BindNative(rt,"StringMap.GetValue",[](CX c,A p){auto it=ids.find(str(c,p[2]));if(it==ids.end())return 0;*addr(c,p[3])=it->second;return 1;});
  // Mocked clients for the command contract. 1 = bot, 2 = real player.
  BindNative(rt,"ConVar.BoolValue.get",[](CX,A p){return p[1]==799 ? world[{1,"classReeval"}] : (p[1]!=0 ? 1:0);});
  BindNative(rt,"IsClientInGame",[](CX,A){return 1;});
  BindNative(rt,"IsFakeClient",[](CX,A p){return p[1]==1||world[{p[1],"isBot"}]?1:0;});
  BindNative(rt,"IsPlayerAlive",[](CX,A p){return p[1]!=3?1:0;});
  BindNative(rt,"GetClientTeam",[](CX,A p){return world[{p[1],"isEnemy"}]?2:3;});
  BindNative(rt,"GetGameTime",[](CX,A){return world[{1,"clock"}] ? world[{1,"clock"}] : bits(12.0f);});
  BindNative(rt,"GameData.GameData",[](CX,A){return 6;});
  BindNative(rt,"GameData.GetKeyValue",[](CX c,A p){snprintf(str(c,p[3]),p[4],"m_MoveType");return 1;});
  // A flat test room ends at X=512. Distinct negative references model serialised edicts.
  uint32_t var;
  cell_t *max=nullptr,loc;
  if (!rt->FindPubvarByName("MaxClients",&var) && !rt->GetPubvarAddrs(var,&loc,&max)) *max=4;
  BindNative(rt,"DeskHalf",[](CX,A){
      auto half=getenv("FF2_DESK_HALF");return !half?0:(atoi(half)<0?-1:1);});
  BindNative(rt,"GetFeatureStatus",[](CX,A){return 0;});
  BindNative(rt,"DeskReady",[](CX,A){GetBrushes();return int(solids.size());});
  BindNative(rt,"SimProp",[](CX c,A p){world[{p[1],str(c,p[2])}]=p[3];return 0;});
  BindNative(rt,"GetEntProp",[](CX c,A p){
      std::string k=str(c,p[3]);
      if (k=="m_MoveType") return 2;
      if (k=="m_iAmmo") return world[{1,"ammo"+std::to_string(p[5])}];
      return world[{p[1],k}];
  });
  BindNative(rt,"GetEntPropFloat",[](CX c,A p){return world[{p[1],str(c,p[3])}];});
  BindNative(rt,"GetEntPropEnt",[](CX c,A p){
      std::string k=str(c,p[3]);
      if(k=="m_hMyWeapons") k+=std::to_string(p[4]);
      if(k=="m_hOwner" && p[1]>=100 && p[1]<=106) return 1;
      return world[{p[1],k}];
  });
  BindNative(rt,"GetEntPropArraySize",[](CX,A){return 8;});
  BindNative(rt,"GetEntPropString",[](CX c,A p){
      static const char* names[]={"tf_weapon_scattergun","tf_weapon_pistol","tf_weapon_bat","tf_weapon_builder","obj_sentrygun","tf_weapon_medigun","tf_weapon_wrench","entity_revive_marker","item_ammopack_small","item_healthkit_small","obj_dispenser","obj_teleporter","obj_teleporter","tf_weapon_rocketlauncher","tf_weapon_crossbow","tf_weapon_sniperrifle","tf_weapon_syringegun_medic","item_ammopack_medium","tf_weapon_handgun_scout_primary","tf_weapon_revolver","item_healthkit_full","tf_weapon_shovel","tf_wearable","tf_weapon_shovel","tf_weapon_shotgun_soldier","tf_weapon_rocketlauncher","tf_weapon_pipebomblauncher","tf_projectile_pipe_remote","tf_weapon_grenadelauncher","tf_weapon_flamethrower","tf_weapon_sword","tf_wearable_demoshield","tf_weapon_bottle","func_breakable","game_round_win"};
      return snprintf(str(c,p[4]),p[5],"%s",p[1]>=100 && p[1]<135?names[p[1]-100]:"unknown");
  });
  BindNative(rt,"GetEntPropVector",[](CX c,A p){
      auto *v=addr(c,p[4]);
      const std::string name=str(c,p[3]);
      for(int k=0;k<3;k++)v[k]=world[{p[1],name+std::to_string(k)}];
      return 0;
  });
  BindNative(rt,"GetEntityNetClass",[](CX c,A p){snprintf(str(c,p[2]),p[3],"%d",p[1]);return 1;});
  BindNative(rt,"FindSendPropInfo",[](CX c,A p){
      const std::string k=str(c,p[2]);
      if (k=="m_iBuildState" && strcmp(str(c,p[1]),"103")!=0) return -1;
      return 1;
  });
  BindNative(rt,"FindDataMapInfo",[](CX,A){return -1;});
  BindNative(rt,"IsValidEntity",[](CX,A p){return p[1]>=100 && p[1]<135 ? 1 : 0;});
  BindNative(rt,"EntIndexToEntRef",[](CX,A p){return p[1]-10000;});
  BindNative(rt,"EntRefToEntIndex",[](CX,A p){return p[1] < -1 ? p[1]+10000:p[1];});
  BindNative(rt,"GetPlayerWeaponSlot",[](CX,A p){return world[{1,"slot"+std::to_string(p[2])}];});
  BindNative(rt,"ConVar.FloatValue.get",[](CX,A p){return p[1];});
  BindNative(rt,"ConVar.IntValue.get",[](CX,A p){return p[1];});
  BindNative(rt,"GetVectorAngles",[](CX c,A p){
      auto v=addr(c,p[1]),a=addr(c,p[2]);
      a[0]=bits(-atan2f(num(v[2]),hypotf(num(v[0]),num(v[1])))*57.2957795f);
      a[1]=bits(atan2f(num(v[1]),num(v[0]))*57.2957795f); a[2]=0;return 0;});
  BindNative(rt,"ArcTangent2",[](CX,A p){return bits(atan2f(num(p[1]),num(p[2])));});
  BindNative(rt,"RoundToCeil",[](CX,A p){return int(ceilf(num(p[1])));});
  BindNative(rt,"strcmp",[](CX c,A p){return strcmp(str(c,p[1]),str(c,p[2]));});
  BindNative(rt,"TR_TraceRayFilter",[](CX c,A p){
     if((world[{1,"desk"}]||world[{1,"fixtures"}]))return BrushTrace(c,p,false);
     auto a=addr(c,p[1]),z=addr(c,p[2]);
     float floor=num(z[0])>=74.0f ? num(world[{1,"stepZ"}]):0.f;
     if(world[{1,"shelf"}] && num(z[0])<74.f)floor=180.f;
     if(world[{1,"deck"}] && num(z[0])<74.f)floor=num(world[{1,"deck"}]);
     if(world[{1,"pit"}] && num(z[0])>=74.f)floor=-900.f;
     groundHit=num(a[2])>=floor && num(z[2])<floor && num(z[0])<512.0f;
     if(world[{1,"book"}] && (num(a[2])-96.f)*(num(z[2])-96.f)<0.f){
        float t=(96.f-num(a[2]))/(num(z[2])-num(a[2]));
        if(fabsf(num(a[0])+t*(num(z[0])-num(a[0])))<120.f && fabsf(num(a[1])+t*(num(z[1])-num(a[1])))<120.f)groundHit=1;
     }
     if(world[{1,"screen"}] && num(a[0])<140 && num(z[0])>140 && fabsf(num(a[1]))<122.f)groundHit=1;
     landing[0]=z[0];landing[1]=z[1];landing[2]=bits(floor);return 0;});
  BindNative(rt,"TR_TraceHullFilter",[](CX c,A p){
     if((world[{1,"desk"}]||world[{1,"fixtures"}]))return BrushTrace(c,p,true);
      auto a=addr(c,p[1]),z=addr(c,p[2]),lo=addr(c,p[3]),hi=addr(c,p[4]);
      groundHit=0;
      if(world[{1,"book"}] && fabsf(num(a[0]))<120.f && fabsf(num(a[1]))<120.f &&
         num(a[2])<96.f && num(z[2])+num(hi[2])>=96.f) groundHit=1;
      if(world[{1,"fence"}] && num(z[0]) < -42 && fabsf(num(z[1]))<76) groundHit=1;
      if(world[{1,"wall"}] && num(lo[0]) < -60.f)groundHit=1;
      if(world[{1,"crawl"}] && (num(hi[2])>60.f || fabsf(num(z[0]))>94.f || fabsf(num(z[1]))>94.f))groundHit=1;
      return 0;});
  BindNative(rt,"StringMap.Snapshot",[](CX,A p){return p[1];});
  BindNative(rt,"StringMapSnapshot.Length.get",[](CX,A p){return p[1]==23?3:0;});
  BindNative(rt,"StringMapSnapshot.GetKey",[](CX c,A p){return snprintf(str(c,p[3]),p[4],"spell%d",p[2]);});
  BindNative(rt,"FF2R_DoBossSlot",[](CX,A p){world[{p[1],"cast"}]=p[2];++world[{p[1],"casts"}];return 0;});
  BindNative(rt,"TR_StartSolid",[](CX,A){return (world[{1,"desk"}]||world[{1,"fixtures"}])?solid7:0;});
  BindNative(rt,"TR_DidHit",[](CX,A){return groundHit;});
  BindNative(rt,"TR_GetFraction",[](CX,A){return bits((world[{1,"desk"}]||world[{1,"fixtures"}])?fraction:(groundHit?0.f:1.f));});
  BindNative(rt,"TR_GetPlaneNormal",[](CX c,A p){auto v=addr(c,p[2]);v[0]=v[1]=0;v[2]=bits(1.f);if((world[{1,"desk"}]||world[{1,"fixtures"}]))for(int k=0;k<3;k++)v[k]=bits(norm7[k]);return 0;});
  BindNative(rt,"TR_GetEntityIndex",[](CX,A){return world[{1,"traceHit"}];});
  BindNative(rt,"DispatchKeyValue",[](CX,A){return 1;});
  BindNative(rt,"SetVariantInt",[](CX,A p){world[{134,"team"}]=p[1];return 0;});
  BindNative(rt,"AcceptEntityInput",[](CX c,A p){
      if(p[1]!=134)return 0;
      if(!strcmp(str(c,p[2]),"SetTeam"))world[{134,"set"}]=1;
      if(!strcmp(str(c,p[2]),"RoundWin") && world[{134,"set"}])world[{134,"win"}]++;
      return 1;});
  BindNative(rt,"TR_GetEndPosition",[](CX c,A p){memcpy(addr(c,p[1]),landing,12);return 0;});
  BindNative(rt,"FakeClientCommand",[](CX c,A p){
      if (strcmp(str(c,p[2]),"build %d %d")==0) {
         world[{1,"m_hActiveWeapon"}]=103;
         world[{103,"m_iObjectType"}]=*addr(c,p[3]);world[{103,"m_iObjectMode"}]=*addr(c,p[4]);
         world[{103,"m_iBuildState"}]=2;world[{103,"m_hObjectBeingBuilt"}]=104;
      }
      return 0;});
  BindNative(rt,"GetEntityFlags",[](CX,A p){return world[{p[1],"air"}]?0:1;});
  BindNative(rt,"GetClientHealth",[](CX,A p){return world[{p[1],"hp"}];});
  BindNative(rt,"FindEntityByClassname",[](CX,A){return -1;});
  BindNative(rt,"CreateEntityByName",[](CX c,A p){
      if(!strcmp(str(c,p[1]),"game_round_win")) return 134;
      if(!strcmp(str(c,p[1]),"tf_wearable_demoshield")){world[{131,"m_hOwnerEntity"}]=0;return 131;}
      if(strcmp(str(c,p[1]),"tf_wearable")!=0)return -1;
      world[{122,"m_hOwnerEntity"}]=0;
      return 122;});
  BindNative(rt,"DispatchSpawn",[](CX,A p){
      if(p[1]==134) return 1;
      if(p[1]==131 && world[{131,"m_bInitialized"}] && !world[{1,"spawnFail"}])return 1;
      return (p[1]==122 && world[{122,"m_bInitialized"}] && world[{122,"m_iItemDefinitionIndex"}]==133 && !world[{1,"spawnFail"}])?1:0;});
  BindNative(rt,"TF2Util_EquipPlayerWearable",[](CX,A p){
      if(p[1]==1 && (p[2]==122 || p[2]==131) && !world[{1,"bootFail"}])world[{p[2],"m_hOwnerEntity"}]=1;
      return 0;});
  BindNative(rt,"GetEngineTime",[](CX,A){return bits(12.0f);});
  BindNative(rt,"GetClientAbsOrigin",[](CX c,A p){
      auto *v=addr(c,p[2]);
      for(int k=0;k<3;k++)v[k]=world[{p[1],"m_vecOrigin"+std::to_string(k)}];return 1;
  });

  BindNative(rt,"GetRandomInt",[](CX,A p){return p[1];});
  BindNative(rt,"GetRandomFloat",[](CX,A p){return p[1];});
  BindNative(rt,"GetClientUserId",[](CX,A p){return p[1];});
  BindNative(rt,"VFormat",[](CX c,A p){return snprintf(str(c,p[1]),p[2],"record");});
  BindNative(rt,"FF2R_GetGamemodeType",[](CX,A){return world[{1,"FF2mode"}];});
  BindNative(rt,"ConVar.BoolValue.set",[](CX,A p){world[{1,"classReeval"}]=p[2];return 0;});
  BindNative(rt,"IsClientReplay",[](CX,A){return 0;});
  BindNative(rt,"IsClientSourceTV",[](CX,A){return 0;});
  BindNative(rt,"FF2R_GetClientMinion",[](CX,A p){return world[{p[1],"isMinion"}];});
  BindNative(rt,"GameRules_GetProp",[](CX,A){return 0;});
  BindNative(rt,"TF2_IsPlayerInCondition",[](CX,A p){return world[{p[1],"condition"}];});
  BindNative(rt,"TF2_RegeneratePlayer",[](CX,A p){return ++world[{p[1],"regen"}];});
  BindNative(rt,"SetEntProp",[](CX c,A p){world[{p[1],str(c,p[3])}]=p[4];return 0;});
  BindNative(rt,"GetClientEyePosition",[](CX c,A p){
      auto *v=addr(c,p[2]);
      for(int k=0;k<3;k++)v[k]=world[{p[1],"eye"+std::to_string(k)}];return 1;});
  BindNative(rt,"GetClientEyeAngles",[](CX c,A p){
      auto *v=addr(c,p[2]);for(int k=0;k<3;k++)v[k]=world[{p[1],"angles"+std::to_string(k)}];return 1;});
  BindNative(rt,"TeleportEntity",[](CX c,A p){
      auto *v=addr(c,p[3]);for(int k=0;k<3;k++)world[{p[1],"angles"+std::to_string(k)}]=v[k];return 1;});
  BindNative(rt,"TF2Items_CreateItem",[](CX,A p){world[{114,"flags"}]=p[1];return 9;});
  BindNative(rt,"TF2Items_SetClassname",[](CX c,A p){auto cls=str(c,p[2]);
      world[{114,"valid"}]=strcmp(cls,"tf_weapon_crossbow")==0?114:strcmp(cls,"tf_weapon_shovel")==0?121:
      strcmp(cls,"tf_weapon_rocketlauncher")==0?125:strcmp(cls,"tf_weapon_sword")==0?130:0;return 0;});
  BindNative(rt,"TF2Items_SetItemIndex",[](CX,A p){world[{114,"m_iItemDefinitionIndex"}]=p[2];return 0;});
  BindNative(rt,"TF2Items_SetQuality",[](CX,A p){world[{114,"quality"}]=p[2];return 0;});
  BindNative(rt,"TF2Items_SetLevel",[](CX,A p){world[{114,"level"}]=p[2];return 0;});
  BindNative(rt,"TF2Items_SetNumAttributes",[](CX,A p){world[{114,"attrs"}]=p[2];return 0;});
  BindNative(rt,"TF2Items_GiveNamedItem",[](CX,A p){int obj=world[{114,"valid"}];
      if(obj){world[{obj,"m_hOwner"}]=-1;world[{obj,"m_iItemDefinitionIndex"}]=world[{114,"m_iItemDefinitionIndex"}];world[{obj,"m_hOwnerEntity"}]=0;}
      if (world[{1,"invSwitch"}]) world[{1,"slot0"}]=116;
      if (world[{1,"invStolen"}]) world[{obj,"m_hOwnerEntity"}]=2;
      return !world[{1,"itemFail"}] && p[1]==1 && p[2]==9 && world[{114,"flags"}]==127 && world[{114,"level"}]==1 && world[{114,"quality"}]==6 && world[{114,"valid"}] && !world[{114,"attrs"}] ? obj : -1;});
  BindNative(rt,"EquipPlayerWeapon",[](CX,A p){if((p[2]!=114 && p[2]!=121 && p[2]!=125) || !world[{1,"equipFail"}]){
      int slot=p[2]==121 || p[2]==123 || p[2]==130 || p[2]==132 ? 2 : p[2]==124 || p[2]==126 ? 1 : 0;
      world[{1,"slot"+std::to_string(slot)}]=p[2];world[{p[2],"m_hOwner"}]=p[1];}return 0;});
  BindNative(rt,"RemovePlayerItem",[](CX,A p){for(int s=0;s<3;s++){auto &val=world[{1,"slot"+std::to_string(s)}];if(val==p[2]){world[{p[2],"m_hOwner"}]=-1;world[{p[2],"m_hOwnerEntity"}]=-1;val=-1;return 1;}}return 0;});
  BindNative(rt,"RemoveEntity",[](CX,A p){world[{p[1],"removed"}]=1;return 0;});
  BindNative(rt,"CloseHandle",[](CX,A){return 1;});

  BindNative(rt,"FF2R_GetBossData",[](CX,A p){return world[{1,"rosterSim"}] ? world[{p[1],"bossData"}]:3;});
  BindNative(rt,"strlen",[](CX c,A p){return int(strlen(str(c,p[1])));});
  BindNative(rt,"FormatEx",[](CX c,A p){return snprintf(str(c,p[1]),p[2],strcmp(str(c,p[3]),"rage_new_weapon_%d")==0?"rage_new_weapon_%d":"charge%d",*addr(c,p[4]));});
  BindNative(rt,"FloatToString",[](CX c,A p){return snprintf(str(c,p[2]),p[3],"%.6f",num(p[1]));});
  BindNative(rt,"StringToFloatEx",[](CX c,A p){char *s=str(c,p[1]); char *end;*addr(c,p[2])=bits(strtof(s,&end));return int(end-s);});
  BindNative(rt,"StringToIntEx",[](CX c,A p){char *s=str(c,p[1]);char *end;*addr(c,p[2])=strtol(s,&end,p[3]);return int(end-s);});
  BindNative(rt,"strcopy",[](CX c,A p){return snprintf(str(c,p[1]),p[2],"%s",str(c,p[3]));});
  BindNative(rt,"StringMap.SetArray",[](CX c,A p){int n=p[4]; auto *src=addr(c,p[3]);values[{p[1],str(c,p[2])}]=std::vector<int>(src,src+n);return 1;});
  BindNative(rt,"StringMap.GetArray",[](CX c,A p){auto it=values.find({p[1],str(c,p[2])});if(it==values.end())return 0;int n=std::min(int(it->second.size()),p[4]);memcpy(addr(c,p[3]),it->second.data(),n*4);*addr(c,p[5])=n;return 1;});
  BindNative(rt,"StartIndex",[](CX,A){return getenv("NAV_START") ? atoi(getenv("NAV_START")) : 1;});
  if (getenv("NAV_TEST_FILE")) sample=fopen(getenv("NAV_TEST_FILE"),"rb");
}
