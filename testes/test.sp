// Compile separately for spshell. Do not install as a second plugin.
#include <ff2_bot_brain.sp>
native void assert_eq(int actual, int expect);
native void print(const char[] msg);
native void printnum(int v);
int tests;
void check(bool ok)
{
    tests++;
    if (!ok) { print("Failed assertion "); printnum(tests); }
    assert_eq(ok ? 1 : 0,1);
}
public int main()
{
    if (DeskReady()==125) return Military11();
    if (DeskReady()==1277) return TravelMine();
    if (DeskReady()==933) return PadCircuit();
    if (DeskReady()==926) return TravelCrev();
    cvInventory=view_as<ConVar>(2);
    cvRegen=view_as<ConVar>(1);
    float f,s;
    Project(0.0,420.0,0.0,f,s);
    check(f==420.0 && s==0.0);
    Project(0.0,0.0,420.0,f,s);
    check(f==0.0 && s==-420.0);
    Project(1.5707963,420.0,0.0,f,s);
    check(FloatAbs(f)<0.001 && s>419.99);
    for (int k=0;k<360;k++)
    {
        float a=DegToRad(float(k));
        Project(a,-140.0,315.0,f,s);
        check(FloatAbs(Cosine(a)*f+Sine(a)*s+140.0)<0.001 && FloatAbs(Sine(a)*f-Cosine(a)*s-315.0)<0.001);
    }
    check(EffectiveButton(11,13,true)==13);
    check(EffectiveButton(13,13,true)==11);
    check(EffectiveButton(11,13,false)==11);
    check(EffectiveButton(13,13,false)==13);
    check(Button(-1)==0 && Button(32)==0 && Button(11)==IN_ATTACK2 && Button(25)==IN_ATTACK3);
    check(HoldFor(1.5,false,true,2000.0)<1.5);
    check(HoldFor(2.5,true,true,2000.0)>2.5);
    check(!RageWindow(1,2,5,0.2,false));
    check(!RageWindow(1,2,1,0.95,false));
    check(RageWindow(2,2,8,0.95,false));
    check(RageWindow(1,2,1,0.95,true));
    check(!RageWindow(0,2,1,0.10,true));
    check(PocketWeight(TFClass_Heavy)>PocketWeight(TFClass_DemoMan));
    check(PocketWeight(TFClass_DemoMan)>PocketWeight(TFClass_Pyro));
    check(PocketWeight(TFClass_Pyro)>PocketWeight(TFClass_Engineer));
    check(PocketWeight(TFClass_Engineer)>PocketWeight(TFClass_Sniper));
    check(PocketWeight(TFClass_Sniper)>PocketWeight(TFClass_Medic));
    check(PocketWeight(TFClass_Medic)>PocketWeight(TFClass_Soldier));
    check(ThreatScore(TFClass_Soldier,80.0,0.0,true,false,false)>ThreatScore(TFClass_Sniper,1500.0,1800.0,true,true,false));
    check(ThreatScore(TFClass_Sniper,1600.0,1000.0,true,false,false)>ThreatScore(TFClass_Medic,505.0,0.0,true,true,false));
    check(ThreatScore(TFClass_Engineer,360.0,0.0,true,false,true)>ThreatScore(TFClass_Medic,480.0,0.0,true,false,false));
    check(Identify("tf_weapon_medigun",1)==Medigun);
    check(Identify("tf_weapon_rocketlauncher",0)==Rocket);
    check(Identify("tf_weapon_fireaxe",2)==Melee);
    check(Identify("tf_weapon_shotgun_primary",0)==Shot);
    check(Reach(Syringe)<500.0 && Reach(Shot)<700.0 && Reach(Melee)<100.0);
    check(Reach(Rifle)>Reach(Rocket));
    check(Projectile(Rocket,127)>Projectile(Rocket,18));
    float a[3]={-100.0,0.0,0.0},mid[3]={0.0,0.0,0.0},z[3]={100.0,0.0,0.0},detour[3]={0.0,200.0,0.0};
    check(SegmentDist(mid,a,z)<0.001);
    check(SegmentDist(detour,a,z)>199.0);
    check(SegmentDist(mid,z,z)>99.9);
    Node(a);Node(mid);Node(z);Node(detour);
    check(Nearest(a,50.0)==1 && Nearest(z,50.0)==3);
    check(Add(1,2)==1 && Add(1,2)==0);
    Add(2,3);Add(1,4);Add(4,3);
    now=1.0;
    check(Search(1,1,3,0,0.0) && path[1][1]==1 && remain[1]==2);
    check(!Search(1,3,1,0,0.0));
    check(!Search(1,1,1,0,0.0));
    linkBlock[1]=2.0;
    check(Search(1,1,3,0,0.0) && linkTo[path[1][1]]==4);
    now=3.0;
    check(Search(1,1,3,0,0.0) && linkTo[path[1][1]]==2);
    pos[2]=mid;
    check(Search(1,1,3,2,60.0) && linkTo[path[1][1]]==4);
    Add(3,1,TRANSIT);
    check(Search(1,3,1,0,0.0) && remain[1]==1);
    check(!Search(1,3,1,2,60.0));
    Commands();
    Regression();
    RevisionFive();
    RevisionSix();
    RevisionSeven();
    if (!DeskReady()) RevisionNine();
    if (!DeskReady()) RevisionTen();
    if (!DeskReady()) { RevisionEleven(); RevisionTwelve(); Revision13(); }
    print("OK assertions: "); printnum(tests);
    return 0;
}
Action Cmd(int i,int &keys,float vel[3],float ang[3])
{
    int impulse,weapon,subtype,cmdnum,tick,seed,mouse[2];
    return OnPlayerRunCmd(i,keys,impulse,vel,ang,weapon,subtype,cmdnum,tick,seed,mouse);
}
void Commands()
{
    running=ready=true;
    g_CvarEnable=g_CvarBossEnable=g_CvarRedEnable=view_as<ConVar>(1);
    float vel[3],ang[3];
    int keys=IN_ATTACK|IN_ATTACK2;
    for (int i=1;i<=2;i++)
    {
        b[i].controlled=b[i].boss=mainBoss[i]=true;
        b[i].team=3;
        b[i].valid=12.4;
        b[i].walk=true;
        b[i].move[1]=420.0;
        b[i].keys=IN_ATTACK;
    }
    check(Cmd(2,keys,vel,ang)==Plugin_Continue && keys==(IN_ATTACK|IN_ATTACK2));
    check(Cmd(1,keys,vel,ang)==Plugin_Changed && (keys&IN_ATTACK)!=0 && !(keys&IN_ATTACK2) && vel[1]==-420.0);
    cap[1].charging=1;
    cap[1].button=IN_ATTACK2;
    cap[1].release=12.2;
    cap[1].until=12.36;
    cap[1].pitch=-58.0;
    check(Cmd(1,keys,vel,ang)==Plugin_Changed && (keys&IN_ATTACK2)!=0 && !(keys&IN_ATTACK));
    cap[1].release=11.99;
    check(Cmd(1,keys,vel,ang)==Plugin_Changed && !(keys&IN_ATTACK2) && ang[0]==-58.0);
    cap[1].charging=0;
    b[1].valid=11.99;
    check(Cmd(1,keys,vel,ang)==Plugin_Continue);
    b[1].valid=12.4;
    b[1].team=2;
    check(Cmd(1,keys,vel,ang)==Plugin_Continue);
    b[1].team=3;
    rules=1;
    activeRule[1]=0;
    rule[0].button=13;
    rule[0].pitch=-40.0;
    ruleEnd[1]=12.1;
    ruleRest[1]=12.22;
    check(Cmd(1,keys,vel,ang)==Plugin_Changed && (keys&IN_RELOAD)!=0 && !(keys&IN_ATTACK));
    ruleEnd[1]=11.99;
    check(Cmd(1,keys,vel,ang)==Plugin_Changed && !(keys&IN_RELOAD) && ang[0]==-40.0);
    BossData boss=view_as<BossData>(3);
    boss.RageMode=1;
    boss.RageMin=100.0;
    boss.RageDamage=2080.0;
    boss.SetFloat("charge0",135.0);
    check(boss.RageMode==1 && boss.RageMin==100.0 && boss.RageDamage==2080.0);
    int mouse[2];
    OnPlayerRunCmdPre(1,0,0,vel,ang,0,0,0,0,0,mouse);
    check(boss.RageMode==2);
    OnPlayerRunCmdPost(1,0,0,vel,ang,0,0,0,0,0,mouse);
    check(boss.RageMode==1 && boss.GetCharge(0)==135.0);
    cap[1].allowRage=12.25;
    OnPlayerRunCmdPre(1,0,0,vel,ang,0,0,0,0,0,mouse);
    check(boss.RageMode==1);
    ConfigData spell=view_as<ConfigData>(4);
    spell.SetFloat("cost",50.0);
    float total;
    check(Mana(boss,spell,true,false,total) && boss.GetCharge(0)==135.0 && total==50.0);
    check(Mana(boss,spell,true,true,total) && boss.GetCharge(0)==85.0);
    spell.SetFloat("cost",100.0);
    check(!Mana(boss,spell,true,true,total) && boss.GetCharge(0)==85.0);
    spell.SetInt("cast_low",12);
    int lo,hi;
    check(Slots(spell,true,lo,hi) && lo==12 && hi==12);
    spell.SetInt("cast_low",0);
    check(!Slots(spell,true,lo,hi));
}

// Minimal edict fixtures for the 0.3.0 regression scenarios.
native void SimProp(int edict,const char[] field,any value);
void Regression()
{
    check(MaxClients==4);
    check(Identify("tf_weapon_bat",-1)==Melee);
    check(Identify("tf_weapon_pistol",1)==Pistol);
    check(Useful(Melee,0,0));
    check(!Useful(Shot,0,0));
    check(Useful(Pistol,0,12));
    check(!Useful(Builder,1,2));
    check(GunScore(Melee,2,61.0,true,false,-1)>GunScore(Pistol,1,61.0,true,true,11));
    check(GunScore(Pistol,1,540.0,true,false,12)>GunScore(Shot,0,540.0,true,true,0));
    check(GunScore(Pistol,1,491.0,true,true,9)>GunScore(Melee,2,491.0,true,false,-1));
    check(LowCount(Rotary)==66 && LowCount(Rocket)==7 && LowCount(Melee)==0);
    check(Need(50,125,0.60,false,false,false)==GET_HEALTH);
    check(Need(120,125,0.60,true,true,false)==GET_AMMO);
    check(Need(20,125,0.60,true,true,false)==GET_HEALTH);
    check(Need(105,125,0.60,false,false,false)==0);
    check(Need(75,150,0.60,false,false,true)==0);
    check(!CanPlace(3,true,true,true) && !CanPlace(1,true,true,true));
    check(!CanPlace(2,false,true,true) && !CanPlace(2,true,false,true) && !CanPlace(2,true,true,false));
    check(CanPlace(2,true,true,true));
    check(Exposed(405.0,520.0,true) && !Exposed(405.0,520.0,false));
    check(Exposed(208.0,520.0,false) && !Exposed(530.0,520.0,true));
    check(Vantage(140.0,true,true,620.0,970.0)>Vantage(0.0,true,true,525.0,920.0));
    check(Vantage(0.0,true,false,480.0,410.0)>Vantage(0.0,false,false,480.0,410.0));
    float low[3]={-40.0,-50.0,-1248.0},high[3]={40.0,50.0,-512.0},p[3]={15.0,0.0,-541.0};
    check(InVolume(p,low,high,20.0));
    p[2]=-32.0;
    check(!InVolume(p,low,high,20.0));
    float delta[3]={250.0,-800.0,0.0};
    SweepBounds(low,high,delta,0.3);
    check(FloatAbs(high[0]-115.0)<0.001 && FloatAbs(low[1]+290.0)<0.001);
    now=12.0;
    MarkRisk(centre[2],14.0);
    check(Harm(centre[2]) && avoidNode[2]==14.0);
    check(Search(1,1,3,0,0.0) && linkTo[path[1][1]]==4);
    now=15.0;
    check(!Harm(centre[2]) && Search(1,1,3,0,0.0) && linkTo[path[1][1]]==2);
    scarCount=scarSlot=0;
    ClearGraph();
    Brain clear;
    b[1]=clear;
    now=12.0;
    g_CvarTick=view_as<ConVar>(0.12);
    g_CvarMoveSpeed=view_as<ConVar>(420.0);
    g_CvarMedicDanger=view_as<ConVar>(520.0);
    g_CvarMedicReviveRange=view_as<ConVar>(2050.0);
    g_CvarMedicCallRange=view_as<ConVar>(1100.0);
    g_CvarMedicSurplus=view_as<ConVar>(1.25);
    cvHealth=view_as<ConVar>(0.6);
    cvStock=view_as<ConVar>(120);
    cvScrap=view_as<ConVar>(1250.0);
    cvWaitSite=view_as<ConVar>(2.4);
    cvGear=view_as<ConVar>(1);
    SimProp(104,"m_iAmmoShells",150);
    SimProp(104,"m_iAmmoRockets",20);
    cvBuild=view_as<ConVar>(1);
    cvDrop=view_as<ConVar>(112.0);
    cap[1].charging=0;
    rules=0;
    b[1].controlled=true;
    b[1].team=3;
    b[1].valid=12.35;
    pos[1]=NULL_VECTOR;
    eye[1][2]=62.0;
    eye[2][2]=64.0;
    alive[1]=alive[2]=true;
    grounded[1]=true;
    mainBoss[1]=mainBoss[2]=false;
    team[1]=3; team[2]=2;
    pos[2][0]=eye[2][0]=930.0;
    hp[1]=maxHP[1]=125;
    SimProp(1,"slot0",100);
    SimProp(1,"slot1",101);
    SimProp(1,"slot2",102);
    SimProp(100,"m_iPrimaryAmmoType",1);
    SimProp(101,"m_iPrimaryAmmoType",2);
    SimProp(101,"m_iClip1",12);
    SimProp(1,"ammo2",36);
    gun[1]=100;
    int selected;
    check(SelectWeapon(1,485.0,true,selected)==Pistol && selected==101);
    SimProp(1,"m_hActiveWeapon",101);
    gun[1]=101;
    check(Attack(1,2,485.0,true,true)==Pistol && (b[1].keys&IN_ATTACK)!=0);
    check(SwitchGuard(1,100)==Plugin_Handled && SwitchGuard(1,101)==Plugin_Continue);
    b[1].keys=0;
    check(SelectWeapon(1,60.0,true,selected)==Melee && selected==102);
    gun[1]=102;
    check(Attack(1,2,64.0,true,true)==Melee && (b[1].keys&IN_ATTACK)!=0);
    SimProp(1,"slot1",-1);
    SimProp(1,"m_hMyWeapons5",101);
    check(SelectWeapon(1,540.0,true,selected)==Pistol && selected==101);
    SimProp(101,"m_iClip1",0);
    SimProp(1,"ammo2",0);
    check(SelectWeapon(1,540.0,true,selected)==Melee && selected==102);
    SimProp(101,"m_iClip1",12);
    SimProp(1,"slot1",101);
    gun[1]=101;
    for (int k; k<12; k++)
    {
        now=12.0+float(k)*0.19;
        ObserveFire(1,101,Pistol);
    }
    check(Jammed(1,101) && SelectWeapon(1,405.0,true,selected)==Melee && selected==102);
    now=20.0;
    check(!Jammed(1,101));
    b[1]=clear;
    b[1].buildUntil=32.0;
    b[1].buildType=2;
    b[1].siteStarted=now;
    SimProp(1,"slot2",106);
    role[1]=TFClass_Engineer;
    check(Place(1,2,-1,2,0) && b[1].attempts==0);
    now=20.25;
    check(Place(1,2,-1,2,0) && b[1].attempts==1 && b[1].weapon==EntIndexToEntRef(103));
    gun[1]=103;
    now=20.43;
    check(Place(1,2,-1,2,0) && !(b[1].keys&IN_ATTACK) && b[1].rotations==0);
    SimProp(103,"m_iBuildState",3);
    now=20.66;
    check(Place(1,2,-1,2,0) && !(b[1].keys&IN_ATTACK) && b[1].rotations==1 && b[1].attempts==1);
    SimProp(103,"m_iBuildState",2);
    now=20.93;
    check(Place(1,2,-1,2,0) && (b[1].keys&IN_ATTACK)!=0 && b[1].attempts==1);
    b[1].keys=0;
    check(Engineer(1,2,199.0,true) && b[1].buildUntil==0.0 && b[1].move[0]<0.0 && b[1].weapon!=EntIndexToEntRef(103));
    b[1]=clear;
    gun[1]=106;
    SimProp(104,"m_vecOrigin0",61.0);
    check(Service(1,104) && (b[1].keys&IN_ATTACK)!=0);
    b[1]=clear;
    SimProp(108,"m_vecOrigin0",210.0);
    SimProp(109,"m_vecOrigin0",165.0);
    boxes=kits=1;
    ammo[0]=EntIndexToEntRef(108);
    meds[0]=EntIndexToEntRef(109);
    check(Refill(1,GET_METAL,25,1200.0) && b[1].supply==ammo[0] && b[1].move[0]>0.0);
    check(!Refill(1,GET_METAL,70,1200.0) && b[1].supply==0);
    now+=0.3;
    check(Refill(1,GET_HEALTH,32,1200.0) && b[1].supply==meds[0]);
    SimProp(109,"m_fEffects",32);
    check(!Refill(1,GET_HEALTH,32,1200.0) && b[1].supply==0);
    b[1]=clear;
    SimProp(101,"m_iClip1",0);
    check(Restock(1,2,930.0,false) && b[1].supplyType==GET_AMMO);
    b[1]=clear;
    role[1]=TFClass_Medic;
    hp[1]=maxHP[1]=150;
    mainBoss[2]=true;
    SimProp(1,"slot1",105);
    SimProp(107,"m_hOwner",3);
    SimProp(107,"m_iTeamNum",3);
    SimProp(107,"m_iHealth",1);
    SimProp(107,"m_vecOrigin0",214.0);
    SimProp(107,"m_vecOrigin2",18.0);
    revives=1;
    markers[0]=EntIndexToEntRef(107);
    gun[1]=105;
    Medic(1,2);
    check(b[1].job==markers[0] && b[1].resAttempts==1 && (b[1].keys&IN_ATTACK)!=0);
    SimProp(105,"m_hHealingTarget",107);
    SimProp(107,"m_iHealth",38);
    Medic(1,2);
    check(b[1].beamTicks==1 && b[1].markerHP==38);
    pos[2][0]=eye[2][0]=295.0;
    Medic(1,2);
    check(b[1].job==0 && b[1].move[0]<0.0);
    b[1]=clear;
    pos[1][0]=460.0;
    speed[1][0]=295.0;
    b[1].controlled=true;
    b[1].jumpEnd=now+0.05;
    Drive(1,0.0);
    Brake(1);
    check(b[1].edgeStops==1 && b[1].move[0]<0.0 && b[1].jumpEnd==0.0);
    check(LandingBand(1744.0,-32.0,-32.0));
    check(!LandingBand(1744.0,-32.0,-650.0));
    check(!LandingBand(167.0,0.0,1.0));
    check(!Descent(1,2));
    check(Magazine(101,Rotary)==-1 && Magazine(101,Flame)==-1);
    SimProp(101,"m_iClip1",255);
    check(Magazine(101,Pistol)==-1);
    b[1]=clear;
    role[1]=TFClass_Engineer;
    pos[1]=NULL_VECTOR;
    speed[1]=NULL_VECTOR;
    gun[1]=106;
    b[1].siteStarted=now;
    b[1].buildUntil=now+8.0;
    b[1].buildType=1;
    b[1].mode=1;
    pos[2][0]=eye[2][0]=920.0;
    check(Place(1,2,104,1,1));
    now+=0.32;
    check(Place(1,2,104,1,1) && Prop(103,"m_iObjectType")==1 && Prop(103,"m_iObjectMode")==1);
    gun[1]=103;
    now+=0.52;
    check(Place(1,2,104,1,1) && (b[1].keys&IN_ATTACK)!=0);
    b[1].keys=0;
    SimProp(103,"m_iObjectMode",0);
    now+=0.33;
    check(Place(1,2,104,1,1) && !(b[1].keys&IN_ATTACK) && b[1].weapon==EntIndexToEntRef(106));
    b[1]=clear;
    b[1].controlled=true;
    mainBoss[1]=true;
    hp[1]=3000;
    pos[1][2]=1477.0;
    pos[2][2]=0.0;
    check(Descent(1,2) && b[1].dropUntil>now);
    check(D2(pos[1],b[1].landing)>300.0);
    b[1].dropUntil=0.0;
    mainBoss[1]=false;
    check(!Descent(1,2));
    pos[1][2]=0.0;
    pos[1][0]=490.0;
    b[1].move[0]=420.0;
    int mask=IN_JUMP;
    SimProp(1,"m_vecAbsVelocity0",285.0);
    SimProp(1,"m_vecOrigin0",490.0);
    CheckLedge(1,now,mask);
    check(!(mask&IN_JUMP) && b[1].pulseStops==1 && b[1].move[0]==0.0);

    // Engine class reselection: respect pre-existing 0, restore only our write.
    Tactics fresh;
    b[1]=clear;
    tac[1]=fresh;
    classReeval=view_as<ConVar>(799);
    cvSpawnGuard=g_CvarEnable=view_as<ConVar>(1);
    ready=true;
    SimProp(1,"FF2mode",2);
    SimProp(1,"classReeval",1);
    SyncSpawnGuard(true);
    check(ownReeval && !classReeval.BoolValue && guardWrites==1);
    SyncSpawnGuard(true);
    check(guardWrites==1);
    SimProp(1,"FF2mode",1);
    SyncSpawnGuard(true);
    check(classReeval.BoolValue && !ownReeval);
    SimProp(1,"classReeval",0);
    SimProp(1,"FF2mode",2);
    SyncSpawnGuard(true);
    SyncSpawnGuard(false);
    check(!classReeval.BoolValue && !ownReeval);
    // Run-up, late acceleration, backward motion and cancellation.
    pos[1]=speed[1]=NULL_VECTOR;
    pos[2][0]=eye[2][0]=1000.0;
    mainBoss[1]=true;
    mainBoss[2]=false;
    cvRun=view_as<ConVar>(145.0);
    check(PrepareRun(1,2,false) && b[1].move[0]>400.0);
    float look[3];
    cap[1].charging=1;
    cap[1].button=IN_ATTACK2;
    cap[1].pitch=-58.0;
    cap[1].release=now+0.1;
    tac[1].runway=true;
    tac[1].runDeadline=now+0.4;
    mask=IN_ATTACK;
    ReleaseInput(1,now,mask,look);
    check(mask==IN_ATTACK2 && !tac[1].guided);
    SimProp(1,"m_vecVelocity0",-325.0);
    ReleaseInput(1,now+0.12,mask,look);
    check(mask==IN_ATTACK2 && !tac[1].guided);
    SimProp(1,"m_vecVelocity0",0.0);
    SimProp(1,"m_vecVelocity1",420.0);
    ReleaseInput(1,now+0.17,mask,look);
    check(mask==IN_ATTACK2 && !tac[1].guided);
    SimProp(1,"m_vecVelocity0",286.0);
    SimProp(1,"m_vecVelocity1",0.0);
    ReleaseInput(1,now+0.21,mask,look);
    check(mask==0 && tac[1].guided && look[0]<-20.0 && tac[1].launchSpeed>280.0);
    ReleaseInput(1,now+0.23,mask,look);
    check(tac[1].releases==1);
    now+=0.35;
    grounded[1]=false;
    speed[1][2]=770.0;
    Stop(1);
    FinishRun(1);
    check(tac[1].takeoffs==1 && !tac[1].guided && b[1].move[0]>400.0);
    grounded[1]=true;
    speed[1]=NULL_VECTOR;
    tac[1].runway=true;
    tac[1].lastCheck=now;
    cap[1].charging=1;
    SimProp(1,"m_vecVelocity0",4.0);
    ReleaseInput(1,now+0.18,mask,look);
    check(!cap[1].charging && tac[1].missed==1 && look[0]==0.0 && mask==0);
    cap[1].charging=2;
    cap[1].release=now+0.5;
    ReleaseInput(1,now+0.2,mask,look);
    check(mask==IN_ATTACK2);
    ReleaseInput(1,now+0.6,mask,look);
    check(!mask && tac[1].releases==1);
    cap[1].charging=0;
    b[1]=clear;
    tac[1]=fresh;
    cvEdges=view_as<ConVar>(1);
    pos[1][0]=462.0;
    b[1].stride=1.0;
    b[1].keys=IN_ATTACK;
    Drive(1,0.0);
    RegisterEdge(1,0.0,now);
    ResolveEdge(1);
    check(tac[1].bounces==1 && !tac[1].reroutes);
    RegisterEdge(1,0.0,now+0.04);
    check(tac[1].bounces==1);
    now+=0.35;
    RegisterEdge(1,0.0,now);
    ResolveEdge(1);
    check(tac[1].reroutes==1 && tac[1].evadeUntil>now && tac[1].edgeWaypoint[0]<512.0);
    check(FloatAbs(b[1].move[1])>220.0 && b[1].move[0]<5.0 && (b[1].keys&IN_ATTACK)!=0);
    float lateral=b[1].move[1];
    b[1].stride=-1.0;
    Drive(1,0.0);
    now+=0.15;
    ResolveEdge(1);
    check(b[1].move[1]*lateral>0.0 && tac[1].reroutes==1);
    Stop(1);
    ResolveEdge(1);
    check(!tac[1].evadeUntil);
    pos[1]=NULL_VECTOR;
    pos[1][2]=199.0;
    check(Descent(1,2) && D2(b[1].landing,pos[1])<295.0);
    b[1]=clear;
    tac[1]=fresh;
    mainBoss[1]=false;
    mainBoss[2]=true;
    pos[1]=NULL_VECTOR;
    role[1]=TFClass_Engineer;
    cvHigh=cvTeleport=view_as<ConVar>(1);
    SimProp(1,"stepZ",49.0);
    float spot[3]={117.0,0.0,49.0};
    check(VaultLane(pos[1],spot));
    check(ChooseSite(1,2,-1,2,0) && tac[1].topSite && b[1].buildGoal[2]==49.0);
    check(Place(1,2,-1,2,0) && b[1].jumpEnd>now && tac[1].vaults==1);
    check(GuideVault(1) && (b[1].keys&IN_DUCK)!=0);
    grounded[1]=false;
    check(GuideVault(1) && tac[1].vaultAir);
    grounded[1]=true;
    check(!GuideVault(1) && !tac[1].vaultUntil);
    CancelBuild(1,0.8);
    check(now<tac[1].noHigh);
    SimProp(1,"stepZ",80.0);
    spot[2]=80.0;
    check(!VaultLane(pos[1],spot));
    SimProp(1,"stepZ",0.0);
    check(NestScore(70.0,350.0,true,false,185.0)>NestScore(70.0,350.0,false,false,185.0));
    // No metal, ex. uid 4 in the field log. Check complete engineering policy.
    b[1]=clear;
    tac[1]=fresh;
    gun[1]=106;
    b[1].stride=1.0;
    sentries=1;
    sentry[0]=EntIndexToEntRef(104);
    SimProp(104,"m_hBuilder",1);
    SimProp(104,"m_iObjectType",2);
    SimProp(104,"m_iHealth",150);
    SimProp(104,"m_iMaxHealth",150);
    SimProp(104,"m_iUpgradeLevel",1);
    SimProp(1,"ammo3",0);
    check(Engineer(1,2,1000.0,true) && b[1].supply==ammo[0] && tac[1].metalGoal==100);
    SimProp(1,"ammo3",40);
    now+=0.15;
    check(Engineer(1,2,1000.0,true) && tac[1].metalGained==40 && StrEqual(b[1].state,"metal-recheck"));
    now+=0.2;
    check(Engineer(1,2,1000.0,true) && b[1].supply==ammo[0]);
    SimProp(1,"ammo3",120);
    now+=0.2;
    check(Engineer(1,2,1000.0,true) && b[1].buildType==0 && b[1].buildUntil>now && !tac[1].metalGoal);
    b[1]=clear;
    b[1].stride=1.0;
    dispensers=1;
    disp[0]=EntIndexToEntRef(110);
    SimProp(110,"m_hBuilder",1);
    SimProp(110,"m_iTeamNum",3);
    SimProp(110,"m_iHealth",150);
    SimProp(110,"m_iMaxHealth",150);
    SimProp(110,"m_iUpgradeLevel",1);
    SimProp(110,"m_vecOrigin0",-81.0);
    SimProp(1,"ammo3",0);
    now+=0.3;
    check(Engineer(1,2,1000.0,true) && tac[1].metalGoal==25 && b[1].supply==ammo[0]);
    ReleaseSupply(1,false);
    SimProp(110,"m_iAmmoMetal",40);
    now+=0.3;
    check(Engineer(1,2,1000.0,true) && b[1].supply==disp[0] && b[1].move[0]<0.0);
    SimProp(110,"m_vecOrigin0",-58.0);
    now+=0.12;
    check(Engineer(1,2,1000.0,true) && b[1].supply==disp[0] && StrEqual(b[1].state,"wait-dispenser"));
    SimProp(1,"ammo3",40);
    now+=0.3;
    check(Engineer(1,2,1000.0,true) && b[1].service==sentry[0] && (b[1].keys&IN_ATTACK)!=0);
    SimProp(104,"m_iUpgradeMetal",25);
    SimProp(1,"ammo3",15);
    now+=0.3;
    check(Engineer(1,2,1000.0,true) && tac[1].metalGoal==25);
    SimProp(1,"ammo3",125);
    SimProp(104,"m_iUpgradeLevel",2);
    now+=0.12;
    check(Engineer(1,2,1000.0,true) && tac[1].wrenchProgress>0 && b[1].service==sentry[0]);
    SimProp(104,"m_iUpgradeLevel",3);
    check(!CanImprove(104));
    now+=0.3;
    check(Engineer(1,2,1000.0,true) && b[1].buildType==1 && b[1].mode==1);
    check(D(pos[1],b[1].buildGoal)>400.0);
    teleporters=1;
    teleRefs[0]=EntIndexToEntRef(111);
    SimProp(111,"m_hBuilder",1);
    SimProp(111,"m_iObjectMode",1);
    SimProp(111,"m_iHealth",150);
    SimProp(111,"m_iMaxHealth",150);
    SimProp(111,"m_vecOrigin0",-510.0);
    now+=0.3;
    check(Engineer(1,2,1000.0,true) && b[1].buildType==1 && b[1].mode==0 && D(pos[1],b[1].buildGoal)<320.0);
    teleporters=2;
    teleRefs[1]=EntIndexToEntRef(112);
    SimProp(112,"m_hBuilder",1);
    SimProp(112,"m_iObjectMode",0);
    SimProp(112,"m_iState",2);
    SimProp(112,"m_iHealth",150);
    SimProp(112,"m_iMaxHealth",150);
    SimProp(112,"m_vecOrigin0",-101.0);
    pos[2][0]=eye[2][0]=330.0;
    check(Engineer(1,2,330.0,true) && StrEqual(b[1].state,"tele-escape"));
    SimProp(112,"m_iState",1);
    check(Engineer(1,2,330.0,true) && StrEqual(b[1].state,"eng-escape"));
    // Marker now beats a safe real call, even during an existing uber.
    b[1]=clear;
    tac[1]=fresh;
    gun[1]=105;
    role[1]=TFClass_Medic;
    team[4]=3;
    hp[4]=70;
    maxHP[4]=300;
    role[4]=TFClass_Heavy;
    alive[4]=true;
    callUntil[4]=now+7.0;
    pos[4][0]=eye[4][0]=-92.0;
    g_CvarMedicDanger=view_as<ConVar>(305.0);
    g_CvarMedicReviveRange=view_as<ConVar>(3600.0);
    SimProp(105,"m_bChargeRelease",1);
    SimProp(105,"m_hHealingTarget",4);
    ObserveMarkers();
    check(markerSeen==1 && markerHandle[3]==markers[0]);
    now+=0.25;
    Medic(1,2);
    check(b[1].job==markers[0] && tac[1].rescueBlock==0 && !reserved[4]);
    SimProp(105,"m_bChargeRelease",0);
    SimProp(105,"m_hHealingTarget",107);
    SimProp(107,"m_iHealth",48);
    ObserveMarkers();
    Medic(1,2);
    check(markerProgress==1 && b[1].job==markers[0] && (b[1].keys&IN_ATTACK)!=0);
    SimProp(107,"m_vecOrigin0",565.0);
    SimProp(105,"m_hHealingTarget",-1);
    pos[2][0]=eye[2][0]=965.0;
    now+=0.13;
    Medic(1,2);
    check(b[1].job==markers[0] && b[1].move[0]>0.0 && tac[1].rescueStand[0]<512.0);
    pos[2][0]=eye[2][0]=270.0;
    now+=0.14;
    Medic(1,2);
    check(tac[1].rescueBlock==2 && b[1].job!=markers[0]);
    pos[2][0]=eye[2][0]=965.0;
    revives=0;
    ObserveMarkers();
    Medic(1,2);
    check(markerGone==1 && markerAge>0.0 && !markerHandle[3]);
    check(tac[1].rescueBlock==1 && b[1].job==4 && reserved[4]==1);
    b[1]=clear;
    tac[1]=fresh;
    role[1]=TFClass_Soldier;
    alive[4]=false;
    gun[1]=113;
    SimProp(1,"slot0",113);
    SimProp(113,"m_hOwner",1);
    SimProp(113,"m_iPrimaryAmmoType",1);
    SimProp(113,"m_iClip1",3);
    SimProp(1,"ammo1",0);
    pos[1][2]=195.0;
    eye[1][2]=257.0;
    Merc(1,2);
    check(StrEqual(b[1].state,"overwatch") && (b[1].keys&IN_ATTACK)!=0 && D2(b[1].move,NULL_VECTOR)==0.0);
    SimProp(113,"m_iClip1",1);
    now+=0.13;
    check(Restock(1,2,985.0,true) && b[1].supplyType==GET_AMMO);
    // Stop on the pad long enough to enter SENDING, give up if reserved.
    tac[1]=fresh;
    b[1]=clear;
    pos[1]=NULL_VECTOR;
    eye[1][2]=62.0;
    pos[1][0]=-98.0;
    pos[2][0]=eye[2][0]=140.0;
    SimProp(112,"m_iState",2);
    Drive(1,0.0);
    check(EscapePad(1,2,112,111) && !D2(b[1].move,NULL_VECTOR) && tac[1].padHold>now);
    SimProp(112,"m_iState",3);
    now+=0.12;
    check(EscapePad(1,2,112,111) && !D2(b[1].move,NULL_VECTOR));
    SimProp(112,"m_iState",2);
    now+=1.2;
    check(!EscapePad(1,2,112,111) && tac[1].padRest>now);
    // Filter repeated failed supplies, including failed alternatives.
    b[1].supply=ammo[0];
    b[1].supplyType=GET_METAL;
    ReleaseSupply(1,true);
    b[1].supply=disp[0];
    b[1].supplyType=GET_METAL;
    ReleaseSupply(1,true);
    check(MetalBlocked(1,ammo[0]) && MetalBlocked(1,disp[0]));
    now+=11.0;
    check(!MetalBlocked(1,ammo[0]) && !MetalBlocked(1,disp[0]));
    // A second small pickup on a long round trip, then return to work.
    b[1]=clear;
    tac[1]=fresh;
    pos[1][0]=-321.0;
    SimProp(108,"m_vecOrigin0",-150.0);
    SimProp(104,"m_iUpgradeLevel",2);
    SimProp(1,"ammo3",40);
    role[1]=TFClass_Engineer;
    pos[2][0]=eye[2][0]=1000.0;
    tac[1].collectUntil=now+3.5;
    tac[1].metalGoal=25;
    check(Engineer(1,2,1321.0,true) && b[1].supply==ammo[0] && tac[1].metalGoal==120);
    SimProp(1,"ammo3",120);
    now+=0.3;
    check(Engineer(1,2,1321.0,true) && b[1].service==sentry[0] && !tac[1].metalGoal);
    // A far marker with a straight, supported route, no graph.
    b[1]=clear;
    tac[1]=fresh;
    role[1]=TFClass_Medic;
    revives=1;
    gun[1]=105;
    SimProp(107,"m_vecOrigin0",-1580.0);
    Medic(1,2);
    check(b[1].job==markers[0] && b[1].move[0]<0.0 && tac[1].rescueBlock==0);
    SimProp(107,"m_vecOrigin0",-4580.0);
    Medic(1,2);
    check(b[1].job!=markers[0] && tac[1].rescueBlock==6);
    // Same release path as the real user command, using simulated elapsed time.
    b[1]=clear;
    tac[1]=fresh;
    now=12.0;
    mainBoss[1]=true;
    mainBoss[2]=false;
    grounded[1]=true;
    b[1].controlled=b[1].boss=true;
    b[1].valid=12.33;
    b[1].team=3;
    cap[1].button=IN_ATTACK2;
    cap[1].charging=1;
    cap[1].release=11.95;
    cap[1].until=12.29;
    tac[1].runway=true;
    tac[1].lastCheck=11.97;
    tac[1].runDeadline=12.19;
    tac[1].runAngle=0.0;
    cap[1].yaw=0.0;
    cap[1].pitch=-58.0;
    Drive(1,0.0);
    float commandVel[3];
    SimProp(1,"m_vecVelocity0",165.0);
    SimProp(1,"m_vecVelocity1",-370.0);
    check(Cmd(1,mask,commandVel,look)==Plugin_Changed && (mask&IN_ATTACK2)!=0 && commandVel[0]>400.0);
    SimProp(1,"m_vecVelocity0",310.0);
    SimProp(1,"m_vecVelocity1",0.0);
    check(Cmd(1,mask,commandVel,look)==Plugin_Changed && !(mask&IN_ATTACK2) && look[0]<-20.0 && commandVel[0]>400.0 && (mask&IN_FORWARD)!=0);
}

// Simulated controllers, FF2R round boundaries and geometry for 0.5.0.
void FreshBot()
{
    Pilot newPilot; pilot[1]=newPilot;
    ClearReflex(1);
    Workshop crew; shop[1]=crew;
    Intent data;
    job6[1]=data;
    Actions action;
    Brain clean;
    Tactics empty;
    Powers nothing;
    act[1]=action;
    b[1]=clean;
    b[1].controlled=true;
    b[1].stride=1.0;
    b[1].target=2;
    b[1].team=3;
    b[1].valid=now+0.4;
    tac[1]=empty;
    cap[1]=nothing;
    remain[1]=navEdge[1]=pathGoal[1]=0;
    nextPlan[1]=0.0;
    grounded[1]=grounded[2]=alive[1]=alive[2]=true;
    pos[1]=eye[1]=pos[2]=eye[2]=speed[1]=speed[2]=NULL_VECTOR;
    eye[1][2]=eye[2][2]=63.0;
    pos[2][0]=eye[2][0]=945.0;
    team[1]=3;
    team[2]=2;
    hp[1]=maxHP[1]=150;
    mainBoss[1]=minion[1]=false;
    mainBoss[2]=true;
    minionType[1]=0;
    role[1]=TFClass_Medic;
    role[2]=TFClass_Soldier;
    alive[3]=alive[4]=false;
    boxes=sentries=dispensers=teleporters=kits=revives=0;
    SimProp(1,"m_vecOrigin0",0.0);
    SimProp(1,"stepZ",0.0);
    SimProp(1,"screen",0);
    SimProp(1,"shelf",0);
    SimProp(1,"slot0",100);
    SimProp(1,"slot1",101);
    SimProp(1,"slot2",106);
    SimProp(101,"m_iClip1",12);
    SimProp(1,"ammo2",85);
    SimProp(1,"ammo1",32);
    SimProp(1,"ammo3",0);
    SimProp(1,"m_hActiveWeapon",101);
    gun[1]=101;
    activeRule[1]=-1;
    pathOK[1]=false;
}
void RevisionFive()
{
    now=35.0;
    cvLoopTime=view_as<ConVar>(4.6);
    cvSync=cvCrossbow=cvRoster=cvMinions=view_as<ConVar>(1);
    cvScrap=view_as<ConVar>(1250.0);
    cvPerch=view_as<ConVar>(1350.0);
    cvRoam=view_as<ConVar>(0.74);
    cvBudget=view_as<ConVar>(3);
    ClearGraph();
    FreshBot();
    TFClassType ordered[]={TFClass_Medic,TFClass_Engineer,TFClass_Heavy,TFClass_DemoMan,TFClass_Soldier,TFClass_Scout,TFClass_Pyro,TFClass_Sniper};
    for (int x;x<16;x++)
    {
        check(RoleAt(x,false,1)==ordered[x%8] && RoleAt(x,true,1)==ordered[(x+1)%8]);
        check(RoleAt(x,true,2)==ordered[x%8] && RoleAt(x,true,1)!=TFClass_Spy);
    }
    check(RoleAt(0,true,0)==TFClass_Unknown);
    SimProp(1,"rosterSim",1);
    SimProp(1,"FF2mode",2);
    SimProp(2,"isEnemy",1);
    SimProp(2,"bossData",3);
    SimProp(1,"m_iClass",TFClass_Spy);
    SimProp(4,"isBot",1);
    AssignBots(true);
    check(Prop(1,"m_iDesiredPlayerClass")==view_as<int>(TFClass_Medic) && TF2_GetPlayerClass(1)==TFClass_Spy);
    check(Prop(4,"m_iDesiredPlayerClass")==view_as<int>(TFClass_Engineer));
    check(!Prop(2,"m_iDesiredPlayerClass") && !Prop(3,"m_iDesiredPlayerClass"));
    AssignBots(false);
    check(TF2_GetPlayerClass(1)==TFClass_Medic && Prop(1,"regen")==1);
    AssignBots(false);
    check(Prop(1,"regen")==1 && !Prop(2,"regen"));
    SimProp(2,"isBot",1);
    AssignBots(false);
    check(TF2_GetPlayerClass(1)==TFClass_Engineer && TF2_GetPlayerClass(4)==TFClass_Heavy && !Prop(2,"regen"));
    SimProp(4,"isMinion",1);
    SimProp(2,"isBot",0);
    AssignBots(false);
    check(TF2_GetPlayerClass(1)==TFClass_Medic && TF2_GetPlayerClass(4)==TFClass_Heavy);
    SimProp(4,"isBot",0);
    SimProp(4,"isMinion",0);
    SimProp(1,"slot0",116);
    SimProp(1,"slot1",105);
    itemAPI=true;
    SimProp(1,"itemFail",1);
    EquipMedic(1);
    check(GetPlayerWeaponSlot(1,0)==116 && GetPlayerWeaponSlot(1,1)==105);
    SimProp(1,"itemFail",0);
    SimProp(1,"equipFail",1);
    now+=3.0;
    EquipMedic(1);
    check(GetPlayerWeaponSlot(1,0)==116 && Prop(114,"removed")==1);
    SimProp(1,"equipFail",0);
    now+=3.0;
    EquipMedic(1);
    check(GetPlayerWeaponSlot(1,0)==114 && Crossbow(114) && Prop(114,"m_iItemDefinitionIndex")==305 && Prop(116,"removed")==1);
    check(GetPlayerWeaponSlot(1,1)==105);
    now+=3.0;
    EquipMedic(1);
    check(act[1].weaponChanges==3);
    FreshBot();
    SimProp(1,"slot0",116);
    SimProp(1,"slot1",105);
    SimProp(1,"isMinion",1);
    EquipMedic(1);
    check(act[1].weaponChanges==0 && GetPlayerWeaponSlot(1,0)==116);
    SimProp(1,"isMinion",0);
    SimProp(1,"slot0",114);
    SimProp(114,"m_iClip1",1);
    SimProp(114,"m_iPrimaryAmmoType",1);
    alive[4]=true;
    team[4]=3;
    pos[4][0]=eye[4][0]=-842.0;
    eye[4][2]=64.0;
    grounded[4]=true;
    hp[4]=70;
    maxHP[4]=300;
    callUntil[4]=now+4.0;
    gun[1]=105;
    Medic(1,2);
    check(b[1].weapon==EntIndexToEntRef(114) && act[1].boltTarget==4 && !(b[1].keys&IN_ATTACK));
    now+=0.65;
    gun[1]=114;
    Medic(1,2);
    check((b[1].keys&IN_ATTACK)!=0 && act[1].boltShots==1 && StrEqual(b[1].state,"heal-bolt"));
    check(!DistantHeal(1,0));
    now+=2.0;
    hp[4]=295;
    check(!DistantHeal(1,0));
    hp[4]=105;
    check(!DistantHeal(1,4));
    revives=1;
    markers[0]=EntIndexToEntRef(107);
    SimProp(107,"m_vecOrigin0",211.0);
    SimProp(105,"m_hHealingTarget",-1);
    b[1].keys=0;
    Medic(1,2);
    check(b[1].job==markers[0] && b[1].weapon==EntIndexToEntRef(105) && act[1].boltShots==1);
    FreshBot();
    // Force an actual view drift of 180 degrees, then verify correction
    // without changing the direction of the movement request.
    mainBoss[1]=b[1].boss=true;
    mainBoss[2]=false;
    pos[2][0]=eye[2][0]=64.0;
    SimProp(1,"eye2",63.0);
    SimProp(2,"eye2",63.0);
    SimProp(2,"eye0",64.0);
    SimProp(1,"angles1",180.0);
    gun[1]=106;
    Drive(1,3.14159265);
    check(Attack(1,2,64.0,true,true)==Melee);
    float view[3];
    int mask=b[1].keys;
    ViewCommand(1,now,mask,view);
    check(AngleError(-179.0,179.0)<2.1 && AngleError(180.0,0.0)>179.9);
    check(act[1].corrections==1 && !(mask&IN_ATTACK) && FloatAbs(view[1])<1.0 && b[1].move[0]<-400.0);
    mask=b[1].keys;
    ViewCommand(1,now+0.1,mask,view);
    check((mask&IN_ATTACK)!=0 && act[1].corrections==1);
    SimProp(2,"eye0",-65.0);
    ViewCommand(1,now+0.2,mask,view);
    check(FloatAbs(view[1])>178.0 && !(mask&IN_ATTACK));
    SimProp(2,"eye0",315.0);
    mask=b[1].keys;
    ViewCommand(1,now+0.3,mask,view);
    check(!(mask&IN_ATTACK));
    FreshBot();
    // The old 42 HU test never failed here. Every sample moves >130 HU.
    bool alarm;
    for (int a;a<14;a++)
    {
        float phi=float(a)*1.57;
        pos[1][0]=Cosine(phi)*116.0;
        pos[1][1]=Sine(phi)*116.0;
        now+=0.4;
        if (NoProgress(1,700.0,false)) alarm=true;
    }
    check(alarm);
    FreshBot();
    alarm=false;
    for (int a;a<18;a++)
    {
        pos[1][1]=float(a)*72.0;
        now+=0.4;
        if (NoProgress(1,1800.0-float(a)*72.0,false)) alarm=true;
    }
    check(!alarm);
    FreshBot();
    alarm=false;
    for (int a;a<16;a++)
    {
        now+=0.4;
        if (NoProgress(1,900.0,a%4==0)) alarm=true;
    }
    check(!alarm);
    FreshBot();
    role[1]=TFClass_Soldier;
    SimProp(1,"screen",1);
    check(!Visible(1,2));
    float lane[3];
    check(FiringLane(1,2,LANE_BREAK,lane));
    check(FloatAbs(lane[1])>120.0 && lane[0]<512.0);
    bool escape;
    for (int a;a<15;a++)
    {
        now+=0.4;
        Stop(1);
        if (BreakLoop(1)) { escape=true; break; }
    }
    check(escape && act[1].recoveries==1 && D2(b[1].move,NULL_VECTOR)>0.0);
    FreshBot();
    role[1]=TFClass_Soldier;
    SimProp(1,"shelf",1);
    pos[1][2]=180.0;
    eye[1][2]=243.0;
    check(ShelfExit(1,2) && b[1].landing[2]==0.0 && b[1].move[0]>0.0);
    act[1].stepAway=b[1].dropUntil;
    check(GuideShelf(1));
    pos[1][2]=0.0;
    check(!GuideShelf(1) && !b[1].dropUntil);
    pos[1][2]=180.0;
    role[1]=TFClass_Medic;
    check(!ShelfExit(1,2));
    FreshBot();
    minionType[1]=1;
    minion[1]=true;
    act[1].summon=Summoned(1);
    check(act[1].summon && ControlledRole(1));
    check(SummonTarget(1)==2);
    pos[2][0]=eye[2][0]=316.0;
    MinionTurn(1);
    check(act[1].focus==2 && (b[1].keys&IN_ATTACK)!=0 && StrEqual(b[1].state,"minion-fire"));
    SimProp(1,"screen",1);
    b[1].keys=0;
    MinionTurn(1);
    check(b[1].walk && D2(b[1].move,NULL_VECTOR)>0.0 && !(b[1].keys&IN_ATTACK));
    minionType[1]=2;
    check(!Summoned(1) && !ControlledRole(1));
    FreshBot();
    mainBoss[2]=false;
    mainBoss[3]=alive[3]=true;
    team[3]=3;
    check(Summoned(1));
    act[1].summon=true;
    check(SummonTarget(1)==2);
    FreshBot();
    role[1]=TFClass_Sniper;
    SimProp(1,"slot0",115);
    SimProp(115,"m_hOwner",1);
    gun[1]=115;
    pos[2][0]=eye[2][0]=459.0;
    check(SniperTurn(1,2,459.0,true,Rifle) && b[1].move[0]<0.0);
    check(SniperTurn(1,2,1450.0,true,Rifle) && D2(b[1].move,NULL_VECTOR)==0.0);
    check(LaneUtility(LANE_SNIPER,1380.0,75.0,500.0,true,1350.0)>LaneUtility(LANE_SNIPER,610.0,200.0,320.0,true,1350.0));
    FreshBot();
    role[1]=TFClass_Engineer;
    sentries=1;
    sentry[0]=EntIndexToEntRef(104);
    SimProp(104,"m_iUpgradeLevel",1);
    SimProp(104,"m_bBuilding",1);
    SimProp(1,"ammo3",70);
    SimProp(108,"m_fEffects",0);
    SimProp(108,"m_vecOrigin0",212.0);
    boxes=1;
    ammo[0]=EntIndexToEntRef(108);
    check(Engineer(1,2,945.0,true) && StrEqual(b[1].state,"get-metal") && b[1].supply==ammo[0]);
    check((b[1].keys&IN_ATTACK)==0 && act[1].focus==0 && act[1].boxTrips==1 && b[1].move[0]>0.0);
    now+=0.2;
    SimProp(104,"m_bBuilding",0);
    SimProp(1,"ammo3",110);
    check(Engineer(1,2,945.0,true) && b[1].buildType==0 && b[1].buildUntil>now);
    dispensers=1;
    disp[0]=EntIndexToEntRef(110);
    SimProp(110,"m_iAmmoMetal",0);
    SimProp(1,"ammo3",0);
    b[1].buildUntil=b[1].nextSupply=0.0;
    now+=0.4;
    check(Engineer(1,2,945.0,true) && b[1].supply==ammo[0] && act[1].boxTrips==2);
    now+=3.2;
    float boxPos[3];
    check(ObjPos(ammo[0],boxPos) && SupplyStalled(1,boxPos));
    check(Engineer(1,2,945.0,true) && MetalBlocked(1,ammo[0]) && act[1].supplyFailures==1);
    now+=0.4;
    boxes=2;
    ammo[1]=EntIndexToEntRef(117);
    SimProp(117,"m_vecOrigin0",-260.0);
    check(Engineer(1,2,945.0,true) && b[1].supply==ammo[1] && (b[1].move[0]<0.0 || (pilot[1].around>0 && FloatAbs(b[1].move[1])>200.0)));
    SimProp(1,"ammo3",125);
    SimProp(104,"m_vecOrigin0",72.0);
    gun[1]=106;
    b[1].keys=0;
    now+=0.13;
    check(Engineer(1,2,945.0,true) && (b[1].keys&IN_ATTACK)!=0 && b[1].move[0]>0.0);
    SimProp(104,"m_vecOrigin0",51.0);
    SimProp(104,"m_iUpgradeMetal",50);
    SimProp(1,"ammo3",100);
    now+=0.15;
    check(Engineer(1,2,945.0,true) && tac[1].wrenchProgress>0 && act[1].workGrace>now);
    check(!EscapeProject(1,104,110,-1,-1));
    SimProp(104,"m_iUpgradeLevel",2);
    now+=6.3;
    // New priority in 0.6.0. Finish a standard level 3 before the exit.
    check(!EscapeProject(1,104,110,-1,-1));
    SimProp(104,"m_iUpgradeLevel",3);
    check(EscapeProject(1,104,110,-1,-1));
    check(Engineer(1,2,945.0,true) && b[1].mode==1 && b[1].buildType==1);

    // A detour can be preempted. A sniper should not stay on a supply
    // run when a visible boss closes the gap to 459 units.
    FreshBot();
    role[1]=TFClass_Sniper;
    SimProp(1,"slot0",115);
    gun[1]=115;
    hp[1]=30;
    boxes=1;
    ammo[0]=EntIndexToEntRef(108);
    pos[2][0]=eye[2][0]=459.0;
    act[1].escapeUntil=now+2.0;
    act[1].escapeTo[0]=322.0;
    check(!BreakLoop(1) && act[1].escapeUntil==0.0);
    Merc(1,2);
    check(b[1].move[0]<0.0 && StrEqual(b[1].state,"sniper-distance"));
    check(!ImmediateThreat(1,2,1020.0,true));
    role[1]=TFClass_Engineer;
    check(ImmediateThreat(1,2,393.0,true) && !ImmediateThreat(1,2,601.0,true));
    role[1]=TFClass_Medic;
    check(ImmediateThreat(1,2,422.0,true));
    FreshBot();
    float markerSpot[3],standOne[3],standTwo[3];
    int marker=EntIndexToEntRef(107);
    markerSpot[0]=-410.0;
    markerSpot[2]=32.0;
    check(RescueStand(1,2,marker,107,markerSpot,standOne,1700.0));
    now+=4.9;
    check(RescueStand(1,2,marker,107,markerSpot,standTwo,1700.0));
    check(act[1].standChanges==1 && D2(standOne,standTwo)>=122.0 && tac[1].standRef==marker);
    pos[1][0]=-110.0;
    now+=4.9;
    RescueProgress(1,marker,markerSpot);
    check(act[1].standChanges==1);
    FreshBot();
    role[1]=TFClass_Sniper;
    float sniperLane[3];
    check(FiringLane(1,2,LANE_SNIPER,sniperLane) && D(pos[2],sniperLane)>765.0);
    // The safety filters reject a drop to the void and the Medic stays put.
    FreshBot();
    role[1]=TFClass_Soldier;
    pos[1][2]=480.0;
    eye[1][2]=543.0;
    check(!ShelfExit(1,2));
    mainBoss[1]=true;
    hp[1]=7100;
    pos[1][2]=650.0;
    check(!ShelfExit(1,2));
    FreshBot();
    act[1].summon=true;
    minion[1]=true;
    mainBoss[2]=false;
    check(EnemyBoss(2)==1 && !EnemyBoss(2,true));
    role[1]=TFClass_Soldier;
    mainBoss[3]=alive[3]=true;
    team[3]=3;
    pos[3][0]=-700.0;
    check(EnemyBoss(2,true)==3 && EnemyBoss(2)==1);
    minionType[2]=2;
    check(!SummonTarget(1));
}

// 0.6.0. Recreate the two different "pistols", real FF2 charge access
// and spell selection. The synthetic config follows the supplied character.
ConfigData Subsection(int root,const char[] label,int handle)
{
    PackVal v;
    v.tag=KeyValType_Section;
    v.cfg=view_as<ConfigMap>(handle);
    v.size=1;
    view_as<StringMap>(root).SetArray(label,v,sizeof(v));
    return view_as<ConfigData>(handle);
}
void RevisionSix()
{
    now=500.0;
    ClearGraph();
    FreshBot();
    role[1]=TFClass_Scout;
    mainBoss[1]=b[1].boss=true;
    mainBoss[2]=false;
    SimProp(1,"slot0",118);
    SimProp(1,"slot1",101);
    SimProp(1,"slot2",102);
    SimProp(1,"ammo1",0);
    SimProp(1,"ammo2",36);
    SimProp(118,"m_hOwner",1);
    SimProp(118,"m_iClip1",225);
    SimProp(118,"m_iItemDefinitionIndex",200);
    SimProp(101,"m_iClip1",12);
    SimProp(101,"m_iItemDefinitionIndex",209);
    SimProp(101,"m_iPrimaryAmmoType",2);
    SimProp(1,"m_hMyWeapons4",118);
    SimProp(1,"m_hMyWeapons5",101);
    SimProp(1,"m_hMyWeapons6",102);
    gun[1]=118;
    int w;
    check(SelectWeapon(1,951.0,true,w)==Pistol && w==118); // why 0.5 could equip it
    BossData cfg=view_as<BossData>(20);
    ConfigData a=Subsection(20,"special_razorback_shield",21);
    a.SetBool("secondary",false);
    a=Subsection(20,"rage_ability_management",22);
    a.SetInt("slot",0);
    Subsection(22,"spells",23);
    a=Subsection(20,"special_wall_jump",24);
    a.SetBool("double",true);
    a=Subsection(20,"rage_random_slot",25);
    a.SetInt("slot",10);
    a.SetInt("low",13);
    a.SetInt("high",15);
    a=Subsection(20,"rage_new_weapon_13",26);
    a.SetInt("slot",13);
    a=Subsection(20,"rage_dodge_hitscan",27);
    a.SetInt("slot",11);
    a=Subsection(20,"rage_weapon_steal",28);
    a.SetInt("slot",12);
    ConfigData s=Subsection(23,"spell0",29);
    s.SetInt("cast_low",10);
    s.SetFloat("cost",100.0);
    s.SetBool("consume",true);
    ConfigData dodge=Subsection(23,"spell1",30);
    dodge.SetInt("cast_low",11);
    dodge.SetInt("flags",2);
    dodge.SetFloat("cost",50.0);
    dodge.SetFloat("cooldown",33.25);
    a=Subsection(23,"spell2",31);
    a.SetInt("cast_low",12);
    a.SetInt("flags",1);
    a.SetFloat("cost",75.0);
    a.SetFloat("cooldown",30.0);
    cap[1].ams=cap[1].wall=true;
    GearProfile(1,cfg);
    check(job6[1].shield && job6[1].wallReset && !job6[1].offhand);
    check(job6[1].backup==10 && job6[1].dodge==11 && job6[1].disarm==12);
    check(ShieldMeter(1,118) && !ShieldMeter(1,101));
    check(GunLeft(1)==48);
    check(SelectWeapon(1,951.0,true,w)==Pistol && w==101);
    gun[1]=101;
    b[1].keys=0;
    check(Attack(1,2,945.0,true,true)==Pistol && (b[1].keys&IN_ATTACK) && act[1].focus==2);
    check(SelectWeapon(1,53.0,true,w)==Melee && w==102);
    SimProp(101,"m_iClip1",0);
    check(SelectWeapon(1,831.0,true,w)==Pistol && w==101);
    b[1].keys=0;
    Attack(1,2,831.0,true,true);
    check(!(b[1].keys&IN_RELOAD) && (b[1].keys&IN_ATTACK));
    SimProp(1,"ammo2",0);
    check(GunLeft(1)==0 && SelectWeapon(1,831.0,true,w)==Melee && w==102);
    gun[2]=100;
    cvSpells=view_as<ConVar>(1);
    cfg.SetCharge(0,99.0);
    Cast(1,cfg,true,false,945.0);
    check(!Prop(1,"casts") && cfg.GetCharge(0)==99.0);
    cfg.SetCharge(0,100.0);
    now+=1.0;
    Cast(1,cfg,true,false,945.0);
    check(Prop(1,"cast")==10 && Prop(1,"casts")==1 && cfg.GetCharge(0)==0.0);
    check(!b[1].weapon && !act[1].focus);
    now+=3.0;
    SimProp(101,"m_iClip1",12);
    SimProp(1,"ammo2",36);
    job6[1].bulletAt=now;
    cfg.SetCharge(0,50.0);
    Cast(1,cfg,true,false,945.0);
    check(Prop(1,"cast")==11 && Prop(1,"casts")==2 && cfg.GetCharge(0)==0.0);
    check(dodge.GetFloat("delayfor")>now+33.0);
    now+=3.0;
    job6[1].bulletAt=now;
    cfg.SetCharge(0,75.0);
    Cast(1,cfg,true,false,945.0);
    check(Prop(1,"casts")==2 && cfg.GetCharge(0)==75.0);
    now+=0.65;
    pos[2][0]=eye[2][0]=363.0;
    Cast(1,cfg,true,false,363.0);
    check(Prop(1,"cast")==12 && Prop(1,"casts")==3 && cfg.GetCharge(0)==0.0);
    // A ceiling between the players. Walk past the overhang, jump, approach
    // a world wall, and request another jump with the real pistol selected.
    pos[2][0]=eye[2][0]=15.0;
    pos[2][2]=193.0;
    eye[2][2]=256.0;
    SimProp(1,"book",1);
    cvAir=view_as<ConVar>(2);
    check(!Visible(1,2) && !RoomAbove(pos[1],193.0));
    check(ClimbTurn(1,2,false,194.0) && StrEqual(b[1].state,"seek-opening"));
    check(!job6[1].takeoff && D2(job6[1].runway,pos[1])>120.0 && D2(b[1].move,NULL_VECTOR)>20.0);
    pos[1]=job6[1].runway;
    eye[1]=pos[1];
    eye[1][2]+=63.0;
    now+=0.45;
    check(ClimbTurn(1,2,true,240.0) && b[1].jumpEnd>now);
    now+=0.34;
    pos[1][2]=52.0;
    eye[1][2]+=52.0;
    grounded[1]=false;
    SimProp(1,"wall",1);
    b[1].keys=0;
    check(Attack(1,2,240.0,true,true)==Pistol && (b[1].keys&IN_ATTACK));
    check(ClimbTurn(1,2,true,240.0) && job6[1].rebounds==1 && b[1].jumpEnd>now);
    check(!ShieldMeter(1,101) && b[1].weapon==EntIndexToEntRef(101));
    now+=0.32;
    pos[1][2]=187.0;
    grounded[1]=true;
    check(!ClimbTurn(1,2,true,145.0) && job6[1].climbsOK==1);
    SimProp(1,"book",0);
    SimProp(1,"wall",0);
    FreshBot();
    role[1]=TFClass_Soldier;
    SimProp(1,"crawl",1);
    check(!Detour(1) && ShortStep(1,2) && job6[1].low);
    check(BreakLoop(1) && (b[1].keys&IN_DUCK)!=0 && StrEqual(b[1].state,"short-step"));
    SimProp(1,"crawl",0);

    // Hostage, 110 metal, level one, previous goal unreachable. Relative
    // positions are synthetic. Walk intentionally frozen for > site timeout.
    FreshBot();
    role[1]=TFClass_Engineer;
    SimProp(104,"m_iHealth",150);
    SimProp(104,"m_iMaxHealth",150);
    SimProp(104,"m_iObjectType",2);
    SimProp(104,"m_bBuilding",0);
    SimProp(104,"m_iUpgradeLevel",1);
    SimProp(104,"m_iUpgradeMetal",0);
    SimProp(104,"m_iAmmoShells",125);
    SimProp(104,"m_iAmmoRockets",0);
    SimProp(104,"m_hBuilder",1);
    SimProp(104,"m_vecOrigin0",53.0);
    SimProp(1,"ammo3",110);
    sentries=1;
    sentry[0]=EntIndexToEntRef(104);
    b[1].buildGoal[0]=195.0;
    b[1].siteStarted=now;
    b[1].buildUntil=now+8.4;
    b[1].buildType=0;
    check(Engineer(1,2,945.0,true) && StrEqual(b[1].state,"build-site"));
    float original=job6[1].deadline;
    for (int k;k<19;k++)
    {
        now+=0.12;
        b[1].keys=b[1].locked=b[1].weapon=0;
        act[1].focus=0;
        act[1].lastDamage=now;
        Engineer(1,2,945.0,true);
        check(job6[1].deadline==original && !BreakLoop(1));
    }
    now+=0.25;
    gun[1]=106;
    b[1].keys=0;
    check(Engineer(1,2,945.0,true) && job6[1].rejected==1 && b[1].buildUntil==0.0);
    check(b[1].service==sentry[0] && (b[1].keys&IN_ATTACK) && StrEqual(b[1].state,"repair-upgrade"));
    now+=1.88;
    b[1].keys=0;
    check(Engineer(1,2,945.0,true) && job6[1].quick==1 && StrEqual(b[1].state,"build-dispenser"));
    check(D(pos[1],b[1].buildGoal)==0.0 && b[1].buildType==0 && !b[1].mode);
    now+=0.2;
    check(Engineer(1,2,945.0,true) && b[1].attempts==1 && Prop(103,"m_iObjectType")==0);
    now+=0.32;
    gun[1]=103;
    check(Engineer(1,2,945.0,true) && (b[1].keys&IN_ATTACK) && StrEqual(b[1].state,"place-confirm"));
    // Station now exists. The HUD could show 100% health yet 0 rounds.
    FreshBot();
    sentries=dispensers=boxes=1;
    ammo[0]=EntIndexToEntRef(108);
    disp[0]=EntIndexToEntRef(110);
    SimProp(108,"m_fEffects",0);
    SimProp(108,"m_vecOrigin0",-241.0);
    SimProp(110,"m_iAmmoMetal",0);
    SimProp(110,"m_vecOrigin0",-74.0);
    role[1]=TFClass_Engineer;
    SimProp(104,"m_iUpgradeLevel",3);
    SimProp(104,"m_iAmmoShells",0);
    SimProp(104,"m_iAmmoRockets",1);
    check(NeedsRounds(1,104,true) && !NeedsRepair(104) && !CanImprove(104));
    check(Engineer(1,2,945.0,true) && b[1].supply==ammo[0] && b[1].move[0]<0.0 && b[1].supplyType==GET_METAL);
    now+=0.35;
    SimProp(1,"ammo3",70);
    b[1].keys=0;
    gun[1]=106;
    check(Engineer(1,2,945.0,true) && b[1].service==sentry[0] && (b[1].keys&IN_ATTACK) && !b[1].supply);
    check(StrEqual(b[1].state,"sentry-refill"));
    now+=0.85;
    SimProp(104,"m_iAmmoShells",40);
    SimProp(104,"m_iAmmoRockets",9);
    SimProp(1,"ammo3",14);
    check(Engineer(1,2,945.0,true) && job6[1].fills==1);
    SimProp(104,"m_iAmmoShells",180);
    SimProp(104,"m_iAmmoRockets",4);
    check(NeedsRounds(1,104,false) && !NeedsRounds(1,104,true));
    SimProp(104,"m_iAmmoRockets",20);
    check(!NeedsRounds(1,104,false));
    // A low-level nest must remain on upgrades even after 17 seconds.
    SimProp(104,"m_iUpgradeLevel",2);
    now+=21.0;
    check(!EscapeProject(1,104,110,-1,-1));
    SimProp(1,"ammo3",125);
    check(Engineer(1,2,945.0,true) && b[1].service==sentry[0]);
    now+=0.91;
    SimProp(1,"ammo3",100);
    SimProp(104,"m_iUpgradeMetal",25);
    check(Engineer(1,2,945.0,true) && job6[1].resupplies==1);
    SimProp(104,"m_iUpgradeLevel",3);
    now+=0.2;
    check(Engineer(1,2,945.0,true) && b[1].buildType==1 && b[1].mode==1 && D(pos[1],b[1].buildGoal)>420.0);
    // Supply priority for all eight mercenary roles.
    TFClassType roles[]={TFClass_Soldier,TFClass_Heavy,TFClass_DemoMan,TFClass_Pyro,TFClass_Scout,TFClass_Sniper,TFClass_Medic,TFClass_Engineer};
    cvHealth=view_as<ConVar>(0.60);
    SimProp(109,"m_vecOrigin0",-232.0);
    SimProp(109,"m_fEffects",0);
    SimProp(109,"m_iTeamNum",0);
    SimProp(108,"m_vecOrigin0",211.0);
    SimProp(108,"m_fEffects",0);
    SimProp(108,"m_iTeamNum",0);
    SimProp(100,"m_iPrimaryAmmoType",1);
    SimProp(100,"m_iClip1",1);
    SimProp(113,"m_iPrimaryAmmoType",1);
    SimProp(113,"m_iClip1",1);
    SimProp(113,"m_hOwner",1);
    preferred[1]=0;
    for (int r;r<8;r++)
    {
        FreshBot();
        role[1]=roles[r];
        kits=boxes=1;
        ammo[0]=EntIndexToEntRef(108);
        meds[0]=EntIndexToEntRef(109);
        hp[1]=33;
        now+=1.0;
        check(Restock(1,2,945.0,true,r==6) && b[1].supply==meds[0] && b[1].move[0]<0.0);
        pos[1][0]=-220.0;
        hp[1]=110;
        WatchStock(1);
        check(job6[1].medTrips==1 && job6[1].healGain==77);
        check(!Restock(1,2,1165.0,true,r==6) && !b[1].supply);
        now+=0.5;
        SimProp(1,"ammo1",0);
        check(Restock(1,2,1165.0,true,r==6) && b[1].supply==ammo[0] && b[1].move[0]>0.0);
        pos[1][0]=209.0;
        SimProp(1,"ammo1",18);
        WatchStock(1);
        check(job6[1].gunTrips==1 && job6[1].ammoGain==18);
    }
    // A real Merc decision must interrupt a normal attack, and then switch
    // sides if no progress is made on the first of two health kits.
    FreshBot();
    role[1]=TFClass_Soldier;
    hp[1]=55;
    kits=2;
    meds[1]=EntIndexToEntRef(120);
    SimProp(120,"m_vecOrigin0",297.0);
    Merc(1,2);
    check(b[1].supply==meds[0] && StrEqual(b[1].state,"get-health"));
    now+=3.0;
    Merc(1,2);
    check(!b[1].supply && IgnorePickup(1,meds[0]) && job6[1].lastReason==2);
    now+=0.36;
    Merc(1,2);
    check(b[1].supply==meds[1] && b[1].move[0]>0.0);
    // With no reserve, high ground should not defer a supply trip forever.
    FreshBot();
    role[1]=TFClass_Soldier;
    SimProp(1,"slot0",113);
    SimProp(113,"m_iClip1",3);
    SimProp(1,"ammo1",0);
    gun[1]=113;
    pos[1][2]=153.0;
    eye[1][2]=216.0;
    boxes=1;
    Merc(1,2);
    check(StrEqual(b[1].state,"overwatch"));
    now+=0.77;
    Merc(1,2);
    check(b[1].supply==ammo[0] && StrEqual(b[1].state,"get-ammo"));
    FreshBot();
    role[1]=TFClass_Engineer;
    hp[1]=61;
    maxHP[1]=125;
    kits=1;
    check(Engineer(1,2,945.0,true) && b[1].supply==meds[0] && StrEqual(b[1].state,"get-health"));
    FreshBot();
    role[1]=TFClass_Engineer;
    sentries=1;
    SimProp(104,"m_iUpgradeLevel",1);
    SimProp(104,"m_iAmmoShells",150);
    SimProp(1,"ammo3",110);
    SimProp(1,"book",1);
    pos[2][0]=eye[2][0]=20.0;
    pos[2][2]=161.0;
    eye[2][2]=224.0;
    check(!Visible(1,2));
    check(Engineer(1,2,163.0,false) && b[1].defend==0.0 && StrEqual(b[1].state,"build-dispenser"));
    SimProp(1,"book",0);
    // A healthy pocket allows the Medic to get nearby bolts. A real
    // patient needing urgent care is kept on the beam.
    FreshBot();
    SimProp(1,"slot0",114);
    SimProp(1,"slot1",105);
    SimProp(1,"ammo1",0);
    SimProp(114,"m_iClip1",0);
    SimProp(105,"m_hHealingTarget",4);
    SimProp(105,"m_bChargeRelease",0);
    SimProp(105,"m_flChargeLevel",0.0);
    gun[1]=105;
    team[4]=3;
    alive[4]=true;
    pos[4][0]=eye[4][0]=100.0;
    hp[4]=maxHP[4]=300;
    callUntil[4]=0.0;
    boxes=1;
    now+=1.0;
    Medic(1,2);
    check(b[1].supplyType==GET_AMMO && b[1].supply==ammo[0] && job6[1].gunTrips==1);
    hp[4]=75;
    now+=0.13;
    b[1].keys=0;
    Medic(1,2);
    check(b[1].job==4 && b[1].weapon==EntIndexToEntRef(105) && (b[1].keys&IN_ATTACK));
    FreshBot();
    // Multiple small packs during an actual trip to upgrade a sentry.
    role[1]=TFClass_Engineer;
    sentries=dispensers=1;
    boxes=2;
    ammo[1]=EntIndexToEntRef(117);
    SimProp(108,"m_vecOrigin0",-199.0);
    SimProp(117,"m_vecOrigin0",-365.0);
    SimProp(1,"ammo3",0);
    SimProp(110,"m_iAmmoMetal",0);
    SimProp(104,"m_iUpgradeMetal",0);
    now+=1.0;
    check(Engineer(1,2,945.0,true) && b[1].supply==ammo[0]);
    pos[1][0]=-199.0;
    eye[1][0]=-199.0;
    now+=0.8;
    SimProp(1,"ammo3",40);
    SimProp(108,"m_fEffects",32);
    check(Engineer(1,2,1144.0,true) && b[1].supply==ammo[1] && job6[1].seeks==2);
    now+=0.8;
    pos[1][0]=eye[1][0]=-365.0;
    SimProp(117,"m_fEffects",32);
    SimProp(1,"ammo3",140);
    check(Engineer(1,2,1310.0,true) && b[1].service==sentry[0] && !b[1].supply);
    check(b[1].move[0]>0.0 && tac[1].metalGained==140);
    for (int n;n<28;n++)
    {
        now+=0.12;
        check(Service(1,104));
    }
    now+=0.22;
    check(shop[1].stuck==1 && act[1].stalls==1 && shop[1].alternate==1);
    check(job6[1].noService==0 && StrEqual(b[1].state,"work-around"));
    // A 30-second old build objective cannot suppress all other tasks.
    FreshBot();
    role[1]=TFClass_Engineer;
    sentries=1;
    SimProp(1,"ammo3",110);
    gun[1]=106;
    b[1].buildType=0;
    b[1].buildUntil=now-30.0;
    check(Engineer(1,2,945.0,true) && b[1].service==sentry[0] && job6[1].deniedTotal==1);
    now+=1.9;
    SimProp(104,"m_iAmmoShells",0);
    check(Engineer(1,2,945.0,true) && StrEqual(b[1].state,"sentry-refill"));
    // Engine-side minion pickup restrictions are respected.
    FreshBot();
    minionType[1]=1;
    hp[1]=12;
    kits=1;
    check(!Restock(1,2,945.0,true) && !b[1].supply);
}

native int DeskReady();
native int DeskHalf();
void EquipWorkshop()
{
    FreshBot();
    role[1]=TFClass_Engineer;
    cvWorkDrop=view_as<ConVar>(260.0);
    cvAvoidHale=view_as<ConVar>(520.0);
    svGravity=view_as<ConVar>(800.0);
    cvDrop=view_as<ConVar>(112.0);
    grounded[1]=true;
    inFlight[1]=false;
    hp[1]=maxHP[1]=125;
    gun[1]=106;
    sentries=dispensers=1;
    sentry[0]=EntIndexToEntRef(104);
    disp[0]=EntIndexToEntRef(110);
    SimProp(1,"m_hActiveWeapon",106);
    SimProp(1,"ammo3",130);
    for (int e=104;e<=110;e+=6)
    {
        SimProp(e,"m_bCarried",0);
        SimProp(e,"m_bPlacing",0);
        SimProp(e,"m_bBuilding",0);
        SimProp(e,"m_bDisabled",0);
        SimProp(e,"m_hBuilder",1);
        SimProp(e,"m_iTeamNum",3);
        SimProp(e,"m_iUpgradeLevel",1);
        SimProp(e,"m_iUpgradeMetal",0);
        SimProp(e,"m_iObjectType",e==104 ? 2 : 0);
        SimProp(e,"m_iHealth",150);
        SimProp(e,"m_iMaxHealth",150);
        SimProp(e,"m_vecOrigin0",e==104 ? 178.0 : 294.0);
        SimProp(e,"m_vecOrigin1",0.0);
        SimProp(e,"m_vecOrigin2",0.0);
    }
    SimProp(104,"m_iAmmoShells",150);
    SimProp(104,"m_iAmmoRockets",20);
    SimProp(110,"m_iAmmoMetal",305);
    pos[2][0]=eye[2][0]=1668.0;
    pos[2][2]=1084.0;
    eye[2][2]=1147.0;
    g_CvarMoveSpeed=view_as<ConVar>(420.0);
    nPads=harms=scarCount=sweeps=noBuild=0;
    nTraces=0;
    now+=2.0;
}
// Translate requested movement by 0.12 seconds on an upper floor.
// No direct coordinate change is made in the production controller.
bool WalkDesk(int x,int y,int side)
{
    EquipWorkshop();
    nPads=3;
    pad[0][0]=pad[1][0]=1186.0;
    pad[0][1]=854.0;
    pad[1][1]=-854.0;
    pad[0][2]=pad[1][2]=-32.0;
    wantsLift[0]=wantsLift[1]=wantsLift[2]=true;
    liftRadius[0]=liftRadius[1]=101.0;
    pad[2][0]=940.0;
    pad[2][1]=-14.0;
    pad[2][2]=224.0;
    liftRadius[2]=75.0;
    float p[3],q[3];
    p[0]=float(x);
    p[1]=float(y*side);
    p[2]=225.0;
    if (!Floor(p,q,60.0) || FloatAbs(q[2]-224.0)>5.0 || Clearance(q,q,3.0)<0.99) return false;
    pos[1]=q;
    eye[1]=q;
    eye[1][2]+=63.0;
    SimProp(104,"m_vecOrigin0",982.0);
    SimProp(104,"m_vecOrigin1",360.0*float(side));
    SimProp(104,"m_vecOrigin2",-32.0);
    SimProp(110,"m_vecOrigin0",1030.0);
    SimProp(110,"m_vecOrigin1",480.0*float(side));
    SimProp(110,"m_vecOrigin2",-32.0);
    int maxCalls;
    for (int turn;turn<100;turn++)
    {
        now+=0.12;
        nTraces=0;
        b[1].walk=b[1].aim=false;
        b[1].keys=b[1].locked=b[1].weapon=act[1].focus=0;
        b[1].move=NULL_VECTOR;
        Progress(1);
        Merc(1,2);
        if (!BreakLoop(1)) ResolveEdge(1);
        BypassLift(1);
        Brake(1);
        if (shop[1].exitBy>now)
        {
            check(ValidBottom(1,shop[1].landing));
            return true;
        }
        if (nTraces>maxCalls) maxCalls=nTraces;
        float v[3];
        v=b[1].move;
        float len=D2(NULL_VECTOR,v);
        if (len>300.0) ScaleVector(v,300.0/len);
        speed[1]=v;
        ScaleVector(v,0.12);
        AddVectors(pos[1],v,p);
        if (!Floor(p,q,33.0) || Clearance(pos[1],q,7.0)<0.98 || LiftOnLine(pos[1],q)>=0) continue;
        pos[1]=q;
        eye[1]=q;
        eye[1][2]+=63.0;
    }
    return false;
}

bool RoadDesk(int x,int y,int side)
{
    EquipWorkshop();
    nPads=3;
    pad[0][0]=pad[1][0]=1186.0;
    pad[0][1]=854.0;
    pad[1][1]=-854.0;
    pad[0][2]=pad[1][2]=-32.0;
    wantsLift[0]=wantsLift[1]=wantsLift[2]=true;
    liftRadius[0]=liftRadius[1]=101.0;
    pad[2][0]=940.0;
    pad[2][1]=-14.0;
    pad[2][2]=224.0;
    liftRadius[2]=75.0;
    float p[3],q[3];
    p[0]=float(x);
    p[1]=float(y*side);
    p[2]=225.0;
    if (!Floor(p,q,60.0) || FloatAbs(q[2]-224.0)>5.0 || Clearance(q,q,3.0)<0.99) return false;
    pos[1]=q;
    eye[1]=q;
    eye[1][2]+=63.0;
    SimProp(104,"m_vecOrigin0",982.0);
    SimProp(104,"m_vecOrigin1",360.0*float(side));
    SimProp(104,"m_vecOrigin2",-32.0);
    SimProp(110,"m_vecOrigin0",1030.0);
    SimProp(110,"m_vecOrigin1",480.0*float(side));
    SimProp(110,"m_vecOrigin2",-32.0);
    float tower[3];
    GetEntPropVector(104,Prop_Send,"m_vecOrigin",tower);
    int maxCalls;
    for (int index=1;index<=edges;index++) linkBlock[index]=0.0;
    team[1]=2;
    team[2]=3;
    SimProp(104,"m_iTeamNum",2);
    SimProp(110,"m_iTeamNum",2);
    walkLimit=112.0;
    cvBudget=view_as<ConVar>(3);
    for (int turn;turn<155;turn++)
    {
        now+=0.12;
        nTraces=plans=expanded=0;
        
        gun[1]=106;
        b[1].walk=b[1].aim=false;
        b[1].keys=b[1].locked=b[1].weapon=act[1].focus=0;
        b[1].move=NULL_VECTOR;
        Progress(1);
        Merc(1,2);
        if (!BreakLoop(1)) ResolveEdge(1);
        BypassLift(1);
        Brake(1);
        if ((b[1].keys&IN_ATTACK) && b[1].weapon==EntIndexToEntRef(106) && D(pos[1],tower)<65.0 &&
            Sight(eye[1],tower,104) && grounded[1] && shop[1].landings>0) return true;
        if (nTraces>maxCalls) maxCalls=nTraces;
        // Approximate ground velocity and gravity through the chosen drop,
        // eight 15 ms steps per decision. Ignore other players and props.
        float v[3];
        v=b[1].move;
        float len=D2(NULL_VECTOR,v);
        if (len>300.0) ScaleVector(v,300.0/len);
        for (int substep;substep<8;substep++)
        {
            if (grounded[1]) speed[1]=v;
            else
            {
                speed[1][2]-=12.0;
                for (int axis;axis<2;axis++)
                    speed[1][axis]+=Clamp(v[axis]-speed[1][axis],-2.0,2.0);
            }
            for (int axis;axis<3;axis++) p[axis]=pos[1][axis]+speed[1][axis]*0.015;
            float oldZ=pos[1][2];
            float nextZ=p[2];
            p[2]=oldZ;
            if (Clearance(pos[1],p,grounded[1] ? 7.0 : 1.0)<0.98 || LiftOnLine(pos[1],p)>=0)
            {
                p[0]=pos[1][0];
                p[1]=pos[1][1];
                speed[1][0]=speed[1][1]=0.0;
            }
            // The feet still have support if a rear corner is on the lip.
            bool supported=Floor(p,q,17.0);
            if (grounded[1] && !supported && D2(speed[1],NULL_VECTOR)>0.0)
            {
                float rear[3];
                Offset(p,Yaw(speed[1],NULL_VECTOR),24.0,rear);
                supported=Floor(rear,q,17.0);
            }
            if (supported && (grounded[1] || nextZ<=q[2]+0.2))
            {
                p[2]=q[2];
                speed[1][2]=0.0;
                grounded[1]=true;
            }
            else
            {
                grounded[1]=false;
                p[2]=nextZ;
                if (p[2]<-60.0) return false;
            }
            pos[1]=p;
        }
        eye[1]=pos[1];
        eye[1][2]+=63.0;
    }
    print("stuck at x y z ");printnum(RoundToFloor(pos[1][0]));printnum(RoundToFloor(pos[1][1]));printnum(RoundToFloor(pos[1][2]));print(b[1].state);print("\n");
    return false;
}


void DeskTrial()
{
    if (!DeskReady()) return;
    check(DeskReady()==803);
    SimProp(1,"desk",1);
    int possible,chosen,staged;
    // World geometry from the BSP, with launch pads on the lower level.
    // No submodels, props, game movement or player collisions are assumed.
    for (int side=-1;side<=1;side+=2)
    for (int x=600;x<=1200;x+=150)
    for (int y=465;y<=865;y+=100)
    {
        EquipWorkshop();
        nPads=2;
        pad[0][0]=pad[1][0]=1186.0;
        pad[0][1]=854.0;
        pad[1][1]=-854.0;
        pad[0][2]=pad[1][2]=-32.0;
        wantsLift[0]=wantsLift[1]=true;
        liftRadius[0]=liftRadius[1]=101.0;
        float p[3],q[3];
        p[0]=float(x);
        p[1]=float(y*side);
        p[2]=225.0;
        if (!Floor(p,q,60.0) || FloatAbs(q[2]-224.0)>5.0 || Clearance(q,q,3.0)<0.99) continue;
        possible++;
        pos[1]=q;
        eye[1]=q;
        eye[1][2]+=63.0;
        float nest[3]={982.0,360.0,-32.0};
        nest[1]*=float(side);
        SimProp(104,"m_vecOrigin0",nest[0]);
        SimProp(104,"m_vecOrigin1",nest[1]);
        SimProp(104,"m_vecOrigin2",nest[2]);
        bool pass;
        for (int n;n<4;n++)
        {
            now+=0.36;
            nTraces=0;
            check(Engineer(1,2,1795.0,true));
            if (shop[1].exitBy>now) { pass=true; break; }
        }
        if (!pass)
        {
            if (WalkDesk(x,y,side)) staged++;
            else {print("stopped xy "); printnum(x*10000+y*side); }
            continue;
        }
        chosen++;
        check(StrEqual(b[1].state,"nest-descent"));
        check(pos[1][2]-shop[1].landing[2]<=260.0 && FloatAbs(shop[1].landing[2]+32.0)<34.0);
        check(LiftOnLine(shop[1].landing,shop[1].landing)<0 && ValidBottom(1,shop[1].landing));
        // Recheck the chosen lane on approach and observe a simulated landing.
        for (int k=1;k<=4;k++)
        {
            for (int axis;axis<2;axis++) pos[1][axis]=q[axis]+(shop[1].lip[axis]-q[axis])*float(k)/4.0;
            now+=0.12;
            check(ContinueExit(1));
        }
        now+=0.45;
        grounded[1]=false;
        pos[1][2]-=86.0;
        check(ContinueExit(1));
        grounded[1]=true;
        pos[1]=shop[1].landing;
        now+=0.41;
        check(!ContinueExit(1) && shop[1].landings==1);
    }
    print("Desk positions accepted: "); printnum(possible);
    print("Desk routes matching all landing checks: "); printnum(chosen);
    print("Desk paths after movement: "); printnum(staged);
    check(possible==48 && chosen>=35 && chosen+staged==48);
    check(ParseTF(view_as<File>(1),view_as<StringMap>(2)));
    {
        check(nodes==238 && edges==945);
        int arrivals;
        int group=DeskHalf();
        print("Desk side (negative/positive Y): "); printnum(group);
        for (int side=-1;side<=1;side+=2)
        if (group==0 || group==side)
        for (int x=600;x<=1200;x+=150)
        for (int y=465;y<=865;y+=100)
            if (RoadDesk(x,y,side)) arrivals++;
        print("Desk reached wrench position after gravity simulation: ");printnum(arrivals);
        check(arrivals==(group ? 24 : 48));
        Elevation10(group);
        BookCase10(group); Books13(group);
    }
    SimProp(1,"desk",0);
    nPads=0;
}
void RevisionSeven()
{
    ClearGraph();
    now=1400.0;
    EquipWorkshop();
    // Same basic setup as The Combine. A full dispenser and many failed tool
    // approaches do not make an unfinished sentry eligible for a new teleporter.
    job6[1].noService=7;
    b[1].repairRest=now+0.2;
    act[1].nestSince=now-63.2;
    check(!EscapeProject(1,104,110,-1,-1));
    SimProp(104,"m_iUpgradeMetalRequired",200);
    SimProp(104,"m_vecOrigin0",51.0);
    SimProp(110,"m_vecOrigin0",-56.0);
    SimProp(1,"eye0",0.0);
    SimProp(1,"eye1",0.0);
    SimProp(1,"eye2",64.0);
    now+=0.25;
    Merc(1,2);
    check(StrEqual(b[1].state,"repair-upgrade") && (b[1].keys&IN_ATTACK)!=0);
    check(shop[1].wrenchAim && shop[1].lastService==now);
    float look[3];
    TrackWrench(1,now,look);
    check(look[0]>30.0 && look[0]<40.0 && FloatAbs(look[1])<1.0);
    // Model normal metal spending. The controller must continue selecting
    // the wrench and wait at the supply rather than heading out on a new trip.
    int spent;
    int available=130;
    int availableStock=305;
    boxes=1;
    ammo[0]=EntIndexToEntRef(108);
    SimProp(108,"m_fEffects",0);
    SimProp(108,"m_vecOrigin0",-192.0);
    SimProp(108,"m_vecOrigin1",0.0);
    SimProp(108,"m_vecOrigin2",0.0);
    SimProp(108,"m_iTeamNum",0);
    int visits;
    for (int cycle;cycle<40 && spent<400;cycle++)
    {
        now+=0.81;
        b[1].keys=b[1].locked=b[1].weapon=0;
        b[1].walk=b[1].aim=false;
        act[1].focus=0;
        b[1].move=NULL_VECTOR;
        Merc(1,2);
        check(!BreakLoop(1) && b[1].buildUntil==0.0);
        if (available<25)
        {
            check(b[1].supply==disp[0] && StrEqual(b[1].state,"wait-dispenser"));
            int gain=availableStock>60 ? 60 : availableStock;
            availableStock-=gain;
            available+=gain;
            visits++;
            SimProp(110,"m_iAmmoMetal",availableStock);
        }
        else
        {
            check((b[1].keys&IN_ATTACK) && b[1].weapon==EntIndexToEntRef(106));
            available-=25;
            spent+=25;
            SimProp(104,"m_iUpgradeLevel",1+spent/200);
            SimProp(104,"m_iUpgradeMetal",spent%200);
        }
        SimProp(1,"ammo3",available);
    }
    check(spent==400 && visits==5 && shop[1].provided==300 && act[1].boxTrips==0);
    check(EscapeProject(1,104,110,-1,-1));
    // Five remaining points can be finished with the last five metal.
    SimProp(104,"m_iUpgradeLevel",2);
    SimProp(104,"m_iUpgradeMetal",195);
    SimProp(1,"ammo3",5);
    b[1].keys=0;
    now+=0.85;
    check(Engineer(1,2,1700.0,true) && b[1].service==sentry[0] && (b[1].keys&IN_ATTACK)!=0);
    // Empty station and no metal. A box on a pad loses to a safe box.
    EquipWorkshop();
    SimProp(110,"m_iAmmoMetal",0);
    SimProp(1,"ammo3",0);
    boxes=2;
    ammo[1]=EntIndexToEntRef(117);
    SimProp(117,"m_fEffects",0);
    SimProp(117,"m_iTeamNum",0);
    SimProp(117,"m_vecOrigin0",120.0);
    SimProp(117,"m_vecOrigin1",0.0);
    SimProp(117,"m_vecOrigin2",0.0);
    nPads=1;
    pad[0]=NULL_VECTOR;
    pad[0][0]=120.0;
    liftRadius[0]=78.0;
    wantsLift[0]=true;
    check(Engineer(1,2,1870.0,true) && b[1].supply==ammo[0] && b[1].move[0]<0.0);
    Drive(1,0.0);
    BypassLift(1);
    check(shop[1].padSkips==1 && StrEqual(b[1].state,"avoid-lift") && FloatAbs(b[1].move[1])>90.0);
    nPads=0;
    pos[1][0]=-192.0;
    now+=0.75;
    SimProp(1,"ammo3",40);
    SimProp(108,"m_fEffects",32);
    check(Engineer(1,2,1950.0,true) && shop[1].collected==40);
    // Closing velocity increases the reaction distance, and a fence
    // forces a diagonal escape. An enemy on a hidden floor is different.
    EquipWorkshop();
    pos[2][2]=0.0;
    eye[2][2]=62.0;
    pos[2][0]=eye[2][0]=700.0;
    check(!EngineerDanger(1,2,700.0,true));
    speed[2][0]=-425.0;
    check(EngineerDanger(1,2,700.0,true));
    SimProp(1,"fence",1);
    b[1].buildUntil=now+6.0;
    b[1].supply=ammo[0];
    b[1].supplyType=GET_METAL;
    act[1].escapeUntil=now+1.0;
    check(!BreakLoop(1));
    Merc(1,2);
    check(shop[1].evasions==1 && b[1].defend>now && StrEqual(b[1].state,"eng-escape"));
    check(b[1].buildUntil==0.0 && b[1].supply==0 && b[1].move[0]<0.0 && FloatAbs(b[1].move[1])>95.0);
    check(!BreakLoop(1) && b[1].weapon!=EntIndexToEntRef(106));
    SimProp(1,"fence",0);
    pos[2][2]=205.0;
    check(!EngineerDanger(1,2,230.0,false));
    pos[2][2]=0.0;
    check(EngineerDanger(1,2,230.0,false));
    now+=1.5;
    speed[2][0]=0.0;
    Merc(1,2);
    check(StrEqual(b[1].state,"repair-upgrade"));
    // Open spawn and server-denied placement. Memory is per object and expires.
    EquipWorkshop();
    float here[3]={880.0,120.0,-32.0};
    noBuild=1;
    forbidLo[0][0]=768.0;
    forbidLo[0][1]=-256.0;
    forbidLo[0][2]=-31.1;
    forbidHi[0][0]=1216.0;
    forbidHi[0][1]=256.0;
    forbidHi[0][2]=47.89;
    check(BuildForbidden(here) && AvoidSite(1,here,2));
    here[2]=224.0;
    check(!BuildForbidden(here));
    RejectPreview(1,here,2);
    check(AvoidSite(1,here,2) && !AvoidSite(1,here,0));
    now+=14.0;
    check(!AvoidSite(1,here,2));
    // A verified step is cancelled if the landing becomes dangerous.
    EquipWorkshop();
    float nest[3]={178.0,0.0,0.0};
    SimProp(1,"deck",256.0);
    pos[1][2]=256.0;
    eye[1][2]=319.0;
    check(WorkDepth(1)>=256.0 && TryExit(1,nest));
    check(shop[1].drops==1 && shop[1].exitBy>now);
    MarkRisk(shop[1].landing,now+20.0);
    check(!ContinueExit(1) && !shop[1].exitBy && shop[1].cancelled==1);
    scarCount=0;
    now+=1.0;
    hp[1]=40;
    check(!TryExit(1,nest));
    hp[1]=125;
    svGravity=view_as<ConVar>(1100.0);
    check(!TryExit(1,nest));
    svGravity=view_as<ConVar>(800.0);
    cvWorkDrop=view_as<ConVar>(0.0);
    check(!TryExit(1,nest));
    cvWorkDrop=view_as<ConVar>(260.0);
    SimProp(1,"pit",1);
    check(!TestExit(1,nest,0.0,260.0));
    SimProp(1,"pit",0);
    SimProp(1,"deck",0.0);
    EquipWorkshop();
    // Per-bot rejection must not remove a learned path for a mercenary.
    float upper[3]={95.0,0.0,256.0};
    Node(pos[1]);Node(upper);Add(1,2,TRANSIT);
    shop[1].source=sentry[0];
    check(!Search(1,1,2,0,0.0));
    role[1]=TFClass_Soldier;
    check(Search(1,1,2,0,0.0));
    ClearGraph();
    TestTurns(); TestGrades(); TestEvade(); TestDuty();
    if (!DeskReady()) RevisionEight();
    print("Assertions before BSP: ");printnum(tests);
    ActualSlopes();
    DeskTrial();
}

// Drive actual decision -> command projection -> approximate physical
// displacement. Purchases, strike cooldowns and metal payouts are fixtures.
void TestPosition(const float p[3])
{
    pos[1]=eye[1]=p;
    eye[1][2]+=64.0;
    SimProp(1,"m_vecOrigin0",p[0]); SimProp(1,"m_vecOrigin1",p[1]); SimProp(1,"m_vecOrigin2",p[2]);
    SimProp(1,"eye0",eye[1][0]); SimProp(1,"eye1",eye[1][1]); SimProp(1,"eye2",eye[1][2]);
    SimProp(1,"m_vecAbsVelocity0",speed[1][0]); SimProp(1,"m_vecAbsVelocity1",speed[1][1]);
}
void DecideWork()
{
    Progress(1);
    act[1].focus=0;
    b[1].controlled=true;
    b[1].valid=now+0.31;
    b[1].walk=b[1].aim=false;
    b[1].keys=b[1].weapon=b[1].locked=0;
    b[1].move=NULL_VECTOR;
    Merc(1,2);
    if (!BreakLoop(1)) ResolveEdge(1);
    BypassLift(1);
    Brake(1);
}
void SetupBench(float a,int option)
{
    ClearGraph();
    EquipWorkshop();
    SimProp(1,"fixtures",1);
    SimProp(1,"isEnemy",0);
    SimProp(2,"isEnemy",1);
    SimProp(1,"angles0",0.0); SimProp(1,"angles1",175.0);
    SimProp(104,"m_iUpgradeMetalRequired",200);
    SimProp(104,"m_vecOrigin0",31.0*Cosine(a));
    SimProp(104,"m_vecOrigin1",31.0*Sine(a));
    SimProp(110,"m_vecOrigin0",176.0*Cosine(a));
    SimProp(110,"m_vecOrigin1",176.0*Sine(a));
    SimProp(110,"m_iAmmoMetal",option==1 ? 0 : 65);
    SimProp(1,"ammo3",10);
    SimProp(117,"m_iTeamNum",0);
    SimProp(117,"m_fEffects",0);
    SimProp(117,"m_vecOrigin0",291.0*Cosine(a));
    SimProp(117,"m_vecOrigin1",291.0*Sine(a));
    SimProp(117,"m_vecOrigin2",0.0);
    boxes=1;
    ammo[0]=EntIndexToEntRef(117);
    float zero[3];
    TestPosition(zero);
    g_CvarStuckTime=view_as<ConVar>(1.1);
    cvTurn=view_as<ConVar>(540.0);
    cvSync=view_as<ConVar>(1);
    running=ready=true;
}
bool BenchCycle(float a,int option,bool full=false)
{
    SetupBench(a,option);
    float s[3],d[3],box[3],at[3],ang[3],vel[3],nextHit,nextPay;
    ObjPos(sentry[0],s);
    ObjPos(disp[0],d);
    ObjPos(ammo[0],box);
    int spent,amount=10,available=option ? 0 : 65;
    int paid,boxCount;
    bool collected;
    float nextBox;
    int partial;
    int countTarget=full ? 400 : 100;
    int switches;
    if (full)
    {
        gun[1]=101;
        SimProp(101,"m_iClip1",0);
        SimProp(1,"m_hActiveWeapon",101);
    }
    float start=now;
    for (int step;step<(full ? 660 : 200);step++)
    {
        now=start+float(step)*0.12;
        DecideWork();
        if (act[1].focus || act[1].escapeUntil>now || b[1].defend>now) return false;
        for (int tick;tick<8;tick++)
        {
            int mask;
            float t=now+float(tick)*0.015;
            SimProp(1,"clock",t);
            int impulse,weapon,subtype,cmdnum,frameNum,seed,mouse[2];
            if (OnPlayerRunCmd(1,mask,impulse,vel,ang,weapon,subtype,cmdnum,frameNum,seed,mouse)!=Plugin_Changed) return false;
            if (weapon && weapon!=gun[1])
            {
                if (weapon!=106) return false;
                switches++;
                gun[1]=weapon;
                SimProp(1,"m_hActiveWeapon",weapon);
                nextHit=t+0.65;
            }
            SimProp(1,"angles0",ang[0]); SimProp(1,"angles1",ang[1]);
            float yaw=DegToRad(ang[1]);
            if (t>=nextHit && gun[1]==106 && (mask&IN_ATTACK) && b[1].service==sentry[0] && b[1].weapon==EntIndexToEntRef(106)
                && D(pos[1],s)<=66.0 && Cosine(yaw-Yaw(pos[1],s))>0.966 && amount>0)
            {
                int costNow=amount<25 ? amount : 25;
                if (costNow>200-spent%200) costNow=200-spent%200;
                if (!boxCount && !paid) partial+=costNow;
                spent+=costNow;
                amount-=costNow;
                SimProp(104,"m_iUpgradeLevel",1+spent/200);
                SimProp(104,"m_iUpgradeMetal",spent%200);
                nextHit=t+0.8;
            }
            if (D(pos[1],d)<=64.0 && available>0 && t>=nextPay)
            {
                int pay=available>40 ? 40 : available;
                paid+=pay; amount+=pay; available-=pay;
                nextPay=t+1.0;
                SimProp(110,"m_iAmmoMetal",available);
            }
            if (full && collected && t>=nextBox)
            {
                collected=false;
                SimProp(117,"m_fEffects",0);
            }
            if (D(pos[1],box)<=29.0 && !collected)
            {
                boxCount++;
                amount+=100;
                collected=true;
                nextBox=t+10.0;
                SimProp(117,"m_fEffects",32);
            }
            SimProp(1,"ammo3",amount);
            if (spent>=countTarget && boxCount && (option==1 || paid>0))
            {
                now=t+0.12;
                DecideWork();
                if (full)
                {
                    print("Full sentry cycle: investment, box pickups, metal from station, partial hit, level, weapon changes\n");
                    printnum(spent);printnum(boxCount);printnum(paid);printnum(partial);printnum(Prop(104,"m_iUpgradeLevel")); printnum(switches);
                    if (switches!=1 || partial!=10 || boxCount<3 || Prop(104,"m_iUpgradeLevel")!=3) return false;
                }
                return pilot[1].deposits==spent && pilot[1].around && act[1].boxTrips && shop[1].collected>=100;
            }
            speed[1][0]=Cosine(yaw)*vel[0]+Sine(yaw)*vel[1];
            speed[1][1]=Sine(yaw)*vel[0]-Cosine(yaw)*vel[1];
            float len=GetVectorLength(speed[1]);
            if (len>300.0) ScaleVector(speed[1],300.0/len);
            at=pos[1];
            for (int k;k<2;k++)
            {
                float to[3];
                to=at;
                to[k]+=speed[1][k]*0.015;
                // Axis slide with a 24 HU hull. Allow outward resolution
                // of an initial overlap, never penetration into a building.
                bool block;
                for (int e;e<2;e++)
                {
                    float x[3];
                    if (e) x=d; else x=s;
                    if (FloatAbs(to[0]-x[0])<44.0 && FloatAbs(to[1]-x[1])<44.0 && D2(to,x)<D2(at,x)) block=true;
                }
                if (!block) at=to;
            }
            TestPosition(at);
        }
    }
    print("timeout a, mode, invested, disp, box, position, state, around, blocked\n");
    printnum(RoundToNearest(a*57.2958));printnum(option);printnum(spent);printnum(paid);printnum(boxCount);
    printnum(RoundToNearest(pos[1][0]));printnum(RoundToNearest(pos[1][1]));print(b[1].state);
    printnum(pilot[1].around);printnum(pilot[1].deadEnds);
    return false;
}
void RevisionEight()
{
    int passed;
    for (int k;k<8;k++)
    {
        float a=float(k)*0.78539816;
        for (int u;u<2;u++)
        {
            bool result=BenchCycle(a,u);
            if (result) passed++;
            else { print("FAILED orientation, supply case ");printnum(k);printnum(u); }
        }
    }
    print("Obstructed workshop runs: ");printnum(passed);
    check(passed==16);
    check(BenchCycle(0.78539816,0,true));
    SimProp(1,"clock",0);
    SimProp(1,"fixtures",0);
}

bool TraverseGrade(float x,float y,float startZ,float stepX,float grade,int steps)
{
    FreshBot();
    role[1]=TFClass_Soldier;
    g_CvarMoveSpeed=view_as<ConVar>(420.0);
    float p[3],to[3],q[3];
    p[0]=x;p[1]=y;p[2]=startZ;
    speed[1][0]=stepX>0.0 ? 300.0 : -300.0;
    for (int n;n<steps;n++)
    {
        now+=0.12;
        if (!Floor(p,q,55.0)) return false;
        TestPosition(q);
        to=q;
        to[0]+=stepX*4.0;
        to[2]+=stepX*4.0*grade;
        b[1].aim=b[1].walk=false;
        b[1].jumpEnd=0.0;
        Move(1,to,4.0);
        ResolveEdge(1);
        Brake(1);
        int keys;
        CheckLedge(1,now,keys);
        if (b[1].edgeStops || b[1].pulseStops || b[1].jumpEnd>now || b[1].move[0]*stepX<2000.0)
        {
            print("grade test failed, x, z, status, jump, edge, pulse, moveX\n");
            printnum(RoundToNearest(q[0]));printnum(RoundToNearest(q[2]));print(b[1].state);
            printnum(b[1].jumpEnd>now);printnum(b[1].edgeStops);printnum(b[1].pulseStops);printnum(RoundToNearest(b[1].move[0]));
            return false;
        }
        p=q;
        p[0]+=stepX;
    }
    return true;
}
void TestGrades()
{
    ClearGraph();
    SimProp(1,"fixtures",2);
    for (int k=1;k<5;k++)
    {
        float m=0.2*float(k);
        SimProp(1,"grade",m);
        check(TraverseGrade(45.0,0.0,45.0*m,30.0,m,14));
        check(TraverseGrade(570.0,0.0,570.0*m,-30.0,m,14));
    }
    SimProp(1,"grade",0.5);
    SimProp(1,"fixtures",3);
    float a[3]={70.0,0.0,35.0},z[3]={185.0,0.0,92.5};
    check(!SlopePath(a,z));
    SimProp(1,"fixtures",2);
    check(SlopePath(a,z));
    scarCount=scarSlot=0;
    MarkRisk(z,now+2.0);
    check(!SlopePath(a,z));
    scarCount=0;
    SimProp(1,"fixtures",0);
    SimProp(1,"stepZ",49.0);
    a=NULL_VECTOR;
    z[2]=49.0;
    check(!SlopePath(a,z));
    SimProp(1,"stepZ",0.0);
    SimProp(1,"pit",1);
    check(!SlopePath(a,z));
    SimProp(1,"pit",0);
    // Long area, compare floor at the foot rather than centre height.
    float mid[3]={240.0,0.0,120.0};
    Node(mid);fileNodes=1;
    halfX[1]=240.0;halfY[1]=64.0;
    surfaceZ[1][0]=surfaceZ[1][2]=0.0;
    surfaceZ[1][1]=surfaceZ[1][3]=240.0;
    check(Nearest(a,90.0)==1 && Nearest(a,90.0,true)==0);
    ClearGraph();
}
void ActualSlopes()
{
    if (!DeskReady()) return;
    SimProp(1,"desk",1);
    ClearGraph();
    for (int side=-1;side<=1;side+=2)
    {
        float y=float(side)*704.0;
        check(TraverseGrade(240.0,y,24.0,-30.0,-0.176327,14));
        check(TraverseGrade(-240.0,y,109.0,30.0,-0.176327,14));
    }
    print("Desk brush ramp traversals, both directions: ");printnum(4);
    SimProp(1,"desk",0);
}
void TestTurns()
{
    FreshBot();
    cvTurn=view_as<ConVar>(540.0);
    cvSync=view_as<ConVar>(1);
    mainBoss[1]=b[1].boss=true;
    b[1].aim=true;
    b[1].look[1]=180.0;
    SimProp(1,"angles1",0.0);
    SimProp(1,"angles0",0.0);
    float old;
    int first,allowed;
    for (int k;k<46;k++)
    {
        float ang[3];
        ang=b[1].look;
        int mask=IN_ATTACK;
        ViewCommand(1,now+0.015*float(k),mask,ang);
        if (mask&IN_ATTACK) allowed++;
        if (!first && AngleError(ang[1],180.0)<0.1) first=k+1;
        check(AngleError(ang[1],old)<8.25 && ang[1]>=old-0.001);
        if (k<16) check(!(mask&IN_ATTACK));
        old=ang[1];
        SimProp(1,"angles1",old);
    }
    check(first>20 && first<39 && allowed>8 && pilot[1].delayed>17);
    float ang[3];
    int mask;
    ang[1]=-177.0;
    TurnView(1,now+0.69,mask,ang);
    check(AngleError(ang[1],180.0)<3.1 && ang[1]<-176.0);
    float same=ang[1];
    ang[1]=0.0;
    TurnView(1,now+0.69,mask,ang);
    check(AngleError(ang[1],same)<0.01);
    cvTurn=view_as<ConVar>(0);
    ang[1]=93.0;
    TurnView(1,now+0.7,mask,ang);
    check(ang[1]==93.0);
    print("180 degree turn, first command at target (15 ms): ");printnum(first);
}
void TestEvade()
{
    int count;
    for (int k;k<8;k++)
    {
        float a=float(k)*0.78539816;
        SetupBench(a,0);
        pos[2][0]=eye[2][0]=-224.0*Cosine(a);
        pos[2][1]=eye[2][1]=-224.0*Sine(a);
        pos[2][2]=0.0;eye[2][2]=64.0;
        b[1].supply=ammo[0];b[1].supplyType=GET_METAL;
        b[1].service=sentry[0];
        b[1].buildUntil=now+3.0;
        act[1].escapeUntil=now+3.0;
        check(!BreakLoop(1));
        DecideWork();
        check(!b[1].service && !b[1].supply && !b[1].buildUntil && StrEqual(b[1].state,"eng-escape"));
        float q[3];
        Offset(pos[1],Yaw(NULL_VECTOR,b[1].move),85.0,q);
        if (D2(b[1].move,NULL_VECTOR)>150.0 && D(q,pos[2])>224.5) count++;
        now+=1.5;
        pos[2][0]=eye[2][0]=1600.0;
        SimProp(1,"ammo3",130);
        DecideWork();
        check(!act[1].focus && b[1].service==sentry[0] && b[1].weapon==EntIndexToEntRef(106));
    }
    print("Escapes increasing clearance from Hale: ");printnum(count);
    check(count==8);
    SimProp(1,"fixtures",0);
}

void TestDuty()
{
    // A very close box beats a far dispenser even if it has 65 metal.
    SetupBench(0.0,0);
    SimProp(1,"ammo3",0);
    SimProp(117,"m_vecOrigin0",-87.0);
    DecideWork();
    check(b[1].supply==ammo[0] && !act[1].focus && b[1].move[0]<0.0);
    // Completed nest and distant opponent. No pursuit or combat flank
    // may steal the bot for the duration of multiple no-progress windows.
    SetupBench(0.0,0);
    SimProp(104,"m_iUpgradeLevel",3); SimProp(110,"m_iUpgradeLevel",3);
    SimProp(104,"m_iAmmoShells",200); SimProp(1,"ammo3",180);
    SimProp(100,"m_iClip1",6); SimProp(1,"ammo2",200);
    pos[2][0]=eye[2][0]=852.0;pos[2][2]=0.0;eye[2][2]=64.0;
    ConVar old=cvTeleport;
    cvTeleport=view_as<ConVar>(0);
    bool guard=true;
    for (int k;k<100;k++)
    {
        now+=0.12;
        DecideWork();
        if (D2(NULL_VECTOR,b[1].move)>1.0 || !StrEqual(b[1].state,"cover-nest") || act[1].escapeUntil>now) guard=false;
    }
    check(guard);
    SimProp(104,"m_iAmmoShells",8);
    now+=0.12;
    DecideWork();
    check(b[1].service==sentry[0] && (b[1].keys&IN_ATTACK) && !act[1].focus && StrEqual(b[1].state,"sentry-refill"));
    cvTeleport=old;
    SimProp(1,"fixtures",0);
}

void TestRoom9()
{
    ClearGraph();
    FreshBot();
    now=650.0;
    nTraces=plans=sentries=dispensers=revives=nPads=sweeps=harms=scarCount=0;
    inFlight[1]=invuln[1]=invuln[2]=hidden[1]=hidden[2]=false;
    SimProp(1,"pit",0); SimProp(1,"book",0); SimProp(1,"crawl",0); SimProp(1,"fence",0);
    SimProp(1,"isEnemy",0); SimProp(2,"isEnemy",1);
    SimProp(1,"m_vecOrigin1",0.0); SimProp(1,"m_vecOrigin2",0.0);
    SimProp(1,"angles0",0.0); SimProp(1,"angles1",0.0);
    SimProp(1,"deck",0.0); SimProp(1,"air",0); SimProp(1,"m_nPlayerCondEx2",0);
    SimProp(1,"fixtures",0); SimProp(1,"desk",0);
    SimProp(1,"eye0",0.0); SimProp(1,"eye1",0.0); SimProp(1,"eye2",63.0);
    SimProp(2,"eye0",945.0); SimProp(2,"eye1",0.0); SimProp(2,"eye2",63.0);
    cvTurn=view_as<ConVar>(300.0);
    cvReaction=view_as<ConVar>(0.22);
    cvAnchor=cvProfiles=cvBoots=view_as<ConVar>(1);
    cvJumpSoldier=view_as<ConVar>(2);
    g_CvarHeavyDispenserRange=view_as<ConVar>(540.0);
    g_CvarMoveSpeed=view_as<ConVar>(450.0);
    g_CvarBossRange=view_as<ConVar>(5500.0);
    g_CvarTick=view_as<ConVar>(0.12);
}
void Sense9()
{
    TestRoom9();
    b[1].boss=mainBoss[1]=true;
    mainBoss[2]=false;
    role[1]=TFClass_Scout;
    pos[2][0]=eye[2][0]=-250.0;
    SimProp(2,"eye0",-250.0);
    int danger,mask=IN_ATTACK;
    float view[3];
    check(!Hunt(1,danger) && !danger && !sense[1].facingTarget);
    CombatGate(1,2,now,mask,view);
    check(!mask && sense[1].heldShots==1);
    Noise(1,2,now,true);
    check(sense[1].cueAt>now && !Hunt(1,danger));
    now+=0.25;
    SearchView(1);
    check(StrEqual(b[1].state,"check-noise") && !act[1].focus && !(b[1].keys&IN_ATTACK));
    float prior;
    int arrive;
    for (int k=1;k<66;k++)
    {
        view[1]=180.0;
        mask=IN_ATTACK;
        now+=0.015;
        TurnView(1,now,mask,view);
        check(AngleError(prior,view[1])<=4.52);
        prior=view[1];
        if (!arrive && AngleError(prior,180.0)<0.2) arrive=k;
    }
    print("180 at 300 deg/s, first aligned command (15 ms): ");printnum(arrive);
    check(arrive>=40 && arrive<65);
    check(!Hunt(1,danger) && sense[1].facingTarget==2);
    now+=0.12;
    check(!Hunt(1,danger));
    now+=0.12;
    check(Hunt(1,danger)==2);
    mask=IN_ATTACK;
    CombatGate(1,2,now,mask,view);
    check(!mask);
    now+=0.12;
    mask=IN_ATTACK;
    CombatGate(1,2,now,mask,view);
    check((mask&IN_ATTACK)!=0);
    hidden[2]=true;
    check(!Hunt(1,danger));
    CombatGate(1,2,now,mask,view);
    check(!mask);
    hidden[2]=false;
    now+=0.4;
    check(!Perceive(1,2,250.0,false) && !noticed[1][2]);
    cvReaction=view_as<ConVar>(0);
    check(Hunt(1,danger)==2);
    ClearReflex(2);
    check(!sampledAt[1][2] && !sense[1].lockTarget);
    // A simulated NextBot override may not cause a 180-degree snap.
    act[1].focus=0;
    b[1].aim=true;
    b[1].look[1]=180.0;
    pilot[1].lastTurn=now;
    for (int n;n<3;n++)
    {
        view=b[1].look;
        now+=0.1;
        ViewCommand(1,now,mask,view);
    }
    GetClientEyeAngles(1,view);
    check(FloatAbs(view[1])>0.0 && FloatAbs(view[1])<=5.0);
}
void Routes9()
{
    TestRoom9();
    mainBoss[1]=b[1].boss=true;
    mainBoss[2]=false;
    role[1]=TFClass_DemoMan;
    revives=1;
    markers[0]=EntIndexToEntRef(107);
    SimProp(107,"m_vecOrigin0",19.0); SimProp(107,"m_vecOrigin1",0.0); SimProp(107,"m_vecOrigin2",0.0);
    OnEntityCreated(107,"entity_revive_marker");
    check(!NoPlayers(107,0,-1) && NoPlayers(104,0,-1) && NoPlayers(0,0,-1) && markerFilters>0);
    check(OnMarker(1));
    b[1].progress=now-0.7;
    Drive(1,0.0);
    check(RouteRecovery(1) && sense[1].markerMoves==1 && StrEqual(b[1].state,"route-around"));
    float q[3];
    q=sense[1].pass;
    now+=0.12;
    check(RouteRecovery(1) && D(sense[1].pass,q)<1.0);
    OnEntityDestroyed(107);
    check(NoPlayers(107,0,-1));
    OnEntityCreated(107,"obj_sentrygun");
    check(NoPlayers(107,0,-1));
    revives=0;
    now+=2.4;
    navEdge[1]=1; edgeKind[1]=WALK;
    RememberBlock(1); RememberBlock(1); RememberBlock(1);
    check(CostlyEdge(1,1) && !CostlyEdge(2,1) && !CostlyEdge(1,2));
    check(RouteRecovery(1) && sense[1].exits==2 && D(q,sense[1].pass)>83.0);
    now+=6.1;
    check(!CostlyEdge(1,1));
}
void Epic9()
{
    TestRoom9();
    role[1]=TFClass_Scout;
    mainBoss[1]=b[1].boss=job6[1].shield=cap[1].wall=true;
    mainBoss[2]=false;
    gun[1]=101;
    SimProp(1,"slot0",118); SimProp(1,"slot2",102);
    SimProp(118,"m_hOwner",1); SimProp(118,"m_iItemDefinitionIndex",200);
    SimProp(101,"m_iItemDefinitionIndex",209); SimProp(102,"m_iItemDefinitionIndex",1127);
    SimProp(101,"m_iClip1",12); SimProp(101,"m_iPrimaryAmmoType",2);
    SimProp(1,"m_hActiveWeapon",101);
    check(ShieldMeter(1,118) && !ShieldMeter(1,101));
    int w;
    check(SelectWeapon(1,245.0,true,w)==Melee && w==102);
    check(SelectWeapon(1,325.0,true,w)==Melee && w==102);
    check(Attack(1,2,945.0,true,true)==Pistol && (b[1].keys&IN_ATTACK) && act[1].trackingWeapon==101);
    cvReaction=view_as<ConVar>(0);
    WatchBurst(1,101);
    float view[3];
    int mask=IN_ATTACK;
    CombatGate(1,2,now,mask,view);
    now+=0.1;
    SimProp(101,"m_iClip1",10);
    WatchBurst(1,101);
    check(sense[1].confirmed==2 && !sense[1].firstTrigger);
    for (int k;k<12;k++)
    {
        CombatGate(1,2,now,mask,view);
        now+=0.105;
        WatchBurst(1,101);
    }
    check(sense[1].misfires==1 && Jammed(1,101) && sense[1].forcedRush>now);
    check(SelectWeapon(1,670.0,true,w)==Melee && w==102);
    now+=4.5;
    check(SelectWeapon(1,670.0,true,w)==Pistol && w==101);
}
void Team9()
{
    TestRoom9();
    role[1]=TFClass_Heavy;
    role[4]=TFClass_Engineer;team[4]=3;alive[4]=true;
    minion[4]=mainBoss[4]=hidden[4]=false;
    pos[4]=eye[4]=NULL_VECTOR;
    pos[4][0]=eye[4][0]=90.0;eye[4][2]=63.0;
    dispensers=1;disp[0]=EntIndexToEntRef(110);
    SimProp(110,"m_vecOrigin0",62.0);SimProp(110,"m_vecOrigin1",0.0);SimProp(110,"m_vecOrigin2",0.0);
    SimProp(110,"m_iHealth",150);SimProp(110,"m_iTeamNum",3);SimProp(110,"m_hBuilder",4);
    SimProp(110,"m_bBuilding",0);SimProp(110,"m_bHasSapper",0);SimProp(110,"m_bDisabled",0);
    SimProp(110,"m_iObjectType",0);SimProp(110,"m_bPlacing",0);SimProp(110,"m_bCarried",0);
    check(AnchorHeavy(1,2,945.0,true) && StrEqual(b[1].state,"guard-dispenser") && sense[1].anchor==4);
    check(!BreakLoop(1) && D2(b[1].move,NULL_VECTOR)==0.0);
    SimProp(110,"m_iTeamNum",2);
    check(AnchorHeavy(1,2,945.0,true) && StrEqual(b[1].state,"guard-engineer") && !sense[1].station);
    SimProp(110,"m_iTeamNum",3);
    role[1]=TFClass_Medic;
    check(!BaseThreat(1,2));
    pos[2][0]=eye[2][0]=456.0; speed[2][0]=-377.0;
    check(BaseThreat(1,2));
    SimProp(1,"slot1",105); SimProp(1,"m_hActiveWeapon",105); gun[1]=105;
    SimProp(105,"m_flChargeLevel",0.55);SimProp(105,"m_hHealingTarget",4);SimProp(105,"m_bChargeRelease",0);
    Medic(1,2);
    check(StrEqual(b[1].state,"medic-escape") && sense[1].withdrawals==1 && b[1].move[0]<0.0);
    b[1].keys=0;
    SimProp(105,"m_flChargeLevel",1.0);
    Medic(1,2);
    check((b[1].keys&IN_ATTACK2)!=0);
    cvAnchor=view_as<ConVar>(0);
    check(!BaseThreat(1,2) && !AnchorHeavy(1,2,456.0,true));
}
void RevisionNine()
{
    Sense9(); Routes9(); Epic9(); Team9();
    Kits9(); Jump9(); Commands9();
    print("Loadout rollback, rocket inputs, launch evidence and shovel interlocks OK\n");
    print("Perception, markers, routes, burst evidence and support OK\n");
}

void Soldier9()
{
    TestRoom9();
    role[1]=TFClass_Soldier;
    hp[1]=maxHP[1]=200;
    SimProp(1,"hp",200);
    SimProp(1,"m_iClass",TFClass_Soldier);
    SimProp(1,"slot0",113);SimProp(1,"slot1",124);SimProp(1,"slot2",123);
    SimProp(113,"m_iClip1",4);SimProp(113,"m_hOwner",1);SimProp(113,"m_iItemDefinitionIndex",18);
    SimProp(123,"m_iItemDefinitionIndex",6); SimProp(124,"m_iItemDefinitionIndex",10);
    SimProp(1,"m_hActiveWeapon",113); gun[1]=113;
    SimProp(1,"m_flNextAttack",0.0);SimProp(113,"m_flNextPrimaryAttack",0.0);
    SimProp(1,"equipFail",0);SimProp(1,"bootFail",0);SimProp(1,"itemFail",0);
    SimProp(1,"rosterSim",1);SimProp(1,"bossData",0);SimProp(1,"isMinion",0);
    itemAPI=true;
    sense[1].equipAt=now-0.1;
    attachBoots=true;
}
void Kits9()
{
    for (int n=1;n<=9;n++)
    {
        TFClassType cls=view_as<TFClassType>(n);
        if (cls==TFClass_Spy) check(!Loadout(cls,0,1));
        else check(Loadout(cls,0,1)!=Loadout(cls,1,1));
    }
    check(Loadout(TFClass_Soldier,0,2)==1 && Loadout(TFClass_Soldier,1,2)==2 && !Loadout(TFClass_Soldier,2,2));
    Soldier9();
    act[1].summon=true;
    EquipSet(1);
    check(!sense[1].equips);
    act[1].summon=false;
    mainBoss[1]=true;
    EquipSet(1);
    check(!sense[1].equips);
    mainBoss[1]=false;
    itemAPI=false;
    EquipSet(1);
    check(!sense[1].equips);
    itemAPI=true;
    sense[1].equipAt=now-0.1;
    check(!StockFor(0,228) && !StockFor(2,416) && StockFor(2,6));
    EquipSet(1);
    check(sense[1].equips==2 && BootsOn(1) && sense[1].equippedItem==416);
    check(GetPlayerWeaponSlot(1,0)==113 && GetPlayerWeaponSlot(1,1)==-1 && GetPlayerWeaponSlot(1,2)==121);
    EquipSet(1);
    check(sense[1].equips==2);
    Soldier9();
    SimProp(1,"equipFail",1);SimProp(1,"bootFail",1);
    EquipSet(1);
    check(!sense[1].equips && !BootsOn(1) && sense[1].skipped==2);
    check(GetPlayerWeaponSlot(1,1)==124 && GetPlayerWeaponSlot(1,2)==123);
    Soldier9();
    attachBoots=false;
    EquipSet(1);
    check(sense[1].equips==1 && !BootsOn(1) && GetPlayerWeaponSlot(1,1)==124);
    Soldier9();
    check(StandardSet(1,0,228,"tf_weapon_rocketlauncher") && GetPlayerWeaponSlot(1,0)==125);
    check(!StandardSet(1,0,228,"tf_weapon_rocketlauncher"));
}
void Jump9()
{
    Soldier9();
    pos[2][0]=eye[2][0]=-244.0;
    hp[1]=53;
    check(!SoldierMove(1,2,244.0,true));
    hp[1]=200;
    check(!SoldierMove(1,2,244.0,false));
    SimProp(113,"m_iClip1",0);
    check(!SoldierMove(1,2,244.0,true));
    SimProp(113,"m_iClip1",3);
    SimProp(1,"book",1);
    check(!SoldierMove(1,2,244.0,true));
    now+=1.0;
    SimProp(1,"book",0); SimProp(1,"pit",1);
    check(!RocketLane(1,0.0,413.0,sense[1].goal));
    check(!SoldierMove(1,2,244.0,true));
    now+=1.0;
    SimProp(1,"pit",0);
    check(SoldierMove(1,2,244.0,true) && sense[1].jumpMode==1 && b[1].move[0]>0.0);
    int mask=IN_JUMP|IN_ATTACK;
    float view[3];
    SoldierInput(1,now,mask,view);
    check(mask==0 && !sense[1].jumps);
    SimProp(113,"m_flNextPrimaryAttack",now+0.2);
    SoldierInput(1,now,mask,b[1].look);
    check(mask==0);
    now+=0.24;
    SoldierInput(1,now,mask,b[1].look);
    check(mask==(IN_JUMP|IN_DUCK|IN_ATTACK) && sense[1].jumps==1 && sense[1].jumpMode==2);
    SoldierInput(1,now+0.015,mask,b[1].look);
    check(mask==IN_DUCK);
    now+=0.13;
    check(SoldierMove(1,2,244.0,true) && !sense[1].jumpOK);
    now+=0.4;
    check(!SoldierMove(1,2,244.0,true) && sense[1].canceled==1);
    check(!SoldierMove(1,2,244.0,true));
    now+=2.2;
    check(SoldierMove(1,2,244.0,true));
    SoldierInput(1,now,mask,b[1].look);
    now+=0.12;
    grounded[1]=false;
    speed[1][2]=416.0;
    SimProp(113,"m_iClip1",2);
    check(SoldierMove(1,2,244.0,true) && sense[1].jumpMode==3 && sense[1].jumpOK==1 && StrEqual(b[1].state,"rj-escape"));
    grounded[1]=true;
    check(!SoldierMove(1,2,244.0,true) && !sense[1].jumpMode);
    Soldier9();
    EquipSet(1);
    pos[2][0]=eye[2][0]=-446.0;
    cvJumpSoldier=view_as<ConVar>(1);
    check(!SoldierMove(1,2,446.0,true));
    cvJumpSoldier=view_as<ConVar>(2);
    check(SoldierMove(1,2,446.0,true) && sense[1].gardening==2);
    SoldierInput(1,now,mask,b[1].look);
    check((mask&IN_ATTACK)!=0);
    now+=0.15;
    grounded[1]=false;
    SimProp(1,"air",1);SimProp(1,"m_nPlayerCondEx2",1<<(view_as<int>(TFCond_BlastJumping)-64));SimProp(113,"m_iClip1",3);
    check(SoldierMove(1,2,354.0,true));
    check(sense[1].jumpOK==1);
    check(EntRefToEntIndex(b[1].weapon)==121);
    check(!(b[1].keys&IN_ATTACK));
    now+=0.57;
    gun[1]=121;
    SimProp(1,"m_hActiveWeapon",121);
    speed[1][2]=-80.0;
    pos[1][0]=-375.0;
    check(SoldierMove(1,2,71.0,true) && (b[1].keys&IN_ATTACK)!=0);
    mask=b[1].keys;
    SoldierInput(1,now,mask,b[1].look);
    check((mask&IN_ATTACK)!=0 && sense[1].swings==1);
    SoldierInput(1,now+0.015,mask,b[1].look);
    check(!(mask&IN_ATTACK) && sense[1].swings==1);
}

// Feed actual OnPlayerRunCmd including aim, weapon arbitration and buttons.
void Commands9()
{
    Soldier9();
    running=ready=true;
    g_CvarEnable=g_CvarBossEnable=g_CvarRedEnable=view_as<ConVar>(1);
    pos[2][0]=eye[2][0]=-300.0;
    SimProp(2,"eye0",-300.0);
    float vel[3],ang[3];
    int mask,sent,both,first;
    for (int k;k<63;k++)
    {
        now+=0.015;
        SimProp(1,"clock",now);
        if (!(k%8))
        {
            b[1].valid=now+0.32;
            b[1].keys=0;
            b[1].walk=b[1].aim=false;
            check(SoldierMove(1,2,300.0,true));
        }
        mask=IN_ATTACK|IN_JUMP;
        check(Cmd(1,mask,vel,ang)==Plugin_Changed);
        if (mask&IN_ATTACK) { sent++; if (!first) first=k+1; }
        if ((mask&(IN_DUCK|IN_ATTACK|IN_JUMP))==(IN_DUCK|IN_ATTACK|IN_JUMP))
        {
            check(ang[0]>=50.0 && vel[0]<0.0 && k>6);
            both++;
        }
        SimProp(1,"angles1",ang[1]);
        SimProp(1,"angles0",ang[0]);
    }
    check(sent==1 && both==1 && sense[1].jumps==1 && !sense[1].jumpOK);
    print("Rocket: single combined command at sample ");printnum(first);
    TestRoom9();
    role[1]=TFClass_Scout;
    mainBoss[1]=b[1].boss=job6[1].shield=cap[1].wall=true;
    mainBoss[2]=false;
    SimProp(1,"slot0",118); SimProp(1,"slot2",102);
    SimProp(101,"m_iClip1",12);
    int opens;
    for (int k;k<42;k++)
    {
        now+=0.015;
        SimProp(1,"clock",now);
        if (!(k%8))
        {
            b[1].valid=now+0.32;
            b[1].keys=0;
            b[1].walk=b[1].aim=false;
            int danger;
            int enemy=Hunt(1,danger);
            if (enemy) check(Attack(1,enemy,945.0,true,true)==Pistol);
        }
        mask=IN_ATTACK;
        check(Cmd(1,mask,vel,ang)==Plugin_Changed);
        if (mask&IN_ATTACK)
        {
            check(k>20 && gun[1]==101 && (mask&IN_ATTACK2)==0);
            opens++;
        }
        SimProp(1,"angles0",ang[0]);SimProp(1,"angles1",ang[1]);
    }
    check(opens>4 && sense[1].firstTrigger>0.0);
    SimProp(1,"screen",1);
    now+=0.07;SimProp(1,"clock",now);
    mask=IN_ATTACK;
    check(Cmd(1,mask,vel,ang)==Plugin_Changed && (mask&IN_ATTACK)==0);
    SimProp(1,"screen",0);
}

void RevisionTen()
{
    cvEye=cvTactics=cvTrap=cvBallistic=cvShield=cvSync=view_as<ConVar>(1);
    for (int size=1;size<=24;size++)
        for (int h;h<=4;h++)
            for (int includeBoss;includeBoss<2;includeBoss++)
            {
                int count;
                bool spy;
                for (int slot;slot<size;slot++)
                {
                    TFClassType pick=TeamSlot(slot,size,h,3,includeBoss!=0,1);
                    if (pick==TFClass_Medic) count++;
                    if (pick==TFClass_Spy || pick==TFClass_Unknown) spy=true;
                }
                int need=size>=11 ? 3 : (size>=6 ? 2 : (includeBoss && size<3 ? 0 : 1));
                check(!spy && count==(h<need ? need-h : 0));
            }
    check(TeamSlot(0,11,0,0,false,1)!=TFClass_Medic);
    TestRoom9();
    role[1]=TFClass_Scout;
    team[4]=team[2];
    alive[4]=minion[4]=true;
    hidden[4]=invuln[4]=primed[4]=false;
    pos[2][0]=eye[2][0]=450.0;
    pos[4]=pos[2]; eye[4]=eye[2];
    pos[4][0]=eye[4][0]=537.0;
    check(EnemyBoss(1)==4 && EnemyBoss(1,true)==2);
    pos[4][0]=eye[4][0]=948.0;
    check(EnemyBoss(1)==2);
    robot[4]=buster[4]=true;
    check(EnemyBoss(1)==4);
    pos[4][0]=eye[4][0]=250.0;
    primed[4]=true;
    blastZone[4]=300.0;
    check(BlastEscape(1)==4 && EnemyBoss(1)==2);
    Merc(1,2);
    check(StrEqual(b[1].state,"evade-buster") && b[1].move[0]<0.0);
    primed[4]=buster[4]=robot[4]=minion[4]=alive[4]=false;
    View10();
    Routes10();
    Demo10();
    Support10();
    print("Squad counts, bot eyes, search recovery, adds, traps, shield, cover and airblast OK\n");
}
void View10()
{
    TestRoom9();
    mainBoss[2]=false;
    b[1].boss=mainBoss[1]=true;
    role[1]=TFClass_DemoMan;
    pos[2][0]=eye[2][0]=-80.0;
    SimProp(2,"eye0",-80.0);
    SimProp(1,"slot2",102);
    SimProp(1,"m_hActiveWeapon",102);
    gun[1]=102;
    int mask,validHits;
    float previous,vel[3],view[3],observed[3];
    // A sentry held our view at yaw zero. A new focus is directly behind.
    check(!AssaultSentry(1,80.0));
    b[1].aim=true;
    b[1].look[1]=0.0;
    b[1].keys=IN_ATTACK;
    TrackFocus(1,2,Melee,102);
    noticed[1][2]=now-0.4;
    for (int k;k<65;k++)
    {
        now+=0.015;
        SimProp(1,"clock",now);
        SimProp(1,"angles1",0.0); // external NextBot yaw write every tick
        b[1].valid=now+0.32;
        sampledAt[1][2]=now;
        check(Cmd(1,mask,vel,view)==Plugin_Changed);
        GetClientEyeAngles(1,observed);
        check(AngleError(previous,view[1])<4.53 && AngleError(observed[1],view[1])<=1.81);
        previous=view[1];
        if (mask&IN_ATTACK) { check(AngleError(observed[1],180.0)<20.0); validHits++; }
    }
    check(validHits>5 && fight[1].facingFix>20 && AngleError(previous,180.0)<0.2);
    print("Repeated external yaw resets, aligned attack commands: ");printnum(validHits);
    SimProp(2,"eye0",130.0);
    now+=0.05;SimProp(1,"clock",now);
    check(Cmd(1,mask,vel,view)==Plugin_Changed && !(mask&IN_ATTACK));
}
void Routes10()
{
    TestRoom9();
    mainBoss[1]=b[1].boss=true;
    mainBoss[2]=false;
    b[1].target=0;
    check(RunHeadroom(1,0.0,195.0));
    SimProp(1,"book",1);
    check(!RunHeadroom(1,0.0,195.0));
    SimProp(1,"book",0);
    SimProp(1,"shelf",1);
    pos[1][2]=180.0; eye[1][2]=243.0;
    check(!StalledHunt(1));
    now+=1.7;
    check(StalledHunt(1) && fight[1].shelfDrops==1 && b[1].landing[2]==0.0 && b[1].move[0]>0.0);
    SimProp(1,"pit",1);
    check(!ShelfExit(1,0));
    SimProp(1,"pit",0);
    SimProp(1,"shelf",0);
}
void DemoRoom10()
{
    Soldier9();
    role[1]=TFClass_DemoMan;
    SimProp(1,"m_iClass",TFClass_DemoMan);
    SimProp(1,"slot0",128);SimProp(1,"slot1",126);SimProp(1,"slot2",132);
    SimProp(126,"m_iItemDefinitionIndex",20);SimProp(126,"m_iClip1",8);
    SimProp(126,"m_hOwner",1);SimProp(128,"m_hOwner",1);SimProp(132,"m_hOwner",1);
    SimProp(128,"m_iItemDefinitionIndex",19);SimProp(132,"m_iItemDefinitionIndex",1);
    SimProp(128,"m_iClip1",4);
    SimProp(1,"m_hActiveWeapon",126);gun[1]=126;
    SimProp(1,"clock",now);
    pos[2][0]=eye[2][0]=450.0;
    SimProp(2,"eye0",450.0);
}
void Demo10()
{
    DemoRoom10();
    float simple[3],led[3];
    check(PipeSolution(1,2,1200.0,0.0,false,simple,true));
    speed[2][1]=320.0;
    check(PipeSolution(1,2,1200.0,0.0,false,led,true) && led[1]>simple[1]+93.0);
    SimProp(1,"screen",1);
    check(!PipeSolution(1,2,1200.0,0.0,false,led,true));
    SimProp(1,"screen",0);speed[2][1]=0.0;
    check(Traps(1,2,450.0,true) && fight[1].trackArc==1 && (b[1].keys&IN_ATTACK)!=0);
    int mask=b[1].keys;
    TrapInput(1,now,mask);
    check(fight[1].chargeAt==now && (mask&IN_ATTACK)!=0);
    TrapInput(1,now+0.07,mask);
    check((mask&IN_ATTACK)!=0 && !fight[1].stickyIssued);
    TrapInput(1,now+0.20,mask);
    check(!(mask&IN_ATTACK) && fight[1].stickyIssued==1 && !fight[1].trackArc);
    SimProp(127,"m_hThrower",1);SimProp(127,"m_vecOrigin0",440.0);
    RegisterSticky(EntIndexToEntRef(127));
    check(fight[1].stickySeen==1 && !Fuse(1,2,20));
    now+=0.64;
    check(!Fuse(1,2,20) && Fuse(1,2,1150));
    now+=0.26;
    pos[1][0]=330.0;
    check(!Fuse(1,2,20));
    pos[1][0]=0.0;
    check(Fuse(1,2,20) && Traps(1,2,450.0,true) && (b[1].keys&IN_ATTACK2)!=0);
    mask=b[1].keys;
    TrapInput(1,now,mask);
    check((mask&IN_ATTACK2)!=0 && fight[1].stickyBoom==1 && !(b[1].keys&IN_ATTACK2));
    SimProp(127,"m_hThrower",2);
    check(!Fuse(1,2,20));
    DemoRoom10();
    SimProp(1,"bootFail",1);
    check(!StandardSet(1,1,131,"tf_wearable_demoshield") && GetPlayerWeaponSlot(1,1)==126);
    SimProp(1,"bootFail",0);
    check(StandardSet(1,1,131,"tf_wearable_demoshield") && EntRefToEntIndex(fight[1].shield)==131);
    check(StandardSet(1,2,132,"tf_weapon_sword") && GetPlayerWeaponSlot(1,2)==130);
    SimProp(1,"m_flChargeMeter",100.0);
    SimProp(1,"m_hActiveWeapon",130);gun[1]=130;
    check(Duel(1,2,450.0,true) && (b[1].keys&IN_ATTACK2)!=0 && fight[1].shieldRush==1);
    now+=0.3;pos[2][0]=eye[2][0]=88.0;b[1].keys=0;
    check(Duel(1,2,88.0,true) && (b[1].keys&IN_ATTACK)!=0 && StrEqual(b[1].state,"sword-strike"));
    now+=0.23; b[1].keys=0;
    SimProp(130,"m_flNextPrimaryAttack",now+0.5);
    check(Duel(1,2,88.0,true) && !(b[1].keys&IN_ATTACK) && b[1].move[0]<0.0);
    SimProp(130,"m_flNextPrimaryAttack",0.0);
}
void Support10()
{
    TestRoom9();
    role[1]=TFClass_Engineer;
    b[1].buildGoal[0]=112.0;
    ClosePlot(1);
    check(BadPlot(1,pos[1]) && !BadPlot(1,pos[2]));
    SimProp(104,"m_bDisabled",0);SimProp(104,"m_bBuilding",0);SimProp(104,"m_bHasSapper",0);
    SimProp(104,"m_bPlacing",0);SimProp(104,"m_bCarried",0);
    SimProp(104,"m_iHealth",150);SimProp(104,"m_iAmmoShells",150);SimProp(104,"m_hBuilder",1);
    SimProp(104,"m_vecOrigin0",95.0);SimProp(104,"m_vecOrigin1",0.0);SimProp(104,"m_vecOrigin2",0.0);
    sentries=1;sentry[0]=EntIndexToEntRef(104);
    pos[2][0]=348.0;
    check(TowerCover(1,2,104,348.0) && StrEqual(b[1].state,"eng-cover"));
    pos[2][1]=218.0;
    check(TowerCover(1,2,104,D(pos[1],pos[2])) && fight[1].pivots==1 && b[1].move[1]<0.0);
    SimProp(104,"m_iHealth",0);
    check(!TowerCover(1,2,104,348.0));
    shop[1].source=sentry[0];
    sentries=0;
    pos[2][0]=eye[2][0]=693.0;
    pos[2][1]=eye[2][1]=0.0;
    now+=0.12;
    check(Engineer(1,2,693.0,true) && fight[1].brokenUntil>now && b[1].defend>now &&
        StrEqual(b[1].state,"eng-escape") && b[1].move[0]<0.0);
    TestRoom9();
    role[1]=TFClass_Medic;
    SimProp(1,"slot1",105);
    SimProp(105,"m_hHealingTarget",-1);
    SimProp(107,"m_hOwner",3);SimProp(107,"m_iTeamNum",3);
    SimProp(107,"m_vecOrigin0",184.0);SimProp(107,"m_vecOrigin2",12.0);
    SimProp(107,"m_iHealth",3);
    revives=1;markers[0]=EntIndexToEntRef(107);
    gun[1]=105;
    b[1].supply=EntIndexToEntRef(108);b[1].supplyType=GET_AMMO;
    act[1].escapeUntil=now+3.0;
    Medic(1,2);
    check(b[1].job==markers[0] && fight[1].rescues==1 && !b[1].supply && act[1].escapeUntil<now);
    b[1].valid=now+0.25;
    check(!JobFree(4,markers[0]));
    now+=0.12;
    SimProp(105,"m_hHealingTarget",107);
    SimProp(107,"m_iHealth",19);
    Medic(1,2);
    check(fight[1].rescueSuccess==1);
    pos[2][0]=eye[2][0]=163.0;
    Medic(1,2);
    check(b[1].job!=markers[0] && JobFree(4,markers[0]));
    SimProp(105,"m_hHealingTarget",-1);
    TestRoom9();
    role[1]=TFClass_Pyro;
    SimProp(1,"slot0",129);SimProp(1,"slot1",-1);SimProp(1,"slot2",-1);
    SimProp(129,"m_hOwner",1);SimProp(129,"m_iItemDefinitionIndex",21);SimProp(129,"m_iPrimaryAmmoType",1);
    SimProp(1,"ammo1",200);SimProp(1,"m_hActiveWeapon",129);gun[1]=129;
    pos[2][0]=eye[2][0]=145.0;SimProp(2,"eye0",145.0);
    Merc(1,2);
    check((b[1].keys&IN_ATTACK2)!=0 && StrEqual(b[1].state,"blast-back") && b[1].move[0]<0.0);
    now+=0.68;b[1].keys=0;
    Merc(1,2);
    check(!(b[1].keys&IN_ATTACK2) && StrEqual(b[1].state,"blast-back") && b[1].move[0]<0.0);
}

void Elevation10(int side)
{
    FreshBot();
    nPads=sentries=dispensers=harms=scarCount=sweeps=noBuild=0;
    cvHigh=cvTactics=view_as<ConVar>(1);
    cvBudget=view_as<ConVar>(3);
    pos[1][0]=896.0;pos[1][1]=128.0*float(side);pos[1][2]=-31.0;
    pos[2][0]=-750.0;pos[2][1]=float(side)*328.0;pos[2][2]=-31.0;
    eye[1]=pos[1];eye[1][2]+=63.0;
    eye[2]=pos[2];eye[2][2]+=63.0;
    team[1]=2; team[2]=3;
    plans=expanded=nTraces=0;
    role[1]=TFClass_Engineer;
    cvExplore=view_as<ConVar>(1);
    NewJourney(1);
    trek[1].spawn=pos[1];
    check(!SurveyNest(1,2,1650.0,false) && b[1].buildUntil>now && tac[1].topSite && b[1].buildGoal[2]>pos[1][2]+80.0);
    cvExplore=null;
    {
        print("Desk engineer selected rise HU: "); printnum(RoundToNearest(b[1].buildGoal[2]-pos[1][2]));
        print("Desk engineer traces: "); printnum(nTraces);
    }
    for (int n;n<2;n++)
    {
        role[1]=n ? TFClass_Sniper : TFClass_Heavy;
        plans=expanded=nTraces=0;
        pathGoal[1]=remain[1]=0; nextPlan[1]=0.0;
        fight[1].highCheck=fight[1].highUntil=0.0;
        bool result=Ridge(1,2,n!=0);
        check(result && fight[1].ridge[2]>pos[1][2]+50.0);
        if (n) print("Desk sniper selected rise HU: ");
        else print("Desk heavy selected rise HU: ");
        printnum(result ? RoundToNearest(fight[1].ridge[2]-pos[1][2]) : 0);
    }
    cvTactics=null;
}

// Thin lower cover of a book. The player's 48-HU hull can be supported
// by the lip while the centre / downward ray lies outside the book.
void BookCase10(int side)
{
    int tries,ok,blocked;
    for (int y=404;y<=716;y+=78)
    for (int x=505;x<=513;x+=4)
    {
        FreshBot();
        b[1].boss=mainBoss[1]=true;
        mainBoss[2]=false;
        b[1].target=0;
        hp[1]=8100;
        pos[1][0]=float(x);
        pos[1][1]=float(y*side);
        pos[1][2]=102.1;
        eye[1]=pos[1];eye[1][2]+=63.0;
        if (Clearance(pos[1],pos[1],1.0)<0.99) continue;
        tries++;
        if (!RunHeadroom(1,0.0,132.0)) blocked++;
        fight[1].idleFrom=pos[1];
        fight[1].idleSince=now-1.8;
        nTraces=0;
        if (!StalledHunt(1)) continue;
        Brake(1);
        if (b[1].dropUntil>now && b[1].landing[2]<pos[1][2]-66.0 && b[1].move[0]<0.0 &&
            b[1].aim && Cosine(DegToRad(b[1].look[1])-Yaw(NULL_VECTOR,b[1].move))>0.98) ok++;
    }
    check(tries==15 && blocked==tries && ok==tries);
    print("Book samples: ");printnum(tries);
    print("Book blocked jumps: ");printnum(blocked);
    print("Book safe lower routes commanded: ");printnum(ok);
}

void RevisionEleven()
{
    Soldier9();
    int oldLife=lifeId[1];
    ticket[1]=oldLife;
    check(LiveOrder(1));
    SimProp(1,"m_iClass",TFClass_Heavy);
    check(!LiveOrder(1));
    SimProp(1,"m_iClass",TFClass_Soldier);
    SimProp(1,"isEnemy",1);
    check(!LiveOrder(1));
    SimProp(1,"isEnemy",0);
    check(LiveOrder(1));
    Reset(1);
    Soldier9();
    check(lifeId[1]!=oldLife && !LiveOrder(1));
    ticket[1]=lifeId[1];
    check(LiveOrder(1));
    cvInventory=view_as<ConVar>(0);
    EquipSet(1);
    check(!sense[1].equips && GetPlayerWeaponSlot(1,1)==124 && GetPlayerWeaponSlot(1,2)==123);
    check(!StandardSet(1,0,228,"tf_weapon_rocketlauncher"));
    check(GetPlayerWeaponSlot(1,0)==113);
    SimProp(1,"m_iClass",TFClass_Medic);
    SimProp(1,"slot0",116);
    SimProp(1,"slot1",105);
    EquipMedic(1);
    check(!act[1].weaponChanges && GetPlayerWeaponSlot(1,0)==116);
    cvInventory=view_as<ConVar>(1);
    Soldier9();
    check(!StandardSet(1,1,133,"tf_wearable"));
    check(GetPlayerWeaponSlot(1,1)==124 && !BootsOn(1));
    SimProp(1,"invSwitch",1);
    check(!StandardSet(1,0,228,"tf_weapon_rocketlauncher"));
    check(GetPlayerWeaponSlot(1,0)==116);
    SimProp(1,"invSwitch",0);
    Soldier9();
    SimProp(1,"invStolen",1);
    SimProp(125,"removed",0);
    check(!StandardSet(1,0,228,"tf_weapon_rocketlauncher"));
    check(GetPlayerWeaponSlot(1,0)==113 && !Prop(125,"removed") && Owner(125,"m_hOwnerEntity")==2);
    SimProp(1,"invStolen",0);
    Soldier9();
    check(StandardSet(1,0,228,"tf_weapon_rocketlauncher"));
    cvRegen=view_as<ConVar>(0);
    cvRoster=g_CvarEnable=g_CvarRedEnable=view_as<ConVar>(1);
    ready=true;
    SimProp(1,"FF2mode",2);SimProp(2,"bossData",3);SimProp(2,"isBot",0);
    SimProp(1,"m_iClass",TFClass_Spy);
    SimProp(1,"m_iDesiredPlayerClass",TFClass_Spy);
    int before=Prop(1,"regen");
    AssignBots(false);
    check(Prop(1,"regen")==before && TF2_GetPlayerClass(1)==TFClass_Spy);
    check(Prop(1,"m_iDesiredPlayerClass")!=view_as<int>(TFClass_Spy));
    for (int n;n<30;n++)
    {
        running=mapLive=configured=true;
        b[1].keys=IN_ATTACK; b[1].controlled=true; b[1].locked=114;
        pending=3; served=1; deadline=80.0;
        int gen=scheduledRound;
        OnMapEnd();
        check(!mapLive && !running && !configured && scheduledRound!=gen);
        check(!served && !pending && !b[1].keys && !b[1].controlled && !b[1].locked && deadline==0.0);
        check(Think(null)==Plugin_Continue && !running);
        OnGameFrame();
        OnConfigsExecuted();
        check(!running && !configured);
    }
    print("Map end, stale timers/lives, roster, inventory isolation & owner checks OK\n");
}
int Military11()
{
    TestRoom9();
    SimProp(1,"desk",1);
    cvLearn=cvPads=cvMoving=view_as<ConVar>(1);
    float spawn[17][3]={
        {64.0,-320.0,65.0},{64.0,-448.0,65.0},{128.0,-320.0,65.0},{128.0,-448.0,65.0},
        {192.0,-448.0,65.0},{192.0,-320.0,65.0},{64.0,-384.0,65.0},{192.0,-384.0,65.0},
        {832.0,-320.0,65.0},{896.0,-320.0,65.0},{960.0,-320.0,65.0},{960.0,-384.0,65.0},
        {960.0,-448.0,65.0},{896.0,-448.0,65.0},{832.0,-448.0,65.0},{832.0,-384.0,65.0},
        {600.752,2198.68,65.0}};
    float ground[3];
    int base[17],peak;
    check(!nodes && !fileNodes && !nPads && !harms);
    deadline=11.0;
    nTraces=0;
    pos[1]=spawn[0];
    Observe(1);
    check(!nodes && observations==1);
    deadline=0.0;
    for (int n;n<17;n++)
    {
        check(Floor(spawn[n],ground,80.0));
        base[n]=TrailNode(ground);
        check(base[n]>0 && D(ground,centre[base[n]])<=101.0);
    }
    int ticks;
    while (growNode<=nodes && ticks<900 && nodes<MAX_GROWTH)
    {
        now+=0.12; nTraces=traceBase=0;
        deadline=13.0; sliceExpired=false;
        Grow();
        if (nTraces>peak) peak=nTraces;
        check(nTraces<=280 && nodes<=MAX_NODES && edges<=MAX_EDGES);
        ticks++;
    }
    deadline=0.0;
    int paths;
    for (int n;n<16;n++)
        if (Search(1,base[n],base[16],0,0.0)) paths++;
    print("Military (125 world solids, no NAV). Ticks / nodes / edges / peak growth traces / connected RED to BLU of 16\n");
    printnum(ticks);printnum(nodes);printnum(edges);printnum(peak);printnum(paths);
    check(!fileNodes && nodes>20 && edges>nodes && paths==16);
    ClearGraph();
    check(nodes==0 && edges==0 && growNode==1 && !remain[1]);
    print("Military assertions: ");printnum(tests);
    return 0;
}
void JourneyRoom()
{
    TestRoom9();
    NewJourney(1);
    trek[1].first=now;
    cvExplore=cvPads=cvHigh=cvEdges=view_as<ConVar>(1);
    g_CvarStuckTime=view_as<ConVar>(1.1);
    SimProp(1,"stepZ",0.0);
    SimProp(1,"shelf",0);
    SimProp(1,"traceHit",0);
    SimProp(1,"desk",1);
    SimProp(1,"condition",0);
    SimProp(2,"condition",0);
}
int TravelMine()
{
    JourneyRoom();
    mineMap=true;
    int exits;
    float x[]={-220.0,-220.0,-220.0,-220.0,-220.0,-368.0,-368.0,-296.0,-296.0,-296.0,-296.0};
    float y[]={807.178,760.0,712.0,672.0,628.0,628.0,808.0,808.0,756.0,708.0,628.0};
    float speeds[]={230.0,275.0,320.0,400.0};
    for (int h;h<sizeof(speeds);h++)
    for (int m;m<11;m++)
    {
        NewJourney(1);
        trek[1].first=now;
        pos[1][0]=x[m];pos[1][1]=y[m];pos[1][2]=64.0;
        speed[1]=NULL_VECTOR;
        for (int k;k<150;k++)
        {
            now+=0.12;
            if (!MineDoor(1)) break;
            // Simple input integration. Swept 48-wide hull, not TF2 physics.
            float p[3];p=pos[1];
            float ratio=MinF(1.0,speeds[h]/MaxF(1.0,D2(b[1].move,NULL_VECTOR)));
            for (int a;a<2;a++)
            {
                speed[1][a]=b[1].move[a]*ratio;
                p[a]+=speed[1][a]*0.12;
            }
            float lo[3]={-24.0,-24.0,15.0},hi[3]={24.0,24.0,82.0};
            TR_TraceHullFilter(pos[1],p,lo,hi,MASK_PLAYERSOLID,NoPlayers,1);
            if (!TR_StartSolid() && TR_GetFraction()>0.998) pos[1]=p;
            if (pos[1][0]>=55.0) { exits++; break; }
            if (k==149) { printnum(m);printnum(RoundToNearest(pos[1][0]));printnum(RoundToNearest(pos[1][1])); }
        }
    }
    print("Minegay door RED exits, 48 HU hull: ");printnum(exits);
    check(exits==44);
    // Four approaches outside the house, walked on the actual world brushes.
    NewJourney(1);
    role[1]=TFClass_Engineer;
    pos[1][0]=68.0;pos[1][1]=480.0;pos[1][2]=68.0;
    pos[2][0]=2540.0;pos[2][1]=1000.0;pos[2][2]=65.0;
    trek[1].spawn[0]=-220.0;
    trek[1].first=now;
    cvBudget=view_as<ConVar>(3);
    int reaches;
    rotation=0;
    for (int k;k<110;k++)
    {
        if (pos[1][1]<=73.0 && FloatAbs(pos[1][0]-1216.0)<36.0) { reaches++;break; }
        now+=0.12;nTraces=plans=expanded=0;
        b[1].walk=false;
        if (!MineSurvey(1,2) || !b[1].walk) break;
        float p[3],land[3];
        p=pos[1];
        float ratio=MinF(1.0,300.0/MaxF(1.0,D2(b[1].move,NULL_VECTOR)));
        for (int a;a<2;a++) p[a]+=b[1].move[a]*ratio*0.12;
        if (Clearance(pos[1],p)<0.99 || !Floor(p,land,45.0)) break;
        pos[1]=land;
    }
    print("Engineer end x/y, stair approach: ");printnum(RoundToNearest(pos[1][0]));printnum(RoundToNearest(pos[1][1]));
    check(reaches==1);
    // Bottom two risers and seven consecutive treads of the outdoor stairs.
    float faces[]={32.0,0.0,-160.0,-192.0,-224.0,-256.0,-288.0,-320.0,-352.0};
    int risers;
    for (int k;k<9;k++)
    {
        NewJourney(1);
        now+=0.65;
        pos[1][0]=1216.0;pos[1][1]=faces[k]+25.0;pos[1][2]=64.1+float(k)*32.0;
        b[1].jumpNext=0.0;b[1].keys=0;
        if (Tread(1,-1.570796) && (b[1].keys&IN_DUCK) && b[1].jumpEnd>now && b[1].move[1]<0.0) risers++;
        else { print("missed riser ");printnum(k); }
    }
    print("Minegay 32 HU risers with duck+jump command: ");printnum(risers);
    check(risers==9);
    NewJourney(1);
    pos[1][0]=2438.0;pos[1][1]=956.0;pos[1][2]=64.0;eye[1]=pos[1];eye[1][2]+=65.0;
    mainBoss[1]=true;
    SimProp(1,"slot2",102);gun[1]=102;
    SimProp(1,"traceHit",133);SimProp(133,"m_iHealth",100);
    check(DoorDuty(1) && StrEqual(b[1].state,"breach") && (b[1].keys&IN_ATTACK));
    now+=1.6;SimProp(133,"m_iHealth",35);
    check(DoorDuty(1) && trek[1].hit==35);
    now+=2.8;
    check(!Breach(1,3.141593,176.0) && trek[1].rejectBy>now);
    SimProp(133,"m_iHealth",0);now+=7.0;
    check(!Breach(1,3.141593,176.0));
    print("BLU barrier at x=2400: attack, damage tracking, timeout and no HP veto OK\n");
    return 0;
}
int TravelCrev()
{
    Crev13();
    JourneyRoom();
    creviceMap=true;
    float plates[][3]={{384.0,0.0,-2043.0},{-352.0,0.0,-2043.0},{-2144.0,384.0,-2043.0},
      {1280.0,-448.0,-2011.0},{-3968.0,-1344.0,-2043.0},{-2368.0,-384.0,-2051.0},{-1356.0,2432.0,-1275.0}};
    nPads=7;pos[2][2]=128.0;mainBoss[1]=true;
    for (int k;k<7;k++) { wantsLift[k]=true;pad[k]=plates[k];pushPower[k]=17500.0; }
    for (int k;k<7;k++)
    {
        NewJourney(1);
        grounded[1]=true;
        speed[1]=NULL_VECTOR;
        float side[3];
        float dirs[][2]={{1.0,0.0},{-1.0,0.0},{0.0,-1.0},{0.0,1.0},{0.0,1.0},{0.0,1.0},{-1.0,0.0}};
        side[0]=dirs[k][0];side[1]=dirs[k][1];
        pos[1]=plates[k];pos[1][0]+=61.0*side[0];pos[1][1]+=61.0*side[1];
        check(ChooseLift(1,2100.0)==k);
        float opening[3];check(GateVector(plates[k],opening) && GetVectorDotProduct(opening,side)>0.999);
        float startPad[3],endPad[3],mins[3]={-24.0,-24.0,0.0},maxs[3]={24.0,24.0,82.0};
        endPad=plates[k];endPad[2]+=11.0;
        Offset(endPad,Yaw(NULL_VECTOR,side),104.0,startPad);
        TR_TraceHullFilter(startPad,endPad,mins,maxs,MASK_PLAYERSOLID,NoPlayers,1);
        if (TR_StartSolid() || TR_GetFraction()<0.998) { print("rail error ");printnum(k); }
        check(!TR_StartSolid() && TR_GetFraction()>0.998);
        Offset(endPad,Yaw(NULL_VECTOR,side),-104.0,startPad);
        TR_TraceHullFilter(startPad,endPad,mins,maxs,MASK_PLAYERSOLID,NoPlayers,1);
        check(TR_StartSolid() || TR_GetFraction()<0.998);
        check(ExitPit(1) && trek[1].lift==k+1 && GetVectorDotProduct(side,b[1].move)<0.0);
        pos[1]=plates[k];
        now+=0.12;
        check(ExitPit(1) && !b[1].jumpEnd && b[1].move[0]==0.0 && b[1].move[1]==0.0);
        now+=0.24;
        check(ExitPit(1) && trek[1].plate && !JumpWorth(1,2,2100.0,2100.0,false));
        grounded[1]=false;speed[1][2]=1400.0;
        check(LiftAir(1) && !trek[1].lift && trek[1].launches==1);
        AirCourse(1);
        check(StrEqual(b[1].state,"pad-rise") && !(b[1].keys&IN_DUCK));
    }
    NewJourney(1);grounded[1]=true;
    pos[1]=pad[0];speed[1]=NULL_VECTOR;
    check(ExitPit(1));
    now+=1.3;
    check(ExitPit(1) && trek[1].lift!=1 && trek[1].missed==1);
    print("Crevice: 7 plate choices, hold, simulated departure, no early duck, failed pad reroute OK\n");
    return 0;
}
void RevisionTwelve()
{
    check(FloatAbs(DescentTime(0.0,400.0,800.0)-1.0)<0.001);
    check(DescentTime(0.0,400.0,400.0)>1.4 && DescentTime(400.0,-150.0,800.0)<0.0);
    check(DescentTime(-1000.0,400.0,4800.0)<0.3);
    ClearLimit();ffStart=100.0;hardEnd=700.0;
    check(TimeLeft(110.0,false,false,true,45.0)==590.0 && !duelEnd);
    check(TimeLeft(111.0,true,true,true,45.0)==589.0 && !duelEnd);
    check(TimeLeft(112.0,true,false,true,45.0)==45.0);
    check(TimeLeft(151.0,true,false,true,45.0)==6.0);
    check(TimeLeft(155.0,true,true,true,45.0)==545.0 && !duelEnd);
    check(TimeLeft(160.0,true,false,true,45.0)==45.0);
    check(TimeLeft(205.0,true,false,true,45.0)==0.0);
    check(TimeLeft(206.0,true,false,false,45.0)==494.0 && !duelEnd);
    check(TimeLeft(694.0,true,false,true,45.0)==6.0);
    check(TimeLeft(700.0,true,true,true,45.0)==0.0);
    check(DrawRound() && Prop(134,"win")==1 && Prop(134,"team")==0 && Prop(134,"removed")==1);
    ClearLimit();
    Soldier9();NewJourney(1);cvExplore=view_as<ConVar>(1);
    cvJumpSoldier=view_as<ConVar>(1);
    SimProp(1,"stepZ",0.0);
    hp[1]=200;
    pos[2][0]=eye[2][0]=-495.0;
    check(!BootsOn(1) && SoldierMove(1,2,495.0,true) && !sense[1].gardening);
    int mask;
    SoldierInput(1,now,mask,b[1].look);
    check(mask==(IN_JUMP|IN_DUCK|IN_ATTACK) && trek[1].rjReason==6);
    TestRoom9();NewJourney(1);
    SimProp(1,"shelf",0);SimProp(1,"stepZ",0.0);
    mainBoss[1]=true;
    grounded[1]=false;
    pos[1][0]=0.0;pos[1][2]=270.0;eye[1]=pos[1];eye[1][2]+=60.0;
    pos[2][0]=eye[2][0]=50.0;pos[2][2]=0.0;
    speed[2][0]=250.0;
    speed[1][2]=-105.0;
    float aim[3];
    check(AirGoal(1,2,aim) && aim[0]>120.0);
    SimProp(1,"pit",1);
    pos[2][0]=eye[2][0]=30.0;
    check(AirGoal(1,2,aim) && aim[0]==30.0);
    speed[2][0]=0.0;
    cap[1].down=true;
    b[1].airAt=now-3.5;
    AirCourse(1);
    check(trek[1].down==1 && (b[1].keys&IN_DUCK) && b[1].look[0]>60.0);
    pos[1][0]=eye[1][0]=200.0;
    b[1].keys=0;now+=0.21;
    AirCourse(1);
    check(!(b[1].keys&IN_DUCK));
    check(!JumpWorth(1,2,280.0,0.0,false) && !JumpWorth(1,2,1400.0,1000.0,false));
    print("Timers, revive cancellation, draw input, defensive stock RJ, prediction, cliff fallback & weighdown OK\n");
}

void Crev13()
{
    JourneyRoom();creviceMap=true;
    float xy[][2]={{-129.0,2727.0},{-32.0,2688.0},{-160.0,2641.0},{13.0,2831.0},{-240.0,2805.0},{-203.0,2654.0},{-352.0,2880.0},{64.0,2880.0}};
    float maxSpeed[]={230.0,300.0,320.0,400.0};
    mainBoss[1]=false;team[1]=2;grounded[1]=true;
    role[1]=TFClass_Engineer;
    pos[2][0]=600.0;pos[2][1]=-275.0;pos[2][2]=0.0;
    int exits,pitches;
    for (int m;m<sizeof(xy);m++)
    for (int s;s<4;s++)
    {
        NewJourney(1);trek[1].first=now;
        pos[1][0]=xy[m][0];pos[1][1]=xy[m][1];pos[1][2]=128.0;
        speed[1]=NULL_VECTOR;
        trek[1].spawn=pos[1];
        b[1].buildUntil=0.0;
        for (int t;t<84;t++)
        {
            now+=0.12;
            if (!SpawnRoute(1)) break;
            float scale=MinF(1.0,maxSpeed[s]/MaxF(1.0,D2(b[1].move,NULL_VECTOR)));
            float p[3],q[3],lo[3]={-24.0,-24.0,14.0},hi[3]={24.0,24.0,82.0};
            p=pos[1];
            for (int k;k<2;k++)
            {
                speed[1][k]=b[1].move[k]*scale;
                p[k]+=0.12*speed[1][k];
            }
            TR_TraceHullFilter(pos[1],p,lo,hi,MASK_PLAYERSOLID,NoPlayers,1);
            if (TR_StartSolid() || TR_GetFraction()<0.998) continue;
            // Keep the back of the hull on the upper stair until the
            // entire footprint has cleared it. A centre ray clips the riser.
            q=p;q[2]-=68.0;
            p[2]+=15.0;
            lo[2]=0.0;
            TR_TraceHullFilter(p,q,lo,hi,MASK_PLAYERSOLID,NoPlayers,1);
            if (TR_DidHit() && !TR_StartSolid())
            {
                TR_GetEndPosition(pos[1]);pos[1][2]+=0.1;
            }
        }
        if (pos[1][1]<1884.0)
        {
            exits++;
            eye[1]=pos[1];eye[1][2]+=63.0;
            if (!LaunchWorkshop(1,2,2000.0,false) && b[1].buildUntil>now && b[1].buildType==2) pitches++;
        }
        else {print("failed spawn ");printnum(m);printnum(s);printnum(RoundToNearest(pos[1][1]));}
    }
    print("Crevice RED through both doors (48 HU): ");printnum(exits);
    print("Crevice exterior sentry site selected: ");printnum(pitches);
    check(exits==32 && pitches==32);
}
void Books13(int side)
{
    JourneyRoom();
    deskMap=true;
    nPads=1;wantsLift[0]=true;
    role[1]=TFClass_Engineer;
    team[1]=2;
    cvBuild=view_as<ConVar>(1);
    for(int k;k<2;k++)
    {
        int id=(k ? 3 : (side>0 ? 1 : 2));
        float p[3],q[3],to[3],lo[3]={-24.0,-24.0,4.0},hi[3]={24.0,24.0,82.0};
        BookAxis(id,p); q=p;q[2]=BookTop(id)+15.0;
        TR_TraceHullFilter(p,q,lo,hi,MASK_PLAYERSOLID,NoPlayers,1);
        check(!TR_StartSolid() && TR_GetFraction()>0.998);
        check(BookLanding(id,to));
        if (k) continue;
        pad[0][0]=1186.0;pad[0][1]=float(side)*854.0;pad[0][2]=-32.0;
        q=pad[0];q[2]=241.0;
        TR_TraceHullFilter(pad[0],q,lo,hi,MASK_PLAYERSOLID,NoPlayers,1);
        check(TR_StartSolid() || TR_GetFraction()<0.98);
        NewJourney(1);
        trek[1].first=now;
        grounded[1]=true;
        pos[1]=p;pos[1][0]-=134.0;
        pos[2][0]=-900.0;pos[2][1]=0.0;
        speed[1]=NULL_VECTOR;
        check(DeskPass(1) && mind[1].phase==2 && b[1].move[0]>0.0);
        pos[1]=p;pos[1][2]=34.0;grounded[1]=false;
        speed[1][0]=310.0;speed[1][2]=660.0;now+=0.21;
        check(DeskPass(1) && b[1].move[0]<0.0 && (b[1].keys&IN_DUCK));
        pos[1][2]=255.0;speed[1][0]=0.0;now+=0.24;
        check(DeskPass(1) && mind[1].phase==3 && b[1].move[1]*float(side)<0.0);
        pos[1]=to;grounded[1]=true;
        check(!DeskPass(1) && mind[1].landings==1);
    }
    deskMap=false;
    print("Desk: offset shaft, 48 HU hull, simulated impulse/brake, upper exit and landing OK\n");
}
void Revision13()
{
    TestRoom9();NewJourney(1);
    cvExplore=view_as<ConVar>(1);
    int detected;
    for (int k;k<16;k++)
    {
        now+=0.30;
        pos[1][0]=float(k)*86.0;
        if (Circling(1,false)) detected++;
    }
    check(!detected);
    ClearMind(1);
    for (int k;k<17;k++)
    {
        now+=0.29;
        pos[1][0]=Sine(float(k)*0.785398)*136.0;
        pos[1][1]=Cosine(float(k)*0.785398)*136.0;
        if (Circling(1,true)) detected++;
    }
    check(detected>2);
    grounded[1]=true;
    float q[3];Offset(pos[1],0.0,315.0,q);
    CommitTurn(1,q,false);
    check(!TurnFinished(1) && !mind[1].verified);
    now+=5.0;
    check(TurnFinished(1) && mind[1].failed==1 && !mind[1].verified);
    CommitTurn(1,q,false);
    pos[1]=q;grounded[1]=false;
    check(!TurnFinished(1) && !mind[1].verified);
    grounded[1]=true;
    check(TurnFinished(1) && mind[1].verified==1);
    mainBoss[1]=true;
    b[1].jumpNext=0.0;
    Jump(1);now+=0.58;
    Jump(1);check(mind[1].suppressed==1 && b[1].jumpEnd<now);
    now+=0.75;Jump(1);check(mind[1].suppressed==2);
    trek[1].stairBy=now+0.4;Jump(1);check(b[1].jumpEnd>now);
    TestRoom9();NewJourney(1);mainBoss[1]=true;
    // Two forks. The high ramp and a lower path are walkable. A still
    // higher island has no inbound connector. Walking into it must lose.
    float spots[][3]={{0.0,0.0,0.0},{0.0,180.0,43.0},{0.0,360.0,88.0},{0.0,560.0,131.0},
        {175.0,0.0,0.0},{380.0,0.0,0.0},{570.0,0.0,0.0},{-690.0,0.0,381.0}};
    for (int n;n<8;n++) Node(spots[n]);
    for (int n=1;n<=3;n++) { Add(n,n+1); Add(n+1,n); }
    int blocked=Add(1,5);Add(5,1);Add(5,6);Add(6,5);Add(6,7);Add(7,6);Add(8,7);
    check(BranchRoute(1,0.0,true) && D(mind[1].dest,spots[3])<0.1 && mind[1].hops==3);
    check(WalkTurn(1) && b[1].move[1]>0.0);
    pos[1]=spots[1];check(WalkTurn(1) && mind[1].hops==2);
    pos[1]=spots[2];check(WalkTurn(1) && mind[1].hops==1);
    pos[1]=spots[3];check(!WalkTurn(1) && mind[1].verified==1);
    pos[1]=spots[0];check(BranchRoute(1,1.57,true) && D(mind[1].dest,spots[6])<0.1);
    ClearDetour(1);linkBlock[blocked]=now+2.0;
    check(!BranchRoute(1,1.57,true));
    ClearGraph();NewJourney(1);
    bool ring;
    for (int k;k<12;k++)
    {
        now+=0.94;
        pos[1][0]=Sine(float(k)*0.6283185)*286.0;
        pos[1][1]=Cosine(float(k)*0.6283185)*286.0;
        if (Revisit(1)) ring=true;
    }
    check(ring);
    TestRoom9();NewJourney(1);mainBoss[1]=false;
    role[1]=TFClass_Engineer;fight[1].builds=26;
    mind[1].started=now-10.0;
    check(!LaunchWorkshop(1,2,945.0,false) && b[1].buildUntil>now && job6[1].local && mind[1].localPlans==1);
    check(D(b[1].buildGoal,pos[1])<1.0);
    print("Directed fork, disconnected island, blocked edge, wide loop and 26 rejected plots OK\n");
    print("Movement history, detour outcomes, normal jump suppression and deliberate risers OK\n");
}
int PadCircuit()
{
    JourneyRoom();
    creviceMap=true;nPads=7;
    float gates[][3]={{384.0,0.0,-2043.0},{-352.0,0.0,-2043.0},{-2144.0,384.0,-2043.0},
      {1280.0,-448.0,-2011.0},{-3968.0,-1344.0,-2043.0},{-2368.0,-384.0,-2051.0},{-1356.0,2432.0,-1275.0}};
    for (int n;n<7;n++) { pad[n]=gates[n];wantsLift[n]=true; }
    int success;
    float lo[3]={-24.0,-24.0,1.0},hi[3]={24.0,24.0,82.0};
    float rates[]={230.0,300.0,310.0,360.0,400.0};
    for (int trial;trial<5;trial++)
    for (int n;n<7;n++)
    for (int side;side<4;side++)
    {
        float axis[3];
        GateVector(gates[n],axis);
        NewJourney(1);
        speed[1]=NULL_VECTOR;
        Offset(gates[n],Yaw(NULL_VECTOR,axis)+float(side)*1.5707963,132.0,pos[1]);
        // Three starts at radius 132 are inside walls. The last
        // shaft is enclosed north and east. Approach from inside or
        // through the south corridor. Verify each spawn with the hull.
        if (side==2 && n==0) pos[1][0]=gates[n][0]-165.0;
        if (side==2 && n==1) pos[1][0]=gates[n][0]+161.0;
        if (side==2 && n==4) pos[1][1]=gates[n][1]-100.0;
        if (n==6)
        {
            if (side==2) {pos[1][0]=gates[n][0]-115.0;pos[1][1]=gates[n][1]-180.0;}
            if (side==3) {pos[1][0]=gates[n][0]-117.0;pos[1][1]=gates[n][1]+70.0;}
        }
        pos[1][2]+=3.2;
        TR_TraceHullFilter(pos[1],pos[1],lo,hi,MASK_PLAYERSOLID,NoPlayers,1);
        check(!TR_StartSolid());
        int step;
        for (;step<40;step++)
        {
            now+=0.12;
            if (!ExitPit(1) || trek[1].lift!=n+1) break;
            if (D2(pos[1],gates[n])<=17.0) {success++;break;}
            float p[3];
            p=pos[1];
            float ratio=MinF(1.0,rates[trial]/MaxF(1.0,D2(b[1].move,NULL_VECTOR)));
            for (int a;a<2;a++)
            {
                speed[1][a]=b[1].move[a]*ratio;
                p[a]+=speed[1][a]*0.12;
            }
            TR_TraceHullFilter(pos[1],p,lo,hi,MASK_PLAYERSOLID,NoPlayers,1);
            if (!TR_StartSolid() && TR_GetFraction()>0.998) pos[1]=p;
            else speed[1]=NULL_VECTOR;
        }
        if (D2(pos[1],gates[n])>17.0)
        {
            print("miss rate / pad / side / dx / dy ");printnum(trial);printnum(n);printnum(side);
            printnum(RoundToNearest(pos[1][0]-gates[n][0]));printnum(RoundToNearest(pos[1][1]-gates[n][1]));
        }
    }
    print("Crevice approaches from multiple sides, actual rails on simulated flat floors: ");printnum(success);
    check(success==140);
    return 0;
}
