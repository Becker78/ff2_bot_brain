// FF2 Bot Brain 0.12.0 | SourceMod 1.12, FF2R 1.3.319
// SPDX-License-Identifier: GPL-3.0-or-later
// This file is self-contained apart from the public SM and FF2R headers.
#include <sourcemod>
#include <sdktools>
#include <sdkhooks>
#include <tf2>
#include <tf2_stocks>
#include <cfgmap>
#undef REQUIRE_PLUGIN
#include <ff2r>

#pragma semicolon 1
#pragma newdecls required

#define PLUGIN_VERSION "0.12.0"
#pragma dynamic 16384
#define MARKET_GARDENER_DEF 416

#define MENU_FLAG_MAGIC       0x0001
#define MENU_FLAG_MIND        0x0002
#define MENU_FLAG_SUMMON      0x0004
#define MENU_FLAG_PARTNER     0x0008
#define MENU_FLAG_LASTLIFE    0x0010
#define MENU_FLAG_GROUND      0x0020
#define MENU_FLAG_PRIORITY    0x0040

public Plugin myinfo =
{
    name = "FF2 Bot Brain",
    author = "OpenAI",
    description = "Capability-driven tactical AI for native TF2 bots in FF2 Rewrite",
    version = PLUGIN_VERSION,
    url = "https://github.com/Batfoxkid/Freak-Fortress-2-Rewrite"
};

ConVar g_CvarEnable;
ConVar g_CvarBossEnable;
ConVar g_CvarRedEnable;
ConVar g_CvarDebug;
ConVar g_CvarTick;
ConVar g_CvarRageCluster;
ConVar g_CvarRageRadius;
ConVar g_CvarRageClusterRadius;
ConVar g_CvarBossRange;
ConVar g_CvarMedicCallRange;
ConVar g_CvarMedicSurplus;
ConVar g_CvarMedicDanger;
ConVar g_CvarMedicReviveRange;
ConVar g_CvarMoveSpeed;
ConVar g_CvarStuckTime;
ConVar g_CvarMobilityJumpRange;
ConVar g_CvarMobilityTeleportRange;
ConVar g_CvarHeavyDispenserRange;

#define P (MAXPLAYERS+1)
#define NEVER 9999999.0
#define MAX_SITES 256
#define MAX_PADS 128
#define MAX_NODES 12288
#define MAX_EDGES 80000
#define PATH_LEN 128
#define HASH_N 4096
#define WALK 0
#define DROP 1
#define TRANSIT 2
#define MAX_GROWTH 4600

enum struct Brain
{
    bool controlled;
    bool boss;
    int team;
    int target;
    float valid;
    float move[3];
    float look[3];
    bool aim;
    bool walk;
    int keys;
    int weapon;
    float jumpEnd;
    float jumpNext;
    float airAt;
    int airPress;
    float stride;
    float changeSide;
    float progress;
    float checkpoint[3];
    float unstuck;
    float blocked;
    float side;
    float sideUntil;
    int failures;
    int ignore;
    float ignoreUntil;
    float targetSince;
    float lastHurt;
    float lastStomp;
    float lastAlt;
    float roamUntil;
    float roamGoal[3];
    float patrolAt;
    float chargeSince;
    int lastGun;
    float holdUntil;
    float retry;
    int lastHeal;
    int job;
    float jobSince;
    float skipUntil;
    int skipRef;
    float buildGoal[3];
    float buildUntil;
    float tryBuild;
    int rotations;
    int buildType;
    float abandon;
    int mode;
    float placeYaw;
    float settle;
    float opened;
    float siteStarted;
    int opens;
    int attempts;
    int placed;
    float defend;
    int service;
    float serviceSince;
    float repairRest;
    int supply;
    int supplyType;
    float supplyUntil;
    float supplyStart;
    int supplySkip;
    float supplyRest;
    float nextSupply;
    int supplyInitial;
    int markerHP;
    float markerChange;
    int resChecks;
    int beamTicks;
    int resAttempts;
    float checkLedge;
    float avoidYaw;
    int pulseStops;
    float highAt;
    float edgeUntil;
    float dropUntil;
    float dropProbe;
    float landing[3];
    float retreatPoint[3];
    float secured;
    int edgeStops;
    int locked;
    float lockEnd;
    int seeking;
    float seekSince;
    int stalled;
    float stallUntil;
    int watching;
    float watchAt;
    float nextFire;
    int remaining;
    float shotTime;
    int shots;
    int switches;
    int lastBuildState;
    float nextDebug;
    char state[36];
}
enum struct Powers
{
    bool mobility;
    bool anchor;
    bool down;
    bool wall;
    bool ams;
    bool menu;
    bool dan;
    bool demo;
    bool area;
    bool summons;
    int jumps;
    float radius;
    float refresh;
    float nextSpell;
    float nextRage;
    float allowRage;
    float nextMob;
    int charging;
    int button;
    float release;
    float pitch;
    float until;
    float yaw;
    int charges;
    bool pending;
    float danNext;
    float dashNext;
    float lastSlot;
}
Brain b[P];
Powers cap[P];
ConVar cvNav, cvLearn, cvBuild, cvCrisis, cvRoam, cvPads, cvSpells, cvBudget, cvAir;
bool ready, running, defaultFirst;
float now, nextEntities, checkOrder, lastMs, peakMs;
int frame, plans, expanded;
float pos[P][3], eye[P][3], speed[P][3];
bool alive[P], mainBoss[P], minion[P], invuln[P], grounded[P], hidden[P];
int team[P], maxHP[P], hp[P], gun[P], allBoss;
TFClassType role[P];
float threat[P][P], hurtTime[P][P], callUntil[P], callRest[P];
int reserved[P], beamCount[P], preferred[P];
int guardMode[P];
BossData guardBoss[P];
int cmdCount[P], fired[P], rageCount[P], mobCount[P], castCount[P];
int sentry[MAX_SITES], sentries, disp[MAX_SITES], dispensers, markers[MAX_SITES], revives;
int ammo[MAX_SITES], boxes, meds[MAX_SITES], kits;
float pad[MAX_PADS][3], badMin[MAX_PADS][3], badMax[MAX_PADS][3];
int nPads, harms;
int lastNode[P], launchNode[P], padsLearned;
float launchTime[P], lastGround[P][3], groundedAt[P], lastProbe[P], padRetry[P];
int padDest[P];
float toPad[P], padSpot[P][3], liftUntil[P];
bool inFlight[P], teleportTouch[P], pushed[P], wantsLift[MAX_PADS];
int growNode, growDir, nearPad[P];
float airGuide[P][3];
int noBuild;
float forbidLo[MAX_PADS][3], forbidHi[MAX_PADS][3];
int order[P];
int teleRefs[MAX_SITES], teleporters;
ConVar cvTeleport, cvNavAlias, cvFrame, cvMoving, cvDrop, cvHealth;
float deadline, walkLimit;
int overBudget;
bool sliceExpired;
// Environmental memory lasts for one map and is independent of client slots.
#define MAX_SCARS 48
#define MAX_MOTION 96
int hazards[MAX_PADS], hazardCount;
int movers[MAX_MOTION], moversN, sweeps;
float oldOrigin[MAX_MOTION][3], sweptLo[MAX_MOTION][3], sweptHi[MAX_MOTION][3];
bool sampled[MAX_MOTION];
float lastSweep, refreshGeom;
float scarPoint[MAX_SCARS][3], scarUntil[MAX_SCARS];
int scarCount, scarSlot;
float avoidNode[MAX_NODES+1];
int diagSeq;
char diagLog[24][180];

// Directed graph. Index zero is always invalid, even after an interrupted load.
int nodes, edges, fileNodes, head[MAX_NODES+1], linkTo[MAX_EDGES+1], linkNext[MAX_EDGES+1];
int fromNode[MAX_EDGES+1], edgeKind[MAX_EDGES+1], flags[MAX_NODES+1], tfFlags[MAX_NODES+1];
float centre[MAX_NODES+1][3], halfX[MAX_NODES+1], halfY[MAX_NODES+1], cost[MAX_EDGES+1];
float linkBlock[MAX_EDGES+1], visited[MAX_NODES+1], padEnd[P];
int buckets[HASH_N], chained[MAX_NODES+1];
int stamp, seen[MAX_NODES+1], prevEdge[MAX_NODES+1], parent[MAX_NODES+1];
float distG[MAX_NODES+1], priority[MAX_NODES+1];
int heap[MAX_NODES+1], heapPos[MAX_NODES+1], heapN;
int path[P][PATH_LEN], remain[P], navEdge[P], pathGoal[P], pathDanger[P];
float nextPlan[P], pathPoint[P][3], routeCost[P];
bool pathOK[P];
int nTraces, lastTraces, lastPlans, lastExpanded;
char navState[96];

void CreateConVars()
{
    g_CvarEnable = CreateConVar("sm_ff2brain_enable", "1",
        "Master switch for FF2 Bot Brain.", FCVAR_NOTIFY, true, 0.0, true, 1.0);
    g_CvarBossEnable = CreateConVar("sm_ff2brain_boss_enable", "1",
        "Control FakeClient bosses with tactical AI.", FCVAR_NOTIFY, true, 0.0, true, 1.0);
    g_CvarRedEnable = CreateConVar("sm_ff2brain_red_enable", "1",
        "Improve RED FakeClient combat and Medic support.", FCVAR_NOTIFY, true, 0.0, true, 1.0);
    g_CvarDebug = CreateConVar("sm_ff2brain_debug", "0",
        "Enable diagnostic log messages.", FCVAR_NOTIFY, true, 0.0, true, 1.0);
    g_CvarTick = CreateConVar("sm_ff2brain_tick", "0.12",
        "AI decision interval in seconds.", FCVAR_NOTIFY, true, 0.05, true, 0.5);
    g_CvarRageCluster = CreateConVar("sm_ff2brain_rage_cluster", "2",
        "Minimum vulnerable enemies near the boss before using cluster RAGE.", FCVAR_NOTIFY, true, 1.0, true, 8.0);
    g_CvarRageRadius = CreateConVar("sm_ff2brain_rage_radius", "625",
        "Fallback range for RAGE opportunity checks; ability-specific radius is preferred.", FCVAR_NOTIFY, true, 150.0, true, 2000.0);
    g_CvarRageClusterRadius = CreateConVar("sm_ff2brain_rage_cluster_radius", "425",
        "Maximum distance between players for a RAGE cluster to count as grouped.", FCVAR_NOTIFY, true, 150.0, true, 1000.0);
    g_CvarBossRange = CreateConVar("sm_ff2brain_boss_target_range", "5000",
        "Maximum range for selecting a boss target.", FCVAR_NOTIFY, true, 500.0, true, 10000.0);
    g_CvarMedicCallRange = CreateConVar("sm_ff2brain_medic_call_range", "1100",
        "Maximum distance for a Medic bot to answer a real player's call.", FCVAR_NOTIFY, true, 200.0, true, 2500.0);
    g_CvarMedicSurplus = CreateConVar("sm_ff2brain_medic_surplus", "1.25",
        "End human Medic calls at this fraction of maximum health.", FCVAR_NOTIFY, true, 1.0, true, 1.5);
    g_CvarMedicDanger = CreateConVar("sm_ff2brain_medic_danger", "305",
        "Medic safety radius in an exposed area.", FCVAR_NOTIFY, true, 150.0, true, 2000.0);
    g_CvarMedicReviveRange = CreateConVar("sm_ff2brain_medic_revive_range", "3600",
        "Maximum range for a Medic bot to pursue a Revive Marker.", FCVAR_NOTIFY, true, 200.0, true, 6500.0);
    g_CvarMoveSpeed = CreateConVar("sm_ff2brain_move_speed", "420",
        "Nominal movement speed used by the local steering controller.", FCVAR_NOTIFY, true, 150.0, true, 600.0);
    g_CvarStuckTime = CreateConVar("sm_ff2brain_stuck_time", "1.1",
        "Seconds without progress before a bot starts local recovery maneuvers.", FCVAR_NOTIFY, true, 0.3, true, 5.0);
    g_CvarMobilityJumpRange = CreateConVar("sm_ff2brain_mobility_jump_range", "850",
        "Distance at which a configured super-jump ability becomes worth charging.", FCVAR_NOTIFY, true, 250.0, true, 2500.0);
    g_CvarMobilityTeleportRange = CreateConVar("sm_ff2brain_mobility_teleport_range", "1100",
        "Distance at which a configured teleport ability becomes worth charging.", FCVAR_NOTIFY, true, 300.0, true, 3500.0);
    g_CvarHeavyDispenserRange = CreateConVar("sm_ff2brain_heavy_dispenser_range", "550",
        "Leash for a Heavy choosing a dispenser, in HU.", FCVAR_NOTIFY, true, 200.0, true, 1200.0);
}
int pending, served;
float cycleMs, maxSlice;
int floodMark[MAX_NODES+1], floodQueue[MAX_NODES+1];
int floodID, floodFrom, floodTeam, floodEdges;

// 0.4: one record per life. Map observations outlive individual bots.
enum struct Tactics
{
    float runAngle;
    float runDeadline;
    float chargeStart;
    float flightGuide;
    float launchSpeed;
    float lastLaunch;
    float lastCheck;
    bool runway;
    bool guided;
    int releases;
    int missed;
    int takeoffs;
    float edgeOrigin[3];
    float edgeWaypoint[3];
    float edgeNormal;
    float lastBounce;
    float evadeUntil;
    float staleSince;
    float stalePos[3];
    float lastHeading;
    int reversals;
    int bounces;
    int reroutes;
    float vaultUntil;
    float vaultRest;
    float vaultFloor[3];
    bool vaultAir;
    int vaults;
    float noHigh;
    float highGoal[3];
    bool topSite;
    float hideRest;
    float padHold;
    float padRest;
    float metalAvoidUntil[4];
    int metalAvoidRef[4];
    int metalSkip;
    float workUntil;
    float metalStart;
    float nextMetal;
    int metalLast;
    int metalTrips;
    int metalGained;
    int wrenchTicks;
    int wrenchProgress;
    int wrenchMiss;
    int workHP;
    int workLevel;
    int workInvested;
    float toolAngle;
    float serviceAt;
    float lastTap;
    int metalGoal;
    float collectUntil;
    float phaseUntil;
    int rescueBlock;
    int rescues;
    float nextStand;
    float rescueStand[3];
    int standRef;
}
Tactics tac[P];
ConVar cvSpawnGuard, classReeval, cvRun, cvHigh, cvEdges;
bool ownReeval;
float nextGuard;
int guardWrites, suicideEvents;
int markerHandle[P], markerSeen, markerGone, markerProgress;
float markerTime[P], markerAge;
int markerHealth[P];


// 0.5. Runtime records belong to a single life, including minion conversions.
// Team composition is deliberately separate. Never reassign a slot on death.
ConVar cvRoster,cvCrossbow,cvMinions,cvLoopTime,cvPerch,cvScrap,cvSync;
TFClassType roster[P];
int minionType[P], scheduledRound, rosterChanges;
bool rosterFinal, itemAPI;
#define TRACK_COUNT 12
enum struct Actions
{
    bool summon;
    int focus;
    int trackingWeapon;
    int focusKind;
    float checkAim;
    float syncAt;
    float deviation;
    int corrections;
    int stalls;
    float lastDamage;
    float lastGain;
    float lastRecord;
    float began;
    float home[3];
    float lastSpot[3];
    float bestDistance;
    float travelled;
    int cursor;
    int samples;
    int passes;
    int recoveries;
    int lastEnemy;
    float escapeTo[3];
    float escapeUntil;
    float reconsider;
    float badSpot[3];
    float badUntil;
    float perchUntil;
    float perchNext;
    float perch[3];
    float nextRescan;
    float lastReach;
    float closest;
    int supplyFailures;
    int boxTrips;
    int previousBox;
    float sameBoxUntil;
    float nestSince;
    float workGrace;
    float planSince;
    float stepAway;
    float toolStart;
    float approachAt;
    float approach[3];
    int approaches;
    int weaponChanges;
    float nextEquip;
    int rescueRef;
    float rescueRange;
    float rescueAt;
    float oldStand[3];
    float oldStandUntil;
    int standChanges;
    int boltTarget;
    float boltUntil;
    float boltRest;
    int boltShots;
    int boltHeals;
    float nextAdvance;
    float advanceUntil;
    float advance[3];
}
Actions act[P];
float trail[P][TRACK_COUNT][3];
#define GET_HEALTH 1
#define GET_AMMO 2
#define GET_METAL 3

// Per life. A stalled construction and a stalled pursuit have different exits.
enum struct Intent
{
    bool shield;
    bool offhand;
    bool wallReset;
    int backup;
    int dodge;
    int disarm;
    int lastCast;
    int tracked;
    int previous;
    int fired;
    float lastShot;
    int skips;
    float trySlot;
    float bulletAt;
    float climbNext;
    float climbEnd;
    float takeoff;
    float climbFrom;
    float runway[3];
    int climbTarget;
    int climbs;
    int climbsOK;
    int rebounds;
    float climbPeak;
    bool low;
    int lateral;
    int local;
    float shortUntil;
    float shortDest[3];
    float busy;
    int rejected;
    int deniedTotal;
    float rejectedAt[3];
    float rejectUntil;
    float deadline;
    float nearest;
    int project;
    float defer;
    int quick;
    int tool;
    int shells;
    int rockets;
    int fills;
    int invest;
    int resupplies;
    float refresh;
    float missed[4];
    int skipped[4];
    int cursor;
    int seeks;
    int noItem;
    int lastReason;
    float reserveUntil;
    float oldSupply[3];
    float shopping;
    int medTrips;
    int gunTrips;
    int healGain;
    int ammoGain;
    float wait;
    int routeNode;
    int stored;
    float retry;
    float routeStart[3];
    float routeTime;
    int noService;
    int toolMiss;
    float toolPoint[3];
    float toolRest;
    float distanceToTool;
    float reachBy;
}
Intent job6[P];
ConVar cvWaitSite,cvStock,cvGear;

// ---- Engineer navigation state. Work progress is independent of combat. ----
enum struct Workshop
{
    int source;
    int progressRef;
    int progressCount;
    float stand[3];
    float goal[3];
    float nearest;
    float progressAt;
    float lastCall;
    int bumps;
    int retries;
    int stuck;
    int alternate;
    float detour[3];
    float detourUntil;
    float lastAvoid[3];
    float turnAt;
    float seekDrop;
    int sector;
    float shiftAt;
    float startExit;
    float velocityCheck;
    float exitBy;
    float lip[3];
    float landing[3];
    float origin[3];
    bool airborne;
    int drops;
    int landings;
    int cancelled;
    float fleeing;
    float escape[3];
    int evasions;
    int padSkips;
    float padGoal[3];
    float padUntil;
    int invalid;
    int deniedIndex;
    float deniedUntil[8];
    int deniedType[8];
    int collected;
    int provided;
    float approachTime;
    int rejectEdge;
    float rejectUntil;
    float savedAt;
    float lastService;
    int wrenchAim;
    int wrenchHits;
}
Workshop shop[P];
float deniedBuild[P][8][3];
float liftRadius[MAX_PADS];
int spawnZones;
float readZonesAt;
ConVar cvWorkDrop, cvAvoidHale, svGravity;

// Local steering is independent of combat and has no authority over airborne skills.
enum struct Pilot
{
    float side;
    float sideBy;
    float guided;
    int around;
    int overlap;
    int deadEnds;
    int deposits;
    int gainEvents;
    int supplyEntity;
    int seenTower;
    int seenInvestment;
    float partialUntil;
    float partialEnd;
    float pathRetry;
    float atPadBy;
    float lastTurn;
    float facing[3];
    float turnSpeed;
    float turnLeft;
    int delayed;
    int slopes;
    int slopeBrakes;
    float rampBy;
    float rampYaw;
}
Pilot pilot[P];
ConVar cvTurn;
float surfaceZ[MAX_NODES+1][4];

// Per-life state. No references to a dead target survive a slot reuse.
enum struct Reflex
{
    float seenAt;
    float lastPos[3];
    float lookFor[3];
    float huntBy;
    float cueAt;
    float cueBy;
    float cue[3];
    float nextCue;
    float scanYaw;
    float scanAt;
    float lockTime;
    int lockTarget;
    int heldShots;
    int searches;
    int drift;
    int facingTarget;
    float chargeMelee;
    int rapidRef;
    int rapidClip;
    int confirmed;
    int misfires;
    float drySince;
    float lastBullet;
    float firstTrigger;
    float forcedRush;
    int oldEdge[4];
    float forget[4];
    int cursor;
    int blocks;
    float corner[3];
    float cornerAt;
    int usualSide;
    int exits;
    int markerMoves;
    float passBy;
    float nextPass;
    float pass[3];
    float bad[3];
    float badBy;
    float supportUntil;
    int station;
    int anchor;
    int withdrawals;
    float formationRetry;
    float stationBest;
    float stationAt;
    float medicFallBack;
    float supportGoal[3];
    float supportBy;
    int profile;
    int equips;
    int skipped;
    float equipAt;
    int wear;
    int equippedItem;
    int jumps;
    int jumpOK;
    int swings;
    int canceled;
    int gardening;
    int jumpMode;
    float jumpAt;
    float jumpUntil;
    float jumpWait;
    float runYaw;
    float goal[3];
    int launcher;
    int spade;
    int ammoBefore;
    int airborne;
    float spinAt;
    float pinnedAt;
}
Reflex sense[P];
float noticed[P][P],sampledAt[P][P];
bool markerIndex[2049];
int markerFilters;
ConVar cvReaction,cvProfiles,cvBoots,cvJumpSoldier,cvAnchor;
bool attachBoots;
int rotation;

// Decisions owned by the current life, cleared on death/team change.
enum struct CombatState
{
    int facingFix;
    int wrongSide;
    int faceSlot;
    int noContact;
    float idleFrom[3];
    float idleSince;
    float nextFix;
    float clearBy;
    float clearGoal[3];
    float blockedCeiling;
    int shelfDrops;
    int roofStops;
    float lastHit;
    int hitBy;
    int intercepts;
    int savedMinion;
    int blasts;
    float blastUntil;
    float retreatBy;
    float retreatGoal[3];
    int shield;
    int builds;
    float brokenUntil;
    float pivotUntil;
    float pivot[3];
    int orbit;
    int pivots;
    float rejectBy[5];
    int rejectCursor;
    int heightChecks;
    float probeNext;
    int rescues;
    int rescueSuccess;
    float rescueUntil;
    int killSlot;
    float judgeBy;
    float launchSpot[3];
    float chargeAt;
    float dropAt;
    float detNext;
    float chargePlan;
    float trapWait;
    int stickyIssued;
    int stickySeen;
    int stickyBoom;
    int arcSolve;
    int arcStop;
    int shieldRush;
    int cuts;
    float slashBack;
    float shieldWait;
    int trackArc;
    bool readyArc;
    float checkNearBy;
    float unzoomAt;
    int arcWeapon;
    float nextArc;
    float highUntil;
    float highCheck;
    bool highGuard;
    float heightHold;
    float ridge[3];
}
CombatState fight[P];
float closedSites[P][5][3];
bool buster[P],robot[P],primed[P];
float blastZone[P],nextModel[P];
int medicHumans,medicBots,traceBase;
int stickyRef[P][12],stickyCursor[P];
float stickyTime[P][12];
ConVar cvBallistic,cvTrap,cvTactics,cvShield,cvMedics,cvEye;
Handle clock;
int completed,activeCount;

// Per-map scheduling and per-life tickets. The game may recycle a client
// slot before a batch planned on an earlier frame finishes.
ConVar cvInventory,cvRegen,cvJournal;
bool mapLive,configured;
int lifeId[P], ticket[P], invalidated, deferred, observations, slices;
float heartbeat, nextGrowth;
char brainMap[PLATFORM_MAX_PATH], journalFile[PLATFORM_MAX_PATH];
void Journal(const char[] phase,int level=1,int slot=0,int item=0)
{
    if (!cvJournal || cvJournal.IntValue<level || !journalFile[0]) return;
    LogToFileEx(journalFile,"[Brain %s] %s map=%s active=%d api=%d slot=%d item=%d inventory=%d regen=%d bots=%d/%d nav=%d graph=%d/%d slices=%d maxMs=%.2f budget=%d deferred=%d stale=%d",
        PLUGIN_VERSION,phase,brainMap,running,ready,slot,item,cvInventory.IntValue,cvRegen.BoolValue,completed,activeCount,fileNodes,nodes,edges,slices,maxSlice,overBudget,deferred,invalidated);
}
public Action HealthReport(int client,int args)
{
    ReplyToCommand(client,"[Brain %s] map=%s loaded=%d configured=%d api=%d active=%d clock=%d inventory=%d tf2items=%d wearableAPI=%d regen=%d log=%d",
        PLUGIN_VERSION,brainMap,mapLive,configured,ready,running,clock!=null,cvInventory.IntValue,itemAPI,attachBoots,cvRegen.BoolValue,cvJournal.IntValue);
    ReplyToCommand(client,"[Health] nav=%d nodes=%d edges=%d served=%d/%d slices=%d maxMs=%.2f budget=%d deferred=%d stale=%d probesDeferred=%d",
        fileNodes,nodes,edges,served,pending,slices,maxSlice,overBudget,deferred,invalidated,observations);
    if (cvJournal.IntValue) ReplyToCommand(client,"[Health] %s",journalFile);
    return Plugin_Handled;
}
void CancelOrders()
{
    running=false;
    served=pending=0;
    deadline=0.0;
    sliceExpired=false;
    for (int i=1;i<=MaxClients;i++)
    {
        b[i].controlled=false;
        b[i].keys=b[i].locked=b[i].weapon=0;
        b[i].valid=0.0;
        if (guardBoss[i]) Restore(i);
    }
}
void StopMap()
{
    scheduledRound++;
    configured=mapLive=false;
    delete clock;
    CancelOrders();
    SyncSpawnGuard(false);
}
bool LiveOrder(int i)
{
    return lifeId[i]==ticket[i] && alive[i] && IsClientInGame(i) && IsPlayerAlive(i)
        && GetClientTeam(i)==team[i] && IsFakeClient(i) && TF2_GetPlayerClass(i)==role[i];
}

// Samples are independent of target, action labels and instantaneous speed.
enum struct RouteMind
{
    int count;
    int cursor;
    float next;
    float armed;
    int attempts;
    int verified;
    int failed;
    float by;
    float origin[3];
    float dest[3];
    float badYaw;
    float avoid;
    float down;
    float lastHop;
    float takeoff[3];
    int suppressed;
    float best;
    float closer;
    float rail;
    float railBy;
    int gate;
    float gateTime;
    int desk;
    int phase;
    float expires;
    float rest;
    float padGoal[3];
    float padFrom;
    int passes;
    int landings;
    int collisions;
    float started;
    int localPlans;
    int shifts;
    float relocate;
    int longSize;
    int longAt;
    float longNext;
    int multi;
    int hops;
    float limit;
    float nearest;
    float perch[3];
    int surveys;

}
RouteMind mind[P];
int branchStamp[MAX_NODES+1],branchSerial,branchPath[P][32];
float pastTurn[P][15][3];
float breadcrumbs[P][13][3];
bool deskMap;
int atlasIndex,atlasAdded;
void ClearMind(int i)
{
    RouteMind empty;
    mind[i]=empty;
}

// Navigation requests and round lifetime. No persistence across map changes.
enum struct Journey
{
    float first;
    float spawn[3];
    float aim[3];
    float lastDoor;
    float probeYaw;
    float probeUntil;
    float blockBy;
    float rejectBy;
    int frag;
    int skip;
    int hit;
    int blows;
    bool outside;
    int lift;
    int badLift;
    float retry;
    float committed;
    float plate;
    float riseBy;
    float base;
    int launches;
    int missed;
    float stairBy;
    float stepYaw;
    float stepZ;
    float nextStep;
    int steps;
    float downDelay;
    float downGravity;
    float downSpeed;
    float dropBy;
    float guideBy;
    float landing[3];
    int guided;
    int down;
    float seekUntil;
    float seekRetry;
    float scout[3];
    float stuckSince;
    float lastMove[3];
    int goalCount;
    int rjReason;
    int rjTried;
    int rjDenied;
    int quiet;
    int trip;
    float stairRest;
    float stairWatch;
    float stairRise;
}
Journey trek[P];
bool mineMap,creviceMap;
float pushPower[MAX_PADS];
float lastNest[P][3];
bool hadNest[P];
float ffStart,duelEnd,hardEnd,limitAttempt;
bool closing,duelWarned,hardWarned;
int endTries;
ConVar cvExplore,cvDuel,cvLimit,cvSudden;

void NewJourney(int i)
{
    ClearMind(i);
    Journey blank;
    trek[i]=blank;
    trek[i].downDelay=3.0;
    trek[i].downSpeed=1000.0;
    trek[i].downGravity=6.0;
}
void ClearLimit()
{
    ffStart=duelEnd=hardEnd=limitAttempt=0.0;
    closing=duelWarned=hardWarned=false;
    endTries=0;
}
public void WonRound(Event event,const char[] name,bool silent)
{
    if (ffStart>0.0) Journal("round-end");
    ClearLimit();
    CancelOrders();
}
float TimeLeft(float t,bool watching,bool humanPlaying,bool both,float grace)
{
    if (humanPlaying || !watching || !both || grace<=0.0)
    {
        duelEnd=0.0;
        duelWarned=false;
    }
    else if (!duelEnd) duelEnd=t+grace;
    return (duelEnd ? MinF(hardEnd,duelEnd) : hardEnd)-t;
}
bool DrawRound()
{
    // Never borrow a map-owned entity. Its outputs or team can differ.
    int e=CreateEntityByName("game_round_win");
    if (!Entity(e)) return false;
    int ref=EntIndexToEntRef(e);
    DispatchKeyValue(e,"force_map_reset","1");
    DispatchKeyValue(e,"switch_teams","0");
    DispatchKeyValue(e,"TeamNum","0");
    bool ok=DispatchSpawn(e);
    e=EntRefToEntIndex(ref);
    if (!Entity(e)) return false;
    if (ok)
    {
        SetVariantInt(0);
        ok=AcceptEntityInput(e,"SetTeam");
        e=EntRefToEntIndex(ref);
        if (ok && Entity(e))
        {
            // In Valve rules a neutral RoundWin would otherwise enter
            // sudden death. Restore the original setting synchronously.
            bool sudden=cvSudden && cvSudden.BoolValue;
            if (sudden) cvSudden.SetBool(false,false,false);
            e=EntRefToEntIndex(ref);
            ok=Entity(e) && AcceptEntityInput(e,"RoundWin");
            if (sudden && !cvSudden.BoolValue) cvSudden.SetBool(true,false,false);
        }
    }
    e=EntRefToEntIndex(ref);
    if (Entity(e)) RemoveEntity(e);
    return ok;
}
bool RoundLimit()
{
    if (GameRules_GetProp("m_bInWaitingForPlayers",1)) { ClearLimit(); return false; }
    if (!ffStart) ffStart=now;
    hardEnd=ffStart+MinF(600.0,cvLimit.FloatValue);
    bool watching,live,red,blue;
    for (int c=1;c<=MaxClients;c++)
    {
        if (!IsClientInGame(c)) continue;
        bool human=!IsFakeClient(c);
        if (human) watching=true;
        if (!alive[c]) continue;
        if (human) live=true;
        if (team[c]==2) red=true;
        if (team[c]==3) blue=true;
    }
    float left=TimeLeft(now,watching,live,red && blue,cvDuel.FloatValue);
    if ((!red || !blue) && now<hardEnd) return false; // let elimination win on this tick
    if (left>0.0)
    {
        if (duelEnd && duelEnd<hardEnd && !duelWarned)
        {
            duelWarned=true;
            PrintToChatAll("[FF2] Só restam bots. Último duelo de até %d s. Se um jogador voltar, o duelo segue normalmente.",RoundToCeil(left));
        }
        if (left<=15.0 && !hardWarned && (!duelEnd || duelEnd>=hardEnd))
        {
            hardWarned=true;
            PrintToChatAll("[FF2] Faltam %d s para o empate.",RoundToCeil(left));
        }
        return false;
    }
    if (closing || now<limitAttempt || endTries>=3) return false;
    closing=true;
    limitAttempt=now+1.2;
    if (!endTries) PrintToChatAll("[FF2] Tempo esgotado. Empate.");
    endTries++;
    Journal("round-limit");
    bool sent=DrawRound();
    closing=false;
    if (!sent || endTries==3) LogMessage("[Brain] draw attempt=%d input=%d",endTries,sent);
    return true;
}
public Action TravelReport(int client,int args)
{
    ReplyToCommand(client,"[Explore %s] map=%s auto=%d mine=%d crevice=%d pads=%d remaining=%.1f duel=%.1f active=%d/%d",PLUGIN_VERSION,brainMap,cvExplore.BoolValue,mineMap,creviceMap,nPads,hardEnd ? MaxF(0.0,hardEnd-GetGameTime()) : -1.0,duelEnd ? MaxF(0.0,duelEnd-GetGameTime()) : -1.0,completed,activeCount);
    for (int i=1;i<=MaxClients;i++)
    {
        if (!IsClientInGame(i) || !IsFakeClient(i) || !IsPlayerAlive(i)) continue;
        ReplyToCommand(client,"#%d %s xyz=%.0f,%.0f,%.0f break=%d hitsCmd=%d lift=%d launches=%d miss=%d steps=%d air=%d down=%d jumpVeto=%d sites=%d",i,b[i].state,pos[i][0],pos[i][1],pos[i][2],EntRefToEntIndex(trek[i].frag),trek[i].blows,trek[i].lift,trek[i].launches,trek[i].missed,trek[i].steps,trek[i].guided,trek[i].down,trek[i].quiet,trek[i].goalCount);
        ReplyToCommand(client," [Rota] tentativas=%d saiu=%d falhou=%d ativo=%.1f pulosVetados=%d rotasLongas=%d porta=%d eixo=%d fase=%d subiu=%d pousou=%d errou=%d",
            mind[i].attempts,mind[i].verified,mind[i].failed,MaxF(0.0,mind[i].by-now),mind[i].suppressed,mind[i].multi,mind[i].gate,mind[i].desk,mind[i].phase,mind[i].passes,mind[i].landings,mind[i].collisions);
        if (role[i]==TFClass_Engineer && !mainBoss[i])
            ReplyToCommand(client," [Oficina] busca=%.1f escolhasAltas=%d locais=%d trocas=%d atlas=%d",mind[i].started ? now-mind[i].started : 0.0,mind[i].surveys,mind[i].localPlans,mind[i].shifts,atlasAdded);
        if (role[i]==TFClass_Soldier && !mainBoss[i])
            ReplyToCommand(client," RJ plan=%d noLane=%d press=%d launch=%d aborted=%d reason=%d",trek[i].rjTried,trek[i].rjDenied,sense[i].jumps,sense[i].jumpOK,sense[i].canceled,trek[i].rjReason);
    }
    return Plugin_Handled;
}

// ---- Core and integration -------------------------------------------------
public void OnPluginStart()
{
    CreateConVars();
    cvSudden=FindConVar("mp_stalemate_enable");
    cvLimit=CreateConVar("sm_ff2brain_limit","600","Maximum active round length in seconds.",_,true,60.0,true,600.0);
    cvDuel=CreateConVar("sm_ff2brain_duel","45","Finish a bots-only duel while humans wait. Zero disables the shorter timer.",_,true,0.0,true,240.0);
    cvExplore=CreateConVar("sm_ff2brain_explore","1","Traversal, breakables, pad priority and landing guidance.",_,true,0.0,true,1.0);
    RegAdminCmd("sm_ff2brain_travel",TravelReport,ADMFLAG_GENERIC);
    HookEventEx("teamplay_round_win",WonRound,EventHookMode_PostNoCopy);
    AddTactics();
    cvInventory=CreateConVar("sm_ff2brain_inventory","0","0 keep game inventory, 1 allow stock weapon changes, 2 also allow wearables via TF2Utils.",_,true,0.0,true,2.0);
    cvRegen=CreateConVar("sm_ff2brain_regen","0","Also regenerate misassigned live bot mercs during round setup.",_,true,0.0,true,1.0);
    cvJournal=CreateConVar("sm_ff2brain_log","1","0 off, 1 map and activity, 2 include inventory transitions.",_,true,0.0,true,2.0);
    RegAdminCmd("sm_ff2brain_runtime",HealthReport,ADMFLAG_GENERIC);
    cvEye=CreateConVar("sm_ff2brain_eye_control","1","Synchronize the real bot view to each smoothed turn.",_,true,0.0,true,1.0);
    cvMedics=CreateConVar("sm_ff2brain_medic_cap","3","Medic bot slots after subtracting human Medics.",_,true,0.0,true,3.0);
    cvTrap=CreateConVar("sm_ff2brain_stickies","1","Demoman traps, charge, release and safe detonation.",_,true,0.0,true,1.0);
    cvShield=CreateConVar("sm_ff2brain_knight","1","Allow shield and sword loadouts.",_,true,0.0,true,1.0);
    cvBallistic=CreateConVar("sm_ff2brain_ballistics","1","Iterative leading and pipe trajectory tests.",_,true,0.0,true,1.0);
    cvTactics=CreateConVar("sm_ff2brain_formation","1","Additional threat, escape and elevation decisions.",_,true,0.0,true,1.0);
    cvReaction=CreateConVar("sm_ff2brain_reaction","0.22","Visual reaction delay in seconds. Zero disables the perception model.",_,true,0.0,true,0.55);
    cvProfiles=CreateConVar("sm_ff2brain_sets","1","Mercenary bot loadouts after inventory application.",_,true,0.0,true,1.0);
    cvBoots=CreateConVar("sm_ff2brain_gunboats","1","Try to equip Gunboats on mobility Soldiers.",_,true,0.0,true,1.0);
    cvJumpSoldier=CreateConVar("sm_ff2brain_rocket_jump","2","0 off, 1 escape only, 2 also attempt airborne shovel attacks.",_,true,0.0,true,2.0);
    cvAnchor=CreateConVar("sm_ff2brain_support","1","Heavy and Medic coordinate with the Engineer.",_,true,0.0,true,1.0);
    cvTurn=CreateConVar("sm_ff2brain_turn_rate","300","Ordinary turn speed cap (30-1440 degrees/second). 0 disables smoothing.",_,true,0.0,true,1440.0);
    cvWorkDrop=CreateConVar("sm_ff2brain_eng_drop","260","Engineer return only, maximum verified step down in HU. 0 disables.",_,true,0.0,true,260.0);
    cvAvoidHale=CreateConVar("sm_ff2brain_eng_evade","520","Visible danger radius in HU for the Engineer. Closing speed extends it.",_,true,300.0,true,800.0);
    svGravity=FindConVar("sv_gravity");
    cvNav = CreateConVar("sm_ff2brain_nav", "1", "Read TF2 v16 nav on map load.", _, true, 0.0, true, 1.0);
    cvLearn = CreateConVar("sm_ff2brain_learn", "1", "Build extra walking links during play.", _, true, 0.0, true, 1.0);
    cvPads = CreateConVar("sm_ff2brain_pads", "1", "Learn directed trigger links.", _, true, 0.0, true, 1.0);
    cvBuild = CreateConVar("sm_ff2brain_build", "1", "Engineer planning, 0 leaves Engineer native.", _, true, 0.0, true, 1.0);
    cvCrisis = CreateConVar("sm_ff2brain_rage_exception", "0", "Allow solo RAGE in emergency or duel.", _, true, 0.0, true, 1.0);
    cvRoam = CreateConVar("sm_ff2brain_roam", "0.74", "Chance to flank, scout or seek high ground.", _, true, 0.0, true, 1.0);
    cvSpells = CreateConVar("sm_ff2brain_spells", "1", "Use AMS and unrestricted spell menus.", _, true, 0.0, true, 1.0);
    cvBudget = CreateConVar("sm_ff2brain_searches", "3", "Maximum route searches per decision.", _, true, 1.0, true, 10.0);
    cvAir = CreateConVar("sm_ff2brain_air_presses", "2", "Max air jump attempts for Scout or multijump.", _, true, 0.0, true, 5.0);
    cvTeleport=CreateConVar("sm_ff2brain_teleporter","1","Engineer builds an escape pair after establishing a nest.",_,true,0.0,true,1.0);
    cvNavAlias=CreateConVar("sm_ff2brain_nav_alias","1","Allow the alternate embedded NAV on 2fortdesk when no matching NAV exists.",_,true,0.0,true,1.0);
    cvFrame=CreateConVar("sm_ff2brain_budget_ms","2.5","Soft time limit per frame for new paths and graph growth.",_,true,0.5,true,12.0);
    cvMoving=CreateConVar("sm_ff2brain_movers","1","Predict moving brush collisions and evade them.",_,true,0.0,true,1.0);
    cvDrop=CreateConVar("sm_ff2brain_max_drop","112","Maximum walking drop on a planned descent.",_,true,42.0,true,260.0);
    cvHealth=CreateConVar("sm_ff2brain_health","0.60","Seek healing below this fraction of maximum HP.",_,true,0.1,true,0.94);
    cvSpawnGuard=CreateConVar("sm_ff2brain_spawn_guard","1","Disable engine bot class re-evaluation in FF2R, including setup.",_,true,0.0,true,1.0);
    cvRun=CreateConVar("sm_ff2brain_jump_speed","145","Minimum horizontal speed towards the takeoff direction in HU/s.",_,true,50.0,true,320.0);
    cvHigh=CreateConVar("sm_ff2brain_high_sentry","1","Search elevated, accessible sites before open ground.",_,true,0.0,true,1.0);
    cvEdges=CreateConVar("sm_ff2brain_edge_memory","1","Remember repeated ledge stops and commit to a detour.",_,true,0.0,true,1.0);
    classReeval=FindConVar("tf_bot_reevaluate_class_in_spawnroom");
    cvSpawnGuard.AddChangeHook(GuardChange);
    g_CvarEnable.AddChangeHook(GuardChange);
    HookEventEx("player_builtobject",Built);
    HookEventEx("player_upgradedobject",Upgraded);
    HookEventEx("player_team",ChangedSide);
    HookEventEx("player_disconnect",Departed,EventHookMode_Pre);
    HookEvent("player_hurt", Hurt);
    HookEvent("player_death", SpawnDeath);
    HookEvent("player_spawn", SpawnDeath);
    HookEventEx("player_calledformedic", Called);
    AddCommandListener(Voice, "voicemenu");
    RegAdminCmd("sm_ff2brain_status", Status, ADMFLAG_GENERIC);
    RegAdminCmd("sm_ff2brain_bots", BotList, ADMFLAG_GENERIC);
    RegAdminCmd("sm_ff2brain_scan", Scan, ADMFLAG_GENERIC);
    RegAdminCmd("sm_ff2brain_diag",Diagnostics,ADMFLAG_GENERIC);
    for (int i=1; i<=MaxClients; i++) if (IsClientInGame(i)) InstallHooks(i);
    AutoExecConfig(true, "ff2_bot_brain");
    g_CvarTick.AddChangeHook(Timing);
}

void StartClock()
{
    delete clock;
    if (!configured || !mapLive) return;
    clock = CreateTimer(g_CvarTick.FloatValue, Think, _, TIMER_REPEAT);
}

public void Timing(ConVar cv, const char[] oldVal, const char[] newVal) { StartClock(); }
bool HasNative(const char[] name)
{
    return GetFeatureStatus(FeatureType_Native, name) == FeatureStatus_Available;
}
void CheckAPI()
{
    CheckItems();
    ready = HasNative("FF2R_GetBossData") && HasNative("FF2R_DoBossSlot")
        && HasNative("FF2R_GetClientMinion") && HasNative("FF2R_GetGamemodeType");
    // Default Abilities swaps the two buttons in its own OnPlayerRunCmd.
    defaultFirst = false;
    Handle it = GetPluginIterator();
    char file[PLATFORM_MAX_PATH];
    while (MorePlugins(it))
    {
        Handle pl = ReadPlugin(it);
        if (pl == GetMyHandle()) break;
        GetPluginFilename(pl, file, sizeof(file));
        if (StrContains(file, "ff2r_default_abilities.smx", false) >= 0) defaultFirst = true;
    }
    delete it;
}
public void OnAllPluginsLoaded() { CheckAPI(); }
public void OnLibraryAdded(const char[] lib) { checkOrder = 0.0; }
public void OnLibraryRemoved(const char[] lib)
{
    attachBoots=false;
    if (StrEqual(lib,"tf2items",false)) itemAPI=false;
    checkOrder=0.0;
    if (StrEqual(lib, "ff2r") || StrEqual(lib, "freak_fortress_2"))
    {
        ready=false;
        CancelOrders();
        SyncSpawnGuard(false);
        for (int i = 1; i <= MaxClients; i++) Reset(i);
    }
}
public void OnMapStart()
{
    configured=false;
    mapLive=true;
    delete clock;
    CancelOrders();
    GetCurrentMap(brainMap,sizeof(brainMap));
    mineMap=StrEqual(brainMap,"vsh_minegay_ff2",false);
    deskMap=StrEqual(brainMap,"vsh_2fortdesk_ff2",false) || StrEqual(brainMap,"vsh_2fortdesk_v8",false);
    creviceMap=StrEqual(brainMap,"vsh_crevice_ff2",false);
    ClearLimit();
    for (int c=1;c<=MaxClients;c++) hadNest[c]=false;
    completed=activeCount=0;
    char day[16];
    FormatTime(day,sizeof(day),"%Y%m%d");
    BuildPath(Path_SM,journalFile,sizeof(journalFile),"logs/ff2brain_%s.log",day);
    readZonesAt=heartbeat=nextGrowth=0.0;
    nTraces=lastTraces=lastExpanded=lastPlans=traceBase=0;
    nPads=harms=noBuild=sentries=dispensers=boxes=kits=revives=0;
    invalidated=deferred=observations=slices=0;
    for (int m;m<sizeof(sampled);m++) sampled[m]=false;
    now = GetGameTime();
    nextEntities = checkOrder = 0.0;
    rosterFinal=false;
    markerFilters=0;
    for (int e;e<sizeof(markerIndex);e++) markerIndex[e]=false;
    scheduledRound++;
    rosterChanges=0;
    nextGuard=markerAge=0.0;
    markerSeen=markerGone=markerProgress=guardWrites=suicideEvents=0;
    for (int c=1; c<=MaxClients; c++) { markerHandle[c]=0; roster[c]=TFClass_Unknown; }
    frame = 0;
    maxSlice=0.0;
    served=pending=0;
    diagSeq=overBudget=scarSlot=scarCount=hazardCount=moversN=sweeps=0;
    refreshGeom=lastSweep=deadline=0.0;
    lastMs=peakMs=0.0;
    running = false;
    ClearGraph();
    for (int i = 1; i <= MaxClients; i++) Reset(i);
    for (int ent = MaxClients + 1; ent < GetMaxEntities(); ent++)
    {
        if (!IsValidEdict(ent)) continue;
        char name[64];
        GetEntityClassname(ent, name, sizeof(name));
        if (ent<sizeof(markerIndex)) markerIndex[ent]=StrEqual(name,"entity_revive_marker");
        HookTransit(ent, name);
    }
}
public void OnConfigsExecuted()
{
    if (!mapLive) return;
    now=GetGameTime();
    configured=false;
    CancelOrders();
    Journal("configs");
    CheckAPI();
    SyncSpawnGuard(true);
    LoadGraph();
    ReadRules();
    MapSites();
    configured=true;
    StartClock();
    Journal("ready");
}
public void OnMapEnd() { Journal("map-end"); StopMap(); }
public void OnPluginEnd()
{
    StopMap();
}
void InstallHooks(int i)
{
    if (!IsFakeClient(i) || IsClientSourceTV(i) || IsClientReplay(i)) return;
    SDKUnhook(i,SDKHook_WeaponSwitch,SwitchGuard);
    SDKUnhook(i,SDKHook_OnTakeDamagePost,WorldHit);
    SDKHookEx(i,SDKHook_WeaponSwitch,SwitchGuard);
    SDKHookEx(i,SDKHook_OnTakeDamagePost,WorldHit);
}
public void OnClientPutInServer(int i) { Reset(i); InstallHooks(i); }
public void OnClientDisconnect(int i) { guardBoss[i]=null; hadNest[i]=false; roster[i]=TFClass_Unknown; Reset(i); }
public void FF2R_OnBossRemoved(int client) { Reset(client); }
public void FF2R_OnBossCreated(int client, BossData cfg, bool setup)
{
    if (client<1 || client>MaxClients || !mapLive) return;
    Reset(client);
    roster[client]=TFClass_Unknown;
    if (configured && setup) AssignBots(true);
}

void Reset(int i)
{
    if (i < 1 || i > MaxClients) return;
    lifeId[i]++;
    NewJourney(i);
    if (guardBoss[i] && ready && IsClientInGame(i)) Restore(i);
    ClearReflex(i);
    Pilot freshPilot;
    pilot[i]=freshPilot;
    Workshop cleanWork;
    shop[i]=cleanWork;
    Intent clearIntent;
    job6[i]=clearIntent;
    Actions action;
    act[i]=action;
    act[i].nextEquip=GetGameTime()+0.55;
    minionType[i]=0;
    Tactics blank;
    tac[i]=blank;
    Brain clean;
    ClearRules(i);
    Powers fresh;
    b[i] = clean;
    tac[i].rescueBlock=1;
    cap[i] = fresh;
    b[i].stride = (i%2) ? -1.0 : 1.0;
    b[i].progress = GetGameTime();
    guardBoss[i] = null;
    alive[i] = mainBoss[i] = minion[i] = false;
    callRest[i] = callUntil[i] = launchTime[i] = groundedAt[i] = 0.0;
    lastProbe[i] = nextPlan[i] = toPad[i] = padEnd[i] = padRetry[i] = 0.0;
    inFlight[i] = pushed[i] = teleportTouch[i] = false;
    liftUntil[i] = 0.0;
    nearPad[i] = -1;
    lastNode[i] = launchNode[i] = padDest[i] = remain[i] = navEdge[i] = pathGoal[i] = preferred[i] = 0;
    pathOK[i] = false;
    cmdCount[i] = fired[i] = rageCount[i] = mobCount[i] = castCount[i] = 0;
    for (int j = 1; j <= MaxClients; j++)
    {
        threat[i][j] = threat[j][i] = 0.0;
        hurtTime[i][j] = hurtTime[j][i] = 0.0;
        if (b[j].target == i) b[j].target = 0;
        if (act[j].focus==i)
        {
            act[j].focus=0;
            b[j].keys&=~(IN_ATTACK|IN_ATTACK2);
        }
        if (b[j].job==i) b[j].job=0;
        if (fight[j].hitBy==i) fight[j].hitBy=0;
        if (preferred[j] == i) preferred[j] = 0;
    }
}
public void SpawnDeath(Event event, const char[] name, bool silent)
{
    if (StrEqual(name,"player_death") && (event.GetInt("death_flags") & TF_DEATHFLAG_DEADRINGER)) return;
    int i=GetClientOfUserId(event.GetInt("userid"));
    if (i && IsClientInGame(i) && IsFakeClient(i) && StrEqual(name,"player_death"))
    {
        if (event.GetInt("customkill")==TF_CUSTOM_SUICIDE && event.GetInt("attacker")==event.GetInt("userid")) suicideEvents++;
        char weapon[48];
        event.GetString("weapon",weapon,sizeof(weapon));
        if (running && b[i].controlled && event.GetInt("attacker")!=event.GetInt("userid") && (StrEqual(weapon,"trigger_hurt") || StrEqual(weapon,"func_tracktrain")
            || StrEqual(weapon,"func_tanktrain") || StrEqual(weapon,"fall") || StrEqual(weapon,"worldspawn")))
        {
            float point[3];
            GetClientAbsOrigin(i,point);
            MarkRisk(point,GetGameTime()+55.0);
            if (navEdge[i]) linkBlock[navEdge[i]]=GetGameTime()+28.0;
        }
        if (sense[i].jumps || sense[i].canceled || sense[i].confirmed || sense[i].markerMoves || sense[i].misfires)
            Record("combat uid=%d rj=%d/%d abort=%d swings=%d pistol=%d jams=%d markerBypass=%d",
                GetClientUserId(i),sense[i].jumpOK,sense[i].jumps,sense[i].canceled,sense[i].swings,
                sense[i].confirmed,sense[i].misfires,sense[i].markerMoves);
        if (job6[i].seeks || job6[i].shield || job6[i].climbs)
            Record("end uid=%d kit=%d/+%d ammo=%d/+%d metal=+%d loops=%d climbs=%d shots=%d",
                GetClientUserId(i),job6[i].medTrips,job6[i].healGain,job6[i].gunTrips,job6[i].ammoGain,
                tac[i].metalGained,act[i].stalls,job6[i].climbs,job6[i].fired);
        Record("death uid=%d team=%d attacker=%d weapon=%s custom=%d ai=%s z=%.0f",event.GetInt("userid"),GetClientTeam(i),event.GetInt("attacker"),weapon,event.GetInt("customkill"),b[i].state,pos[i][2]);
    }
    if (i && IsClientInGame(i) && IsFakeClient(i) && StrEqual(name,"player_spawn"))
        Record("spawn uid=%d team=%d class=%d",event.GetInt("userid"),GetClientTeam(i),TF2_GetPlayerClass(i));
    Reset(i);
    if (i>0 && StrEqual(name,"player_spawn")) sense[i].equipAt=GetGameTime()+0.7;
    nextEntities = 0.0;
}
float ThreatAt(int i, int j, float t)
{
    float age = t - hurtTime[i][j];
    return age > 20.0 ? 0.0 : threat[i][j] * Pow(0.86, age);
}
public void Hurt(Event event, const char[] name, bool silent)
{
    if (!running) return;
    int i = GetClientOfUserId(event.GetInt("userid"));
    int j = GetClientOfUserId(event.GetInt("attacker"));
    if (!i || !j || i == j || team[i] == team[j]) return;
    float t = GetGameTime();
    b[i].lastHurt = t;
    fight[i].hitBy=j; fight[i].lastHit=t;
    if (mainBoss[i] && IsFakeClient(i)) Noise(i,j,t,true);
    if (event.GetInt("damageamount")>0) act[j].lastDamage=t;
    if (!mainBoss[i]) return;
    if (job6[i].dodge>0)
    {
        int w=GetEntPropEnt(j,Prop_Send,"m_hActiveWeapon");
        if (BulletKind(WeaponKind(w,-1)) || (event.GetInt("weaponid")==0 && sentries>0)) job6[i].bulletAt=t;
    }
    threat[i][j] = MinF(3500.0, ThreatAt(i,j,t) + float(event.GetInt("damageamount")));
    hurtTime[i][j] = t;
}
public Action Voice(int i, const char[] command, int argc)
{
    if (i > 0 && running && argc >= 2)
    {
        char a[8], d[8];
        GetCmdArg(1, a, sizeof(a));
        GetCmdArg(2, d, sizeof(d));
        if (StrEqual(a,"0") && StrEqual(d,"0")) CallForHelp(i);
    }
    return Plugin_Continue;
}
public Action OnClientCommandKeyValues(int i, KeyValues kv)
{
    if (running && i>0 && IsClientInGame(i) && !IsFakeClient(i))
    {
        char type[40];
        kv.GetSectionName(type,sizeof(type));
        if (StrEqual(type,"+helpme_server",false)) CallForHelp(i);
    }
    return Plugin_Continue;
}
public void Called(Event event, const char[] name, bool silent)
{
    CallForHelp(GetClientOfUserId(event.GetInt("userid")));
}
void CallForHelp(int i)
{
    if (!running || !i || !IsClientInGame(i) || IsFakeClient(i) || !IsPlayerAlive(i) || mainBoss[i]) return;
    float t = GetGameTime();
    if (t >= callRest[i] && t > callUntil[i]) callUntil[i] = t + 7.0;
}

float MinF(float x, float y) { return x < y ? x : y; }
float MaxF(float x, float y) { return x > y ? x : y; }
float Clamp(float x, float a, float z) { return MinF(z,MaxF(x,a)); }
float D2(const float a[3], const float z[3])
{
    float x = z[0]-a[0], y = z[1]-a[1];
    return SquareRoot(x*x+y*y);
}
float D(const float a[3], const float z[3]) { return GetVectorDistance(a,z); }
float Yaw(const float a[3], const float z[3]) { return ArcTangent2(z[1]-a[1],z[0]-a[0]); }
void Offset(const float a[3], float yaw, float len, float out[3])
{
    out[0] = a[0] + Cosine(yaw)*len;
    out[1] = a[1] + Sine(yaw)*len;
    out[2] = a[2];
}
void Aim(int i, const float p[3])
{
    float vec[3];
    MakeVectorFromPoints(eye[i], p, vec);
    GetVectorAngles(vec,b[i].look);
    if (b[i].look[0] > 180.0) b[i].look[0] -= 360.0;
    b[i].look[0] = Clamp(b[i].look[0], -89.0,89.0);
    if (b[i].look[1] > 180.0) b[i].look[1] -= 360.0;
    b[i].look[2] = 0.0;
    b[i].aim = true;
}
void Label(int i, const char[] label) { strcopy(b[i].state, sizeof(Brain::state), label); }
int Prop(int ent, const char[] key, int fallback = 0)
{
    return HasEntProp(ent,Prop_Send,key) ? GetEntProp(ent,Prop_Send,key) : fallback;
}
int Owner(int ent, const char[] key)
{
    return HasEntProp(ent,Prop_Send,key) ? GetEntPropEnt(ent,Prop_Send,key) : -1;
}
bool Entity(int ent) { return ent > MaxClients && IsValidEntity(ent); }
bool ObjPos(int ref, float p[3], int t = 0)
{
    int ent = EntRefToEntIndex(ref);
    if (!Entity(ent) || !HasEntProp(ent,Prop_Send,"m_vecOrigin") || (t && Prop(ent,"m_iTeamNum") != t) || Prop(ent,"m_bCarried") || Prop(ent,"m_bPlacing")) return false;
    GetEntPropVector(ent,Prop_Send,"m_vecOrigin",p);
    return true;
}
void Collect(const char[] name, int refs[MAX_SITES], int &count)
{
    int ent = -1;
    while (count < MAX_SITES && (ent = FindEntityByClassname(ent,name)) != -1)
        refs[count++] = EntIndexToEntRef(ent);
}
void MapSites()
{
    teleporters = revives = sentries = dispensers = boxes = kits = 0;
    if (now>=readZonesAt) ReadBuildZones();
    Collect("entity_revive_marker",markers,revives);
    for (int k;k<revives;k++)
    {
        int id=EntRefToEntIndex(markers[k]);
        if (id>MaxClients && id<sizeof(markerIndex)) markerIndex[id]=true;
    }
    ObserveMarkers();
    Collect("obj_teleporter",teleRefs,teleporters);
    Collect("obj_sentrygun",sentry,sentries);
    Collect("obj_dispenser",disp,dispensers);
    Collect("item_ammopack_small",ammo,boxes);
    Collect("item_ammopack_medium",ammo,boxes);
    Collect("item_ammopack_full",ammo,boxes);
    Collect("tf_ammo_pack",ammo,boxes);
    Collect("item_healthkit_small",meds,kits);
    Collect("item_healthkit_medium",meds,kits);
    Collect("item_healthkit_full",meds,kits);
    nextEntities = now + (revives ? 0.25 : 0.45);
}
bool Cond(int i, TFCond c) { return TF2_IsPlayerInCondition(i,c); }
int BaseHealth(TFClassType job)
{
    switch (job)
    {
        case TFClass_Heavy: return 300;
        case TFClass_Soldier: return 200;
        case TFClass_DemoMan, TFClass_Pyro: return 175;
        case TFClass_Medic: return 150;
    }
    return 125;
}
void Snapshot()
{
    allBoss = 0;
    int resource = GetPlayerResourceEntity();
    for (int i = 1; i <= MaxClients; i++)
    {
        reserved[i] = beamCount[i] = 0;
        alive[i] = mainBoss[i] = minion[i] = false;
        if (!IsClientInGame(i) || !IsPlayerAlive(i) || (team[i]=GetClientTeam(i)) < 2) continue;
        alive[i] = true;
        BossData boss = FF2R_GetBossData(i);
        minionType[i]=FF2R_GetClientMinion(i);
        minion[i] = minionType[i]!=0;
        if (minionType[i]==2) { alive[i]=false; continue; }
        mainBoss[i] = boss != null && !minion[i];
        if (mainBoss[i]) allBoss++;
        GetClientAbsOrigin(i,pos[i]);
        GetClientEyePosition(i,eye[i]);
        GetEntPropVector(i,Prop_Data,"m_vecAbsVelocity",speed[i]);
        grounded[i] = (GetEntityFlags(i) & FL_ONGROUND) != 0;
        hp[i] = GetClientHealth(i);
        int mx = boss ? boss.MaxHealth : 0;
        if (mx <= 0 && resource > 0 && HasEntProp(resource,Prop_Send,"m_iMaxHealth") && i<GetEntPropArraySize(resource,Prop_Send,"m_iMaxHealth"))
            mx = GetEntProp(resource,Prop_Send,"m_iMaxHealth",4,i);
        role[i] = TF2_GetPlayerClass(i);
        maxHP[i] = mx > 0 ? mx : BaseHealth(role[i]);
        gun[i] = GetEntPropEnt(i,Prop_Send,"m_hActiveWeapon");
        DiscoverRobot(i,boss);
        invuln[i] = Cond(i,TFCond_Ubercharged) || Cond(i,TFCond_UberchargedHidden)
            || Cond(i,TFCond_UberchargedCanteen) || Cond(i,TFCond_Bonked);
        hidden[i] = Cond(i,TFCond_Cloaked) && !Cond(i,TFCond_CloakFlicker) && !Cond(i,TFCond_OnFire);
        if (role[i] == TFClass_Medic && Entity(gun[i]))
        {
            int patient = Owner(gun[i],"m_hHealingTarget");
            if (patient > 0 && patient <= MaxClients) beamCount[patient]++;
        }
    }
}


// The engine can re-evaluate classes during setup, before there is a boss.
// Restore a setting only if this instance was responsible for changing it.
void SyncSpawnGuard(bool allow)
{
    if (!classReeval) return;
    if (allow && ready && g_CvarEnable.BoolValue && cvSpawnGuard.BoolValue && FF2R_GetGamemodeType()==2)
    {
        if (classReeval.BoolValue)
        {
            classReeval.BoolValue=false;
            if (!classReeval.BoolValue)
            {
                ownReeval=true;
                guardWrites++;
                Record("spawn guard set tf_bot_reevaluate_class_in_spawnroom=0");
            }
        }
    }
    else if (ownReeval)
    {
        ownReeval=false;
        if (!classReeval.BoolValue) classReeval.BoolValue=true;
    }
}
public void GuardChange(ConVar setting,const char[] oldVal,const char[] newVal)
{
    if (configured && !g_CvarEnable.BoolValue) CancelOrders();
    SyncSpawnGuard(configured);
}
void ObserveMarkers()
{
    bool present[P];
    for (int k; k<revives; k++)
    {
        int e=EntRefToEntIndex(markers[k]);
        if (!Entity(e)) continue;
        int c=Owner(e,"m_hOwner");
        if (c<1) c=Owner(e,"m_hOwnerEntity");
        if (c<1 || c>MaxClients || !IsClientInGame(c)) continue;
        int health=Prop(e,"m_iHealth");
        present[c]=true;
        if (markerHandle[c]!=markers[k])
        {
            markerSeen++;
            markerHandle[c]=markers[k];
            markerTime[c]=now;
            markerHealth[c]=health;
            Record("marker+ uid=%d ent=%d team=%d hp=%d",GetClientUserId(c),e,Prop(e,"m_iTeamNum"),health);
        }
        if (health>markerHealth[c])
        {
            if (markerHealth[c]<=1) Record("marker-beam uid=%d ent=%d hp=%d",GetClientUserId(c),e,health);
            markerProgress++;
            markerHealth[c]=health;
        }
    }
    for (int c=1; c<=MaxClients; c++)
    {
        if (!markerHandle[c] || present[c]) continue;
        markerGone++;
        markerAge=now-markerTime[c];
        Record("marker- slot=%d age=%.1f hp=%d ownerAlive=%d",c,markerAge,markerHealth[c],IsClientInGame(c) && IsPlayerAlive(c));
        markerHandle[c]=0;
    }
}

// Optional TF2Items API. An ordinary Medic is still functional without it.
native void TF2Util_EquipPlayerWearable(int client,int wearable);
native Handle TF2Items_CreateItem(int flags);
native void TF2Items_SetClassname(Handle item,const char[] name);
native void TF2Items_SetItemIndex(Handle item,int index);
native void TF2Items_SetQuality(Handle item,int quality);
native void TF2Items_SetLevel(Handle item,int level);
native void TF2Items_SetNumAttributes(Handle item,int count);
native int TF2Items_GiveNamedItem(int client,Handle item);
public APLRes AskPluginLoad2(Handle myself,bool late,char[] error,int maxlength)
{
    MarkNativeAsOptional("TF2Util_EquipPlayerWearable");
    MarkNativeAsOptional("TF2Items_CreateItem");
    MarkNativeAsOptional("TF2Items_SetClassname");
    MarkNativeAsOptional("TF2Items_SetItemIndex");
    MarkNativeAsOptional("TF2Items_SetQuality");
    MarkNativeAsOptional("TF2Items_SetLevel");
    MarkNativeAsOptional("TF2Items_SetNumAttributes");
    MarkNativeAsOptional("TF2Items_GiveNamedItem");
    return APLRes_Success;
}
void AddTactics()
{
    cvWaitSite=CreateConVar("sm_ff2brain_site_timeout","2.4","Seconds without closing on an ordinary build spot before switching.",_,true,1.2,true,6.0);
    cvStock=CreateConVar("sm_ff2brain_stock","120","Preferred metal stock on a trip for upgrades when nearby pickups exist.",_,true,50.0,true,200.0);
    cvGear=CreateConVar("sm_ff2brain_gear_ams","1","Allow situational AMS weapon, disarm and dodge use outside an area rage.",_,true,0.0,true,1.0);
    cvRoster=CreateConVar("sm_ff2brain_roster","1","0 native, 1 bot Hale takes first place, 2 count merc bots only",_,true,0.0,true,2.0);
    cvCrossbow=CreateConVar("sm_ff2brain_crossbow","1","Equip Crusader's Crossbow on bot merc Medics with TF2Items.",_,true,0.0,true,1.0);
    cvMinions=CreateConVar("sm_ff2brain_minions","1","Fight as live summoned bots. Leave dead minions alone.",_,true,0.0,true,1.0);
    cvLoopTime=CreateConVar("sm_ff2brain_loop_time","4.6","Seconds without useful progress before changing the approach.",_,true,2.5,true,14.0);
    cvPerch=CreateConVar("sm_ff2brain_sniper_range","1350","Preferred sniper range in HU.",_,true,700.0,true,3200.0);
    cvScrap=CreateConVar("sm_ff2brain_metal_radius","1250","Local ammo search radius and maximum box distance from the sentry (HU).",_,true,250.0,true,2600.0);
    cvSync=CreateConVar("sm_ff2brain_aim_sync","1","Correct persistent view drift on controlled bots.",_,true,0.0,true,1.0);
    HookEventEx("teamplay_round_start",OpenRoster,EventHookMode_PostNoCopy);
    HookEventEx("arena_round_start",SealRoster,EventHookMode_PostNoCopy);
    HookEventEx("teamplay_setup_finished",SealRoster,EventHookMode_PostNoCopy);
    HookEventEx("player_healed",HealingEvent);
    HookEventEx("post_inventory_application",InventoryReady);
}
void CheckItems()
{
    attachBoots=HasNative("TF2Util_EquipPlayerWearable");
    itemAPI=HasNative("TF2Items_CreateItem") && HasNative("TF2Items_GiveNamedItem") &&
        HasNative("TF2Items_SetClassname") && HasNative("TF2Items_SetItemIndex") &&
        HasNative("TF2Items_SetQuality") && HasNative("TF2Items_SetLevel") && HasNative("TF2Items_SetNumAttributes");
}
TFClassType RoleAt(int index,bool botBoss,int policy)
{
    static const TFClassType classes[]={TFClass_Medic,TFClass_Engineer,TFClass_Heavy,TFClass_DemoMan,
        TFClass_Soldier,TFClass_Scout,TFClass_Pyro,TFClass_Sniper};
    if (!policy || index<0) return TFClass_Unknown;
    return classes[(index+((policy==1 && botBoss) ? 1 : 0))%sizeof(classes)];
}
bool NativeBot(int i)
{
    return IsClientInGame(i) && IsFakeClient(i) && !IsClientSourceTV(i) && !IsClientReplay(i) && GetClientTeam(i)>=2;
}
bool RosterMode()
{
    return ready && cvRoster.IntValue>0 && g_CvarEnable.BoolValue && g_CvarRedEnable.BoolValue && FF2R_GetGamemodeType()==2;
}
// Put a Medic among the first few bots even when the boss consumed slot
// zero. Count human medics on the mercenary team, including desired class
// before spawning. Never change a human or force a live switch at mid-round.
TFClassType TeamSlot(int rank,int count,int humans,int capMed,bool botBoss,int policy)
{
    if (!policy) return TFClass_Unknown;
    bool skip=botBoss && policy==1;
    int need=count>=11 ? 3 : (count>=6 ? 2 : (skip && count<3 ? 0 : 1));
    if (need>capMed) need=capMed;
    need-=humans;
    if (need<0) need=0;
    int normal=rank;
    for (int n;n<need;n++)
    {
        int index=n ? n*5 : (skip ? 2 : 0);
        if (rank==index) return TFClass_Medic;
        if (rank>index) normal--;
    }
    return RoleAt(1+normal%7,false,2);
}
// The Rewrite creates its boss before respawning the mercenary team. Only seed
// desired classes then. Reconcile actual classes once during round setup.
void AssignBots(bool seed)
{
    if (!RosterMode() || GameRules_GetProp("m_bInWaitingForPlayers",1)) return;
    int bossTeam,rank;
    bool botBoss;
    for (int i=1;i<=MaxClients;i++)
    {
        if (!IsClientInGame(i) || GetClientTeam(i)<2 || !FF2R_GetBossData(i) || FF2R_GetClientMinion(i)) continue;
        if (bossTeam && bossTeam!=GetClientTeam(i)) return; // Boss vs Boss
        bossTeam=GetClientTeam(i);
        if (NativeBot(i)) botBoss=true;
    }
    if (!bossTeam) return;
    int count;
    medicHumans=medicBots=0;
    for (int c=1;c<=MaxClients;c++)
    {
        if (!IsClientInGame(c) || GetClientTeam(c)<2 || FF2R_GetBossData(c) || FF2R_GetClientMinion(c)) continue;
        if (NativeBot(c)) { if (seed || GetClientTeam(c)!=bossTeam) count++; continue; }
        if (IsFakeClient(c) || (!seed && GetClientTeam(c)==bossTeam)) continue;
        if (TF2_GetPlayerClass(c)==TFClass_Medic ||
            (!IsPlayerAlive(c) && Prop(c,"m_iDesiredPlayerClass")==view_as<int>(TFClass_Medic))) medicHumans++;
    }
    for (int i=1;i<=MaxClients;i++)
    {
        if (!NativeBot(i) || FF2R_GetBossData(i) || FF2R_GetClientMinion(i)) continue;
        if (!seed && GetClientTeam(i)==bossTeam) continue;
        TFClassType expected=TeamSlot(rank++,count,medicHumans,cvMedics ? cvMedics.IntValue : 3,botBoss,cvRoster.IntValue);
        if (expected==TFClass_Medic) medicBots++;
        roster[i]=expected;
        if (GetEntProp(i,Prop_Send,"m_iDesiredPlayerClass")!=view_as<int>(expected))
            SetEntProp(i,Prop_Send,"m_iDesiredPlayerClass",view_as<int>(expected));
        if (seed || !cvRegen.BoolValue || !IsPlayerAlive(i) || TF2_GetPlayerClass(i)==expected) continue;
        // No joinclass, suicide, respawn or live rebalancing.
        b[i].controlled=false;
        int life=lifeId[i];
        Journal("regen-begin",2,i,view_as<int>(expected));
        TF2_SetPlayerClass(i,expected);
        if (life!=lifeId[i] || !NativeBot(i) || !IsPlayerAlive(i) || TF2_GetPlayerClass(i)!=expected) continue;
        TF2_RegeneratePlayer(i);
        Journal("regen-end",2,i,view_as<int>(expected));
        rosterChanges++;
        if (IsClientInGame(i)) Record("roster uid=%d class=%d",GetClientUserId(i),expected);
    }
}
public void OpenRoster(Event event,const char[] name,bool silent)
{
    ClearLimit();
    CancelOrders();
    rotation++;
    rosterFinal=false;
    for (int i=1;i<=MaxClients;i++) roster[i]=TFClass_Unknown;
    RequestFrame(PreRoundRoster,++scheduledRound);
}
public void PreRoundRoster(any serial)
{
    if (!configured || scheduledRound!=serial || rosterFinal || GameRules_GetRoundState()!=RoundState_Preround) return;
    AssignBots(false);
}
public void SealRoster(Event event,const char[] name,bool silent)
{
    if (!configured || rosterFinal || GameRules_GetProp("m_bInWaitingForPlayers",1)) return;
    if (ready && FF2R_GetGamemodeType()==2 && !ffStart && StrEqual(name,"arena_round_start")) ffStart=GetGameTime();
    rosterFinal=true;
    AssignBots(false);
}
public void InventoryReady(Event event,const char[] name,bool silent)
{
    int i=GetClientOfUserId(event.GetInt("userid"));
    if (i && IsClientInGame(i) && IsFakeClient(i))
    {
        act[i].nextEquip=GetGameTime()+0.4;
        sense[i].equipAt=GetGameTime()+0.7;
        b[i].locked=b[i].weapon=0;
    }
}
bool Crossbow(int w)
{
    if (!Entity(w)) return false;
    char cls[40];
    GetEntityClassname(w,cls,sizeof(cls));
    return StrEqual(cls,"tf_weapon_crossbow");
}
// Run after the FF2R inventory and its possible recursive regeneration have
// settled. Keep the original weapon until a real crossbow has been created.
void EquipMedic(int i)
{
    if (!cvInventory.IntValue || !cvCrossbow.BoolValue || !itemAPI || now<act[i].nextEquip || act[i].weaponChanges>=3) return;
    act[i].nextEquip=now+2.5;
    int old=GetPlayerWeaponSlot(i,0);
    if (Crossbow(old) || !NativeBot(i) || !IsPlayerAlive(i) || TF2_GetPlayerClass(i)!=TFClass_Medic
        || FF2R_GetClientMinion(i) || FF2R_GetBossData(i) || !Entity(GetPlayerWeaponSlot(i,1))) return;
    act[i].weaponChanges++;
    if (!Entity(old)) return;
    if (SwapGear(i,0,old,305,"tf_weapon_crossbow",false))
        Record("crossbow uid=%d item=305",GetClientUserId(i));
    else if (IsClientInGame(i)) Record("crossbow-failed uid=%d",GetClientUserId(i));
}
public void HealingEvent(Event event,const char[] name,bool silent)
{
    if (!running) return;
    int i=GetClientOfUserId(event.GetInt("healer"));
    if (i<1 || !b[i].controlled) return;
    if (event.GetInt("amount")>0) act[i].lastGain=GetGameTime();
    if (act[i].boltTarget>0 && GetClientOfUserId(event.GetInt("patient"))==act[i].boltTarget &&
        act[i].boltRest>GetGameTime() && event.GetInt("amount")>=30) act[i].boltHeals++;
}

int Loadout(TFClassType cls,int rank,int round)
{
    if (cls==TFClass_Soldier)
    {
        static const int sets[]={1,2,0,3,4};
        return sets[rank%5];
    }
    if (cls==TFClass_Spy || cls==TFClass_Unknown) return 0;
    if (cls==TFClass_DemoMan)
    {
        static const int sets[]={0,3,1,4,2,5};
        return sets[(rank+round)%6];
    }
    return (rank+round)%((cls==TFClass_Sniper || cls==TFClass_Medic || cls==TFClass_Engineer) ? 4 : 5);
}
bool StockFor(int slot,int def)
{
    if (slot==1) return def==10 || def==12 || def==20 || def==207 || def==199;
    if (slot==2) return def==1 || def==191 || def==6 || def==7 || def==8 || def==196 || def==197 || def==198;
    return def==9 || def==199 || (def>=13 && def<=15) || def==19 || def==18 || def==21 ||
        def==200 || def==201 || def==202 || def==205 || def==206 || def==208;
}
int MakeWearable(int def,const char[] name)
{
    // As in FF2R, make a wearable through the entity factory. Never pass
    // a tf_wearable to EquipPlayerWeapon or the active-weapon selector.
    int w=CreateEntityByName(name);
    if (!Entity(w)) return -1;
    if (!HasEntProp(w,Prop_Send,"m_iItemDefinitionIndex") || !HasEntProp(w,Prop_Send,"m_bInitialized") ||
        !HasEntProp(w,Prop_Send,"m_iEntityQuality") || !HasEntProp(w,Prop_Send,"m_iEntityLevel") ||
        !HasEntProp(w,Prop_Send,"m_hOwnerEntity"))
    {
        RemoveEntity(w);
        return -1;
    }
    SetEntProp(w,Prop_Send,"m_iItemDefinitionIndex",def);
    SetEntProp(w,Prop_Send,"m_bInitialized",1);
    SetEntProp(w,Prop_Send,"m_iEntityQuality",6);
    SetEntProp(w,Prop_Send,"m_iEntityLevel",1);
    int ref=EntIndexToEntRef(w);
    bool spawned=DispatchSpawn(w);
    w=EntRefToEntIndex(ref);
    if (!spawned || !Entity(w))
    {
        if (Entity(w)) RemoveEntity(w);
        return -1;
    }
    return w;
}
int MakeStockVariant(int i,int def,const char[] name)
{
    // Preserve schema attributes, including the airborne crit of #416.
    Handle item=TF2Items_CreateItem(31|32|64);
    if (!item) return -1;
    TF2Items_SetClassname(item,name);
    TF2Items_SetItemIndex(item,def);
    TF2Items_SetLevel(item,1);
    TF2Items_SetQuality(item,6);
    TF2Items_SetNumAttributes(item,0);
    int w=TF2Items_GiveNamedItem(i,item);
    delete item;
    return w;
}
bool StandardSet(int i,int slot,int def,const char[] name)
{
    if (!cvInventory.IntValue || !itemAPI) return false;
    bool shield=def==131 || def==406;
    bool boots=def==133;
    bool wearable=shield || boots;
    if (wearable && cvInventory.IntValue<2) return false;
    if (shield && (!attachBoots || !cvShield || !cvShield.BoolValue)) return false;
    if (boots && (!attachBoots || !cvBoots.BoolValue)) return false;
    int old=GetPlayerWeaponSlot(i,slot);
    if (!Entity(old) || !StockFor(slot,Prop(old,"m_iItemDefinitionIndex",-1))) return false;
    if (shield)
    {
        if (Prop(old,"m_iItemDefinitionIndex")!=20 && Prop(old,"m_iItemDefinitionIndex")!=207) return false;
        int e=-1;
        while ((e=FindEntityByClassname(e,"tf_wearable_demoshield"))!=-1)
            if (Owner(e,"m_hOwnerEntity")==i) return false;
    }
    if (boots)
    {
        int e=-1;
        while ((e=FindEntityByClassname(e,"tf_wearable"))!=-1)
            if (Owner(e,"m_hOwnerEntity")==i && (Prop(e,"m_iItemDefinitionIndex")==133 || Prop(e,"m_iItemDefinitionIndex")==444)) return false;
    }
    return SwapGear(i,slot,old,def,name,wearable);
}
bool SameMerc(int i,int life,int side,TFClassType cls)
{
    return lifeId[i]==life && NativeBot(i) && IsPlayerAlive(i) && GetClientTeam(i)==side &&
        TF2_GetPlayerClass(i)==cls && !FF2R_GetBossData(i) && !FF2R_GetClientMinion(i);
}
bool FreeGear(int w)
{
    return Entity(w) && Owner(w,"m_hOwnerEntity")<=0 && Owner(w,"m_hOwner")<=0;
}
void DiscardFree(int ref)
{
    int w=EntRefToEntIndex(ref);
    if (FreeGear(w)) RemoveEntity(w);
}
// GiveNamedItem, DispatchSpawn, detachment and equipping can all run other
// plugins. Keep serials, never delete a re-used index or steal an owned item.
bool SwapGear(int i,int slot,int old,int def,const char[] name,bool wearable)
{
    if (!cvInventory.IntValue || !itemAPI || !NativeBot(i) || !Entity(old) || !IsPlayerAlive(i)) return false;
    if (wearable && (cvInventory.IntValue<2 || !attachBoots || !HasNative("TF2Util_EquipPlayerWearable"))) return false;
    int life=lifeId[i],side=GetClientTeam(i);
    TFClassType cls=TF2_GetPlayerClass(i);
    if (!SameMerc(i,life,side,cls) || Cond(i,TFCond_Taunting) || Prop(i,"m_bCarryingObject")) return false;
    if (cls==TFClass_Pyro && slot==0 && GetEntPropEnt(i,Prop_Send,"m_hActiveWeapon")==old) return false;
    int prev=EntIndexToEntRef(old);
    Journal("equip-begin",2,i,def);
    int w=wearable ? MakeWearable(def,name) : MakeStockVariant(i,def,name);
    old=EntRefToEntIndex(prev);
    if (!Entity(w) || w==old) { Journal("equip-no-item",2,i,def); return false; }
    int ref=EntIndexToEntRef(w);
    char classname[64];
    GetEntityClassname(w,classname,sizeof(classname));
    if (!StrEqual(classname,name) || Prop(w,"m_iItemDefinitionIndex",-1)!=def || !FreeGear(w))
    {
        if (StrEqual(classname,name)) DiscardFree(ref);
        Journal("equip-reject",2,i,def);
        return false;
    }
    if (!SameMerc(i,life,side,cls) || !Entity(old) || GetPlayerWeaponSlot(i,slot)!=old || !RemovePlayerItem(i,old))
    {
        DiscardFree(ref);
        Journal("equip-cancel",2,i,def);
        return false;
    }
    w=EntRefToEntIndex(ref);
    if (SameMerc(i,life,side,cls) && FreeGear(w) && !Entity(GetPlayerWeaponSlot(i,slot)))
    {
        b[i].locked=b[i].weapon=0;
        if (!wearable) EquipPlayerWeapon(i,w);
        else if (attachBoots && HasNative("TF2Util_EquipPlayerWearable")) TF2Util_EquipPlayerWearable(i,w);
    }
    w=EntRefToEntIndex(ref);
    bool same=SameMerc(i,life,side,cls);
    bool ok=same && Entity(w) && (wearable ? Owner(w,"m_hOwnerEntity")==i : GetPlayerWeaponSlot(i,slot)==w);
    if (ok)
    {
        sense[i].equips++;
        if (def==133) sense[i].wear=ref;
        else if (wearable) fight[i].shield=ref;
        else sense[i].equippedItem=def;
        DiscardFree(prev);
    }
    else
    {
        if (same && !wearable && Entity(w) && Owner(w,"m_hOwnerEntity")==i) RemovePlayerItem(i,w);
        DiscardFree(ref);
        old=EntRefToEntIndex(prev);
        if (SameMerc(i,life,side,cls) && Entity(old) && !Entity(GetPlayerWeaponSlot(i,slot)) &&
            (FreeGear(old) || Owner(old,"m_hOwnerEntity")==i)) EquipPlayerWeapon(i,old);
        else DiscardFree(prev);
    }
    Journal(ok ? "equip-end" : "equip-rollback",2,i,def);
    if (!SameMerc(i,life,side,cls)) return false;
    gun[i]=GetEntPropEnt(i,Prop_Send,"m_hActiveWeapon");
    return ok;
}
void DetectGear(int i)
{
    int e=-1;
    if (role[i]==TFClass_Soldier)
    {
        sense[i].wear=0;
        while ((e=FindEntityByClassname(e,"tf_wearable"))!=-1)
            if (Owner(e,"m_hOwnerEntity")==i && Prop(e,"m_iItemDefinitionIndex")==133)
            { sense[i].wear=EntIndexToEntRef(e); break; }
    }
    else if (role[i]==TFClass_DemoMan)
    {
        fight[i].shield=0;
        while ((e=FindEntityByClassname(e,"tf_wearable_demoshield"))!=-1)
            if (Owner(e,"m_hOwnerEntity")==i)
            { fight[i].shield=EntIndexToEntRef(e); break; }
    }
}
void EquipSet(int i)
{
    if (sense[i].equipAt<=0.0 || now<sense[i].equipAt
        || mainBoss[i] || minion[i] || act[i].summon || minionType[i] || !NativeBot(i) || !IsPlayerAlive(i)
        || TF2_GetPlayerClass(i)!=role[i] || FF2R_GetClientMinion(i) || FF2R_GetBossData(i)
        || (role[i]==TFClass_Engineer && !cvBuild.BoolValue)) return;
    DetectGear(i);
    if (!cvProfiles || !cvProfiles.BoolValue || !cvInventory.IntValue || !itemAPI)
    {
        sense[i].equipAt=0.0;
        return;
    }
    sense[i].equipAt=0.0;
    int rank;
    for (int k=1;k<i;k++)
        if (team[k]==team[i] && role[k]==role[i] && !mainBoss[k] && !minion[k] && NativeBot(k)) rank++;
    int profile=Loadout(role[i],rank,rotation);
    sense[i].profile=profile;
    if (!profile) return;
    bool first=profile==1,ok;
    switch (role[i])
    {
        case TFClass_Soldier:
        {
            if (first)
            {
                ok=StandardSet(i,2,416,"tf_weapon_shovel");
                if (cvBoots.BoolValue && !StandardSet(i,1,133,"tf_wearable")) sense[i].skipped++;
            }
            else if (profile==4) ok=StandardSet(i,0,127,"tf_weapon_rocketlauncher_directhit");
            else ok=StandardSet(i,0,profile==3 ? 414 : 228,"tf_weapon_rocketlauncher");
        }
        case TFClass_DemoMan:
        {
            if ((profile==3 || profile==4) && cvShield && cvShield.BoolValue)
            {
                int blade=GetPlayerWeaponSlot(i,2);
                if (Entity(blade) && StockFor(2,Prop(blade,"m_iItemDefinitionIndex",-1)) &&
                    StandardSet(i,1,profile==3 ? 131 : 406,"tf_wearable_demoshield"))
                    ok=StandardSet(i,2,profile==3 ? 132 : 327,"tf_weapon_sword");
            }
            else if (profile==5) ok=StandardSet(i,1,1150,"tf_weapon_pipebomblauncher");
            else ok=StandardSet(i,0,first ? 1151 : 308,"tf_weapon_grenadelauncher");
        }
        case TFClass_Heavy:
        {
            static const int ids[]={0,424,41,312,811};
            ok=StandardSet(i,0,ids[profile],"tf_weapon_minigun");
        }
        case TFClass_Engineer:
        {
            if (profile==2) ok=StandardSet(i,0,141,"tf_weapon_sentry_revenge");
            else ok=StandardSet(i,2,first ? 329 : 155,"tf_weapon_wrench");
        }
        case TFClass_Pyro:
        {
            if (profile>=3) ok=StandardSet(i,1,profile==3 ? 39 : 351,"tf_weapon_flaregun");
            else ok=StandardSet(i,0,first ? 215 : 40,"tf_weapon_flamethrower");
        }
        case TFClass_Scout:
        {
            if (profile==3) ok=StandardSet(i,0,772,"tf_weapon_pep_brawler_blaster");
            else if (profile==2) ok=StandardSet(i,0,448,"tf_weapon_soda_popper");
            else ok=StandardSet(i,0,first ? 45 : 1103,"tf_weapon_scattergun");
        }
        case TFClass_Sniper:
        {
            if (profile==2) ok=StandardSet(i,0,402,"tf_weapon_sniperrifle_decap");
            else ok=StandardSet(i,0,first ? 230 : 526,"tf_weapon_sniperrifle");
        }
        case TFClass_Medic: ok=StandardSet(i,2,first ? 37 : (profile==2 ? 304 : 413),"tf_weapon_bonesaw");
    }
    if (!ok) sense[i].skipped++;
    sense[i].equipAt=0.0;
}

// ---- Collision and map geometry ------------------------------------------
public bool NoPlayers(int entity, int mask, any ignore)
{
    if (entity==ignore || (entity>=1 && entity<=MaxClients)) return false;
    if (entity>MaxClients && entity<sizeof(markerIndex) && markerIndex[entity])
    {
        markerFilters++;
        return false;
    }
    return true;
}
bool Sight(const float a[3], const float z[3], int ignore = -1)
{
    nTraces++;
    TR_TraceRayFilter(a,z,MASK_SHOT,RayType_EndPoint,NoPlayers,ignore);
    return !TR_DidHit() || TR_GetFraction() > 0.992;
}
bool Visible(int i, int j)
{
    if (Sight(eye[i],eye[j])) return true;
    float torso[3];
    torso=eye[j];
    torso[2]-=24.0;
    return Sight(eye[i],torso);

}
float Clearance(const float a[3], const float z[3], float lift = 18.0, float top = 81.0, int ignore = -1)
{
    float lo[3] = {-22.0,-22.0,0.0}, hi[3] = {22.0,22.0,0.0};
    lo[2] = lift;
    hi[2] = top;
    nTraces++;
    TR_TraceHullFilter(a,z,lo,hi,MASK_PLAYERSOLID,NoPlayers,ignore);
    return TR_StartSolid() ? 0.0 : TR_GetFraction();
}
bool Floor(const float p[3],float out[3],float fall=88.0)
{
    return RawGround(p,out,fall) && !Harm(out);
}
bool RawGround(const float p[3], float out[3], float fall = 88.0, int ignore = -1)
{
    float a[3], z[3], norm[3];
    a = p;
    z = p;
    a[2] += 38.0;
    z[2] -= fall;
    nTraces++;
    TR_TraceRayFilter(a,z,MASK_PLAYERSOLID,RayType_EndPoint,NoPlayers,ignore);
    if (!TR_DidHit() || TR_StartSolid()) return false;
    TR_GetPlaneNormal(INVALID_HANDLE,norm);
    TR_GetEndPosition(out);
    return norm[2] >= 0.66;
}
bool LineWalk(const float a[3], const float z[3], float limit = 580.0)
{
    float len = D2(a,z);
    if (len > limit || FloatAbs(a[2]-z[2]) > 65.0 || Clearance(a,z) < 0.99) return false;
    float p[3], q[3], last = a[2];
    int count = RoundToCeil(len / 52.0);
    if (count < 1) count = 1;
    for (int t=1; t<=count; t++)
    {
        for (int k; k<3; k++) p[k] = a[k] + (z[k]-a[k])*float(t)/float(count);
        if (!Floor(p,q,56.0) || FloatAbs(last-q[2]) > 42.0) return false;
        last = q[2];
    }
    return true;
}
bool Box(int e, float lo[3], float hi[3])
{
    if (!HasEntProp(e,Prop_Send,"m_vecMins") || !HasEntProp(e,Prop_Send,"m_vecMaxs")) return false;
    float p[3];
    if (HasEntProp(e,Prop_Data,"m_vecAbsOrigin")) GetEntPropVector(e,Prop_Data,"m_vecAbsOrigin",p);
    else if (HasEntProp(e,Prop_Send,"m_vecOrigin")) GetEntPropVector(e,Prop_Send,"m_vecOrigin",p);
    else return false;
    GetEntPropVector(e,Prop_Send,"m_vecMins",lo);
    GetEntPropVector(e,Prop_Send,"m_vecMaxs",hi);
    AddVectors(lo,p,lo);
    AddVectors(hi,p,hi);
    return true;
}
void ReadBuildZones()
{
    readZonesAt=now+3.0;
    spawnZones=noBuild=0;
    static const char classes[][]={"func_nobuild","func_respawnroom"};
    for (int k;k<sizeof(classes);k++)
    {
        int e=-1;
        while (noBuild<MAX_PADS && (e=FindEntityByClassname(e,classes[k]))!=-1)
        {
            if ((HasEntProp(e,Prop_Data,"m_bDisabled") && GetEntProp(e,Prop_Data,"m_bDisabled")) || Prop(e,"m_bDisabled")) continue;
            if (!Box(e,forbidLo[noBuild],forbidHi[noBuild])) continue;
            if (k) spawnZones++;
            noBuild++;
        }
    }
}
void ReadTriggers()
{
    harms=nPads=0;
    ScanMotion();
    Geometry();
    ReadBuildZones();
    int e;
    static const char types[][] = {"trigger_push","trigger_catapult","trigger_teleport"};
    for (int t; t<sizeof(types); t++)
    {
        e = -1;
        while (nPads < MAX_PADS && (e=FindEntityByClassname(e,types[t])) != -1)
        {
            float lo[3], hi[3], p[3];
            if (!Box(e,lo,hi) || hi[0]-lo[0]>520.0 || hi[1]-lo[1]>520.0) continue;
            AddVectors(lo,hi,p);
            ScaleVector(p,0.5);
            p[2] = lo[2]+5.0;
            // A weak sideways current and a huge downward wind are not jump pads.
            float force=HasEntProp(e,Prop_Data,"m_flSpeed") ? GetEntPropFloat(e,Prop_Data,"m_flSpeed") : 0.0;
            if (t==0 && force>0.0 && force<110.0) continue;
            // Some launchers are enabled only for a few tenths of a second.
            if (Floor(p,pad[nPads],112.0) || (creviceMap && t==0 && p[2]<-950.0 && !Harm(p) && (force>5000.0 || !force)))

            {
                if (creviceMap && t==0 && p[2]<-950.0) pad[nPads]=p;
                pushPower[nPads]=force;
                liftRadius[nPads]=Clamp(30.0+D2(lo,hi)*0.5,48.0,226.0);
                wantsLift[nPads]=(t!=2);
                nPads++;
            }
        }
    }
}
public void OnEntityCreated(int entity, const char[] name)
{
    if (entity>MaxClients && entity<sizeof(markerIndex)) markerIndex[entity]=StrEqual(name,"entity_revive_marker");
    if (mapLive && entity > MaxClients) HookTransit(entity,name);
    if (StrEqual(name,"entity_revive_marker")) nextEntities=0.0;
    if (running && cvTrap && cvTrap.BoolValue && entity>MaxClients && StrEqual(name,"tf_projectile_pipe_remote"))
        RequestFrame(RegisterSticky,EntIndexToEntRef(entity));
}
public void OnEntityDestroyed(int entity)
{
    if (entity>MaxClients && entity<sizeof(markerIndex)) markerIndex[entity]=false;
}
void HookTransit(int entity, const char[] name)
{
    if (StrEqual(name,"trigger_push") || StrEqual(name,"trigger_catapult")
        || StrEqual(name,"trigger_teleport") || StrEqual(name,"trigger_multiple"))
    {
        SDKUnhook(entity,SDKHook_StartTouch,Touch);
        SDKHookEx(entity,SDKHook_StartTouch,Touch);
    }
}
public Action Touch(int ent, int i)
{
    if (running && i > 0 && i <= MaxClients && alive[i] && IsClientInGame(i) && IsPlayerAlive(i) && cvPads.BoolValue && groundedAt[i] > GetGameTime()-0.55)
    {
        char name[32];
        GetEntityClassname(ent,name,sizeof(name));
        if (inFlight[i] || (launchNode[i] && StrEqual(name,"trigger_multiple"))) return Plugin_Continue;
        if (StrEqual(name,"trigger_push"))
        {
            float lo[3],hi[3];
            if (Box(ent,lo,hi) && (hi[0]-lo[0]>620.0 || hi[1]-lo[1]>620.0)) return Plugin_Continue;
            if (HasEntProp(ent,Prop_Data,"m_flSpeed"))
            {
                float force=GetEntPropFloat(ent,Prop_Data,"m_flSpeed");
                if (force>0.0 && force<110.0) return Plugin_Continue;
            }
        }
        teleportTouch[i]=StrEqual(name,"trigger_teleport");
        pushed[i]=false;
        float start[3];
        GetClientAbsOrigin(i,start);
        if (D(start,lastGround[i]) > 210.0 || !grounded[i]) start = lastGround[i];
        launchNode[i] = TrailNode(start,true);
        launchTime[i] = GetGameTime();
    }
    return Plugin_Continue;
}

// ---- TF2 NAV 16, subversions 1 and 2 --------------------------------------
void ClearGraph()
{
    floodFrom=0;
    atlasIndex=atlasAdded=0;
    nodes = edges = fileNodes = padsLearned = growDir = 0;
    growNode=1;
    for (int i; i<HASH_N; i++) buckets[i] = 0;
    for (int i=1; i<=MaxClients; i++)
    {
        pathGoal[i] = remain[i] = navEdge[i] = lastNode[i] = launchNode[i] = 0;
        inFlight[i]=false;
        padDest[i]=0;
        padEnd[i]=toPad[i]=liftUntil[i]=0.0;
        shop[i].padUntil=shop[i].detourUntil=shop[i].exitBy=shop[i].rejectUntil=0.0;
        shop[i].rejectEdge=0;
        pathOK[i] = false;
        nextPlan[i] = 0.0;
    }
}
int Hash(int x, int y) { return (x*73856093 ^ y*19349663) & (HASH_N-1); }
int Node(const float p[3])
{
    if (nodes >= MAX_NODES) return 0;
    int n = ++nodes;
    centre[n] = p;
    int h = Hash(RoundToFloor(p[0]/384.0),RoundToFloor(p[1]/384.0));
    chained[n] = buckets[h];
    buckets[h] = n;
    head[n] = flags[n] = tfFlags[n] = 0;
    avoidNode[n]=0.0;
    halfX[n] = halfY[n] = visited[n] = 0.0;
    return n;
}
int Add(int a, int z, int kind = WALK, bool raw = false)
{
    if (!a || !z || edges >= MAX_EDGES || (!raw && a==z)) return 0;
    if (!raw)
        for (int old=head[a]; old; old=linkNext[old])
            if (linkTo[old]==z && edgeKind[old]==kind) return 0;
    int e = ++edges;
    linkNext[e] = head[a];
    head[a] = e;
    linkTo[e] = z;
    fromNode[e] = a;
    edgeKind[e] = kind;
    linkBlock[e] = 0.0;
    if (!raw) cost[e] = kind == TRANSIT ? 205.0 : MaxF(1.0,D(centre[a],centre[z]));
    return e;
}
bool ParseTF(File f, StringMap ids)
{
    int sig, version, sub, places, n;
    if (!f.ReadInt32(sig) || sig != 0xFEEDFACE || !f.ReadInt32(version) || version != 16
        || !f.ReadInt32(sub) || (sub != 2 && sub != 1) || !f.Seek(5,SEEK_CUR) || !f.ReadUint16(places) || places>4096) return false;
    for (int i; i<places; i++)
        if (!f.ReadUint16(n) || n>1024 || !f.Seek(n,SEEK_CUR)) return false;
    if (!f.Seek(1,SEEK_CUR) || !f.ReadInt32(fileNodes) || fileNodes<1 || fileNodes>MAX_NODES-512) return false;
    char key[16];
    for (int i=1; i<=fileNodes; i++)
    {
        int id, attr, value;
        float corner[8], p[3];
        if (!f.ReadInt32(id) || id<1 || !f.ReadInt32(attr)) return false;
        IntToString(id,key,sizeof(key));
        if (!ids.SetValue(key,i,false)) return false;
        for (int k; k<8; k++)
        {
            if (!f.ReadInt32(value)) return false;
            corner[k] = view_as<float>(value);
            if (!(FloatAbs(corner[k])<65536.0)) return false;
        }
        p[0] = (corner[0]+corner[3])*0.5;
        p[1] = (corner[1]+corner[4])*0.5;
        p[2] = (corner[2]+corner[5]+corner[6]+corner[7])*0.25;
        if (!Node(p)) return false;
        surfaceZ[i][0]=corner[2];
        surfaceZ[i][1]=corner[6];
        surfaceZ[i][2]=corner[7];
        surfaceZ[i][3]=corner[5];
        halfX[i] = FloatAbs(corner[0]-p[0]);
        halfY[i] = FloatAbs(corner[1]-p[1]);
        flags[i] = attr;
        for (int dir; dir<4; dir++)
        {
            if (!f.ReadInt32(n) || n<0 || n>2048) return false;
            for (int k; k<n; k++)
                if (!f.ReadInt32(value) || !Add(i,value,WALK,true)) return false;
        }
        // Hiding spots, encounters and place directory index.
        if (!f.ReadUint8(n) || !f.Seek(n*17,SEEK_CUR) || !f.ReadInt32(n) || n<0 || n>8192) return false;
        for (int k; k<n; k++)
            if (!f.Seek(10,SEEK_CUR) || !f.ReadUint8(value) || !f.Seek(value*5,SEEK_CUR)) return false;
        if (!f.Seek(2,SEEK_CUR)) return false;
        for (int k; k<2; k++)
            if (!f.ReadInt32(n) || n<0 || n>4096 || !f.Seek(n*4,SEEK_CUR)) return false;
        // Earliest occupy times, light, visibility, inherited visibility, TF flags.
        if (!f.Seek(24,SEEK_CUR) || !f.ReadInt32(n) || n<0 || n>fileNodes || !f.Seek(5*n,SEEK_CUR) || !f.ReadInt32(value)) return false;
        if (sub==2 && !f.ReadInt32(tfFlags[i])) return false;
    }
    for (int i=1; i<=fileNodes; i++)
    {
        for (int e=head[i]; e; e=linkNext[e])
        {
            IntToString(linkTo[e],key,sizeof(key));
            int z;
            if (!ids.GetValue(key,z) || z<1 || z>fileNodes) return false;
            linkTo[e]=z;
            cost[e]=MaxF(D(centre[i],centre[z]),1.0);
            if (centre[i][2]-centre[z][2]>82.0) edgeKind[e]=DROP;
        }
    }
    return true;
}
void LoadGraph()
{
    ClearGraph();
    ReadTriggers();
    char map[PLATFORM_MAX_PATH], name[PLATFORM_MAX_PATH];
    GetCurrentMap(map,sizeof(map));
    FormatEx(name,sizeof(name),"maps/%s.nav",map);
    File f;
    bool alternate;
    if (cvNav.BoolValue)
    {
        f=OpenFile(name,"rb",true);
        if (!f) f=OpenFile(name,"rb");
        if (!f && cvNavAlias.BoolValue && StrEqual(map,"vsh_2fortdesk_ff2",false))
        {
            f=OpenFile("maps/vsh_2fortdesk_v8.nav","rb",true);
            alternate=f!=null;
        }
    }
    if (f)
    {
        StringMap ids = new StringMap();
        bool ok = ParseTF(f,ids);
        delete ids;
        delete f;
        if (ok) FormatEx(navState,sizeof(navState),"TF2 NAV v16 (%d areas)%s",fileNodes,alternate ? " [alias 2fortdesk_v8]" : "");
        else
        {
            ClearGraph();
            strcopy(navState,sizeof(navState),"NAV incompatible or incomplete, local graph");
        }
    }
    else strcopy(navState,sizeof(navState),"No NAV loaded, local graph");
    growNode=fileNodes+1;
    if (cvLearn.BoolValue || cvPads.BoolValue)
        for (int k; k<nPads; k++) TrailNode(pad[k],true);
    LogMessage("[Brain] %s | %s | pads=%d hazards=%d",map,navState,nPads,harms);
}
int Nearest(const float p[3], float range, bool exact = false)
{
    int x = RoundToFloor(p[0]/384.0), y = RoundToFloor(p[1]/384.0), best;
    float score = range*range;
    for (int a=x-1; a<=x+1; a++)
    {
        for (int z=y-1; z<=y+1; z++)
        {
            for (int n=buckets[Hash(a,z)]; n; n=chained[n])
            {
                float dz = FloatAbs((exact ? centre[n][2] : SurfaceAt(n,p))-p[2]);
                if (dz>98.0) continue;
                float dx=FloatAbs(p[0]-centre[n][0]), dy=FloatAbs(p[1]-centre[n][1]);
                if (!exact)
                {
                    dx=MaxF(dx-halfX[n],0.0);
                    dy=MaxF(dy-halfY[n],0.0);
                }
                float s=dx*dx+dy*dy+dz*dz*2.25;
                if (s < score)
                {
                    best=n;
                    score=s;
                }
            }
        }
    }
    return best;
}
int TrailNode(const float p[3], bool tight = false)
{
    int n=Nearest(p,tight ? 36.0 : 100.0,true);
    if (n || nodes>=MAX_NODES || Harm(p)) return n;
    if (fileNodes && !tight)
    {
        n=Nearest(p,56.0);
        if (n) return n;
    }
    n=Node(p);
    if (!n) return 0;
    int probes;
    int x=RoundToFloor(p[0]/384.0), y=RoundToFloor(p[1]/384.0), count;
    for (int a=x-1; a<=x+1 && count<6; a++)
        for (int z=y-1; z<=y+1 && count<6; z++)
            for (int m=buckets[Hash(a,z)]; m && count<6; m=chained[m])
            {
                if (m==n || D(p,centre[m])>270.0) continue;
                if (probes>=18 || (probes>=3 && OutOfTime())) return n;
                probes++;
                if (!LineWalk(p,centre[m])) continue;
                Add(n,m);
                Add(m,n);
                count++;
            }
    return n;
}
void Observe(int i)
{
    if (launchNode[i])
    {
        float dt=now-launchTime[i];
        if (dt>7.0 || (!inFlight[i] && dt>0.85))
        {
            inFlight[i]=false;
            launchNode[i]=0;
        }
        else if (!grounded[i] && (speed[i][2]>405.0 || GetVectorLength(speed[i])>640.0))
        {
            if (!inFlight[i]) { pushed[i]=true; inFlight[i]=true; }
        }
    }
    if (!grounded[i]) return;
    lastGround[i]=pos[i];
    groundedAt[i]=now;
    if (launchNode[i] && (pushed[i] || teleportTouch[i]) && now-launchTime[i]>0.06)
    {
        if (D(centre[launchNode[i]],pos[i])>235.0 && (!teleportTouch[i] || now-launchTime[i]<0.75) && !Harm(pos[i]))
        {
            int dst=TrailNode(pos[i],true);
            if (dst && Add(launchNode[i],dst,TRANSIT))
            {
                padsLearned++;
                if (g_CvarDebug.BoolValue) LogMessage("[Brain] transit %d -> %d (%.0f HU)",launchNode[i],dst,D(centre[launchNode[i]],pos[i]));
            }
            lastNode[i]=dst;
            nextPlan[i]=0.0;
        }
        if (pushed[i] || now-launchTime[i]>0.30)
        {
            launchNode[i]=0;
            inFlight[i]=false;
            padEnd[i]=toPad[i]=liftUntil[i]=0.0;
        }
    }
    if (!cvLearn.BoolValue || lastProbe[i]>now) return;
    if (deadline>0.0 && (nTraces>=180 || OutOfTime()))
    {
        observations++;
        return;
    }
    lastProbe[i]=now+0.32;
    int old=lastNode[i];
    int n=TrailNode(pos[i]);
    if (!n) return;
    visited[n]=now;
    if (old && old!=n && (old>fileNodes || n>fileNodes) && D(centre[old],centre[n])<275.0 && LineWalk(centre[old],centre[n]))
    {
        Add(old,n);
        Add(n,old);
    }
    lastNode[i]=n;
}


// Without a nav file, expand the walked graph outwards. On mapped levels
// restrict probing to gaps. Only game traces can add walkable connections.
void Grow()
{
    if (nodes<=fileNodes || nodes>=fileNodes+MAX_GROWTH || nodes>=MAX_NODES-32) return;
    int budget=nTraces+(fileNodes ? 22 : 84);
    int attempts=fileNodes ? 4 : 16;
    while (growNode<=nodes && attempts-- > 0 && nTraces<budget && !OutOfTime())
    {
        int src=growNode;
        int dir=growDir;
        if (++growDir>=8) { growNode++; growDir=0; }
        float p[3], floorPos[3];
        Offset(centre[src],float(dir)*0.78539816,dir%2 ? 192.0 : 138.0,p);
        if (!Floor(p,floorPos,68.0) || FloatAbs(floorPos[2]-p[2])>45.0 || !LineWalk(centre[src],floorPos)) continue;
        int next=Nearest(floorPos,86.0);
        if (next)
        {
            if (next!=src && LineWalk(centre[src],centre[next],285.0))
            {
                Add(src,next);
                Add(next,src);
            }
            continue;
        }
        next=TrailNode(floorPos);
        if (next && D(centre[next],floorPos)<1.0)
        {
            Add(src,next);
            Add(next,src);
        }
    }
}


// ---- Measured risk, moving brushes and braking ----------------------------
bool InVolume(const float p[3],const float lo[3],const float hi[3],float padXY)
{
    return p[0]>=lo[0]-padXY && p[0]<=hi[0]+padXY && p[1]>=lo[1]-padXY && p[1]<=hi[1]+padXY
        && p[2]+79.0>=lo[2] && p[2]<hi[2]-0.5;
}
bool Swept(const float p[3])
{
    for (int h; h<sweeps; h++) if (InVolume(p,sweptLo[h],sweptHi[h],27.0)) return true;
    return false;
}
bool Harm(const float p[3])
{
    for (int h; h<harms; h++) if (InVolume(p,badMin[h],badMax[h],21.0)) return true;
    for (int s; s<scarCount; s++)
        if (scarUntil[s]>now && FloatAbs(p[2]-scarPoint[s][2])<60.0 && D2(p,scarPoint[s])<75.0) return true;
    return Swept(p);
}
void MarkRisk(const float p[3],float until)
{
    int idx=-1;
    for (int s; s<scarCount; s++)
        if (D(p,scarPoint[s])<52.0) { idx=s; break; }
    if (idx<0)
    {
        idx=scarSlot;
        scarSlot=(scarSlot+1)%MAX_SCARS;
        if (scarCount<MAX_SCARS) scarCount++;
        scarUntil[idx]=0.0;
    }
    scarPoint[idx]=p;
    scarUntil[idx]=MaxF(until,scarUntil[idx]);
    int n=Nearest(p,110.0,true);
    if (n) avoidNode[n]=MaxF(avoidNode[n],scarUntil[idx]);
}
public void WorldHit(int i,int attacker,int inflictor,float damage,int type)
{
    if (!running || !b[i].controlled || damage<1.0 || !IsClientInGame(i) || (attacker>0 && attacker<=MaxClients && attacker!=i)) return;
    bool fall=(type & DMG_FALL)!=0, crush=(type & DMG_CRUSH)!=0;
    if (!fall && attacker==i) return;
    if (!fall && !crush)
    {
        if (!Entity(inflictor)) return;
        char cls[48];
        GetEntityClassname(inflictor,cls,sizeof(cls));
        if (StrContains(cls,"trigger_hurt")!=0 && StrContains(cls,"func_")!=0) return;
    }
    float p[3], t=GetGameTime();
    GetClientAbsOrigin(i,p);
    MarkRisk(p,t+(crush ? 4.0 : (damage>=75.0 ? 100.0 : 30.0)));
    if (navEdge[i]>0) linkBlock[navEdge[i]]=t+(crush ? 5.0 : 26.0);
    nextPlan[i]=0.0;
    if (g_CvarDebug.BoolValue) Record("map-hit uid=%d dmg=%.0f type=%d at %.0f %.0f %.0f",GetClientUserId(i),damage,type,p[0],p[1],p[2]);
}
void ScanMotion()
{
    hazardCount=moversN=0;
    int e=-1;
    while (hazardCount<MAX_PADS && (e=FindEntityByClassname(e,"trigger_hurt"))!=-1) hazards[hazardCount++]=EntIndexToEntRef(e);
    static const char types[][]={"func_tracktrain","func_tanktrain","func_movelinear","func_train","func_door","func_door_rotating","func_physbox","func_physbox_multiplayer","func_rotating","prop_physics","prop_dynamic","prop_dynamic_override"};
    for (int t; t<sizeof(types) && moversN<MAX_MOTION; t++)
    {
        e=-1;
        while (moversN<MAX_MOTION && (e=FindEntityByClassname(e,types[t]))!=-1)
        {
            if (t>=9 && !Prop(e,"m_nSolidType")) continue;
            int ref=EntIndexToEntRef(e);
            if (movers[moversN]!=ref) sampled[moversN]=false;
            movers[moversN++]=ref;
        }
    }
    refreshGeom=now+5.0;
}
void SweepBounds(float lo[3],float hi[3],const float delta[3],float ahead)
{
    for (int k; k<3; k++)
    {
        float extent=Clamp(delta[k]*ahead,-250.0,250.0);
        lo[k]+=MinF(0.0,extent);
        hi[k]+=MaxF(0.0,extent);
    }
}
void Geometry()
{
    if (now>=refreshGeom) ScanMotion();
    harms=sweeps=0;
    for (int h; h<hazardCount; h++)
    {
        int e=EntRefToEntIndex(hazards[h]);
        if (!Entity(e) || (HasEntProp(e,Prop_Data,"m_bDisabled") && GetEntProp(e,Prop_Data,"m_bDisabled"))) continue;
        if (!Box(e,badMin[harms],badMax[harms])) continue;
        if (HasEntProp(e,Prop_Data,"m_vecAbsVelocity"))
        {
            float v[3];
            GetEntPropVector(e,Prop_Data,"m_vecAbsVelocity",v);
            SweepBounds(badMin[harms],badMax[harms],v,0.24);
        }
        harms++;
    }
    float step=now-lastSweep;
    lastSweep=now;
    if (!cvMoving.BoolValue) return;
    for (int k; k<moversN; k++)
    {
        int e=EntRefToEntIndex(movers[k]);
        float lo[3],hi[3],p[3],delta[3];
        if (!Entity(e) || !Box(e,lo,hi)) continue;
        AddVectors(lo,hi,p);
        ScaleVector(p,0.5);
        SubtractVectors(p,oldOrigin[k],delta);
        oldOrigin[k]=p;
        if (!sampled[k] || step<=0.01 || step>0.55) { sampled[k]=true; continue; }
        float d=GetVectorLength(delta);
        if (d<1.5 || d>540.0 || hi[0]-lo[0]>1800.0 || hi[1]-lo[1]>1800.0) continue;
        SweepBounds(lo,hi,delta,0.30/step);
        sweptLo[sweeps]=lo;
        sweptHi[sweeps]=hi;
        sweeps++;
    }
}
bool Footing(const float start[3],const float end[3],float depth)
{
    float mid[3],q[3];
    AddVectors(start,end,mid);
    ScaleVector(mid,0.5);
    if (!Floor(mid,q,depth) || !Floor(end,q,depth)) return false;
    return true;
}
bool EvadeVolume(int i)
{
    if (!Harm(pos[i])) return false;
    float best=-NEVER,angle;
    for (int k; k<10; k++)
    {
        float a=float(k)*0.628319,p[3],q[3];
        Offset(pos[i],a,128.0,p);
        if (!Floor(p,q,66.0) || Clearance(pos[i],q)<0.96) continue;
        float mid[3],at[3];
        Offset(pos[i],a,61.0,mid);
        if (!RawGround(mid,at,60.0)) continue;
        float score=0.0;
        if (b[i].target>0) score=D(q,pos[b[i].target]);
        if (score>best) { best=score; angle=a; }
    }
    if (best==-NEVER) return false;
    Drive(i,angle);
    Label(i,"escape-hazard");
    return true;
}
void Brake(int i)
{
    if (!b[i].controlled || GetEntityMoveType(i)!=MOVETYPE_WALK) return;
    if (WorkshopBot(i) && ((shop[i].exitBy>now && !Harm(pos[i])) || FinalApproach(i))) return;
    if (act[i].stepAway>now && b[i].dropUntil>now && !Harm(pos[i])) return;
    if (mainBoss[i] && (b[i].dropUntil>now || (!grounded[i] && tac[i].flightGuide>now))) return;
    if (mainBoss[i] && cap[i].charging==1 && tac[i].runway && cap[i].release<=now && tac[i].lastCheck>0.0
        && Along(speed[i],tac[i].runAngle)>=cvRun.FloatValue && !Harm(pos[i])) return;
    if (!Harm(pos[i]) && GuideVault(i)) return;
    if (!grounded[i])
    {
        if (inFlight[i] || !b[i].secured || now-b[i].secured>1.45 || speed[i][2]>65.0 || (mainBoss[i] && cap[i].charging)) return;
        float next[3],q[3];
        next=pos[i];
        for (int k; k<2; k++) next[k]+=speed[i][k]*0.21;
        if (!Floor(next,q,Clamp(170.0-speed[i][2]*0.25,170.0,340.0)) && D2(pos[i],b[i].retreatPoint)<430.0)
        {
            Drive(i,Yaw(pos[i],b[i].retreatPoint));
            Label(i,"recover-air");
        }
        return;
    }
    if (EvadeVolume(i)) { b[i].jumpEnd=0.0; return; }
    float magnitude=SquareRoot(speed[i][0]*speed[i][0]+speed[i][1]*speed[i][1]);
    float intent=D2(NULL_VECTOR,b[i].move);
    float depth=role[i]==TFClass_Medic && !mainBoss[i] ? 62.0 : 82.0;
    if (navEdge[i] && edgeKind[navEdge[i]]==DROP && role[i]!=TFClass_Medic) depth=cvDrop.FloatValue;
    float v[3],p[3],q[3];
    for (int k; k<2; k++) v[k]=speed[i][k]*0.13+(b[i].walk ? b[i].move[k]*0.082 : 0.0);
    float len=GetVectorLength(v);
    bool risk;
    if (len>6.0)
    {
        ScaleVector(v,Clamp(len+17.0,32.0,135.0)/len);
        AddVectors(pos[i],v,p);
        risk=!Footing(pos[i],p,depth) && !BaseFloor(i,pos[i],p,depth,now) && !RampBrake(i,pos[i],p);
    }
    if (!risk && magnitude>115.0)
    {
        Offset(pos[i],ArcTangent2(speed[i][1],speed[i][0]),MinF(132.0,20.0+magnitude*0.18),p);
        risk=!Floor(p,q,depth) && !BaseFloor(i,pos[i],p,depth,now) && !RampBrake(i,pos[i],p);
    }
    if (!risk && b[i].jumpEnd>now && intent>50.0)
    {
        Offset(pos[i],ArcTangent2(b[i].move[1],b[i].move[0]),Clamp(magnitude*0.53,135.0,235.0),p);
        if (!Footing(pos[i],p,depth+32.0)) b[i].jumpEnd=0.0;
    }
    if (!risk)
    {
        if (b[i].edgeUntil<=now && !Harm(pos[i]) && Floor(pos[i],q,36.0))
        {
            b[i].retreatPoint=pos[i];
            b[i].secured=now;
        }
        return;
    }
    b[i].jumpEnd=0.0;
    b[i].avoidYaw=Yaw(pos[i],p);
    RegisterEdge(i,b[i].avoidYaw,now);
    if (b[i].sideUntil<=now) b[i].side=b[i].stride;
    b[i].sideUntil=now+0.76;
    b[i].edgeUntil=now+0.44;
    b[i].blocked=now+0.52;
    b[i].edgeStops++;
    if (navEdge[i] && edgeKind[navEdge[i]]!=TRANSIT)
    {
        linkBlock[navEdge[i]]=now+2.7;
        nextPlan[i]=0.0;
        navEdge[i]=remain[i]=0;
    }
    float angle=magnitude>90.0 ? ArcTangent2(-speed[i][1],-speed[i][0]) : Yaw(p,pos[i]);
    Offset(pos[i],angle,65.0,p);
    if (Footing(pos[i],p,depth) && Clearance(pos[i],p)>0.92) Drive(i,angle,0.67);
    else Stop(i);
    Label(i,"brake-edge");
}

// Between timer decisions, probe the actual position of a running bot.
// Never continue to push across a newly exposed ledge until the next plan.
void CheckLedge(int i,float t,int &mask)
{
    b[i].checkLedge=t+0.052;
    if (trek[i].stairBy>t || (trek[i].lift && trek[i].plate>0.0) || (act[i].stepAway>t && b[i].dropUntil>t) || tac[i].vaultUntil>t || (mainBoss[i] && b[i].dropUntil>t) || !(GetEntityFlags(i)&FL_ONGROUND)) return;
    float origin[3],motion[3],ahead[3],ground[3];
    GetClientAbsOrigin(i,origin);
    GetEntPropVector(i,Prop_Data,"m_vecAbsVelocity",motion);
    float magnitude=D2(motion,NULL_VECTOR);
    if (magnitude<115.0 || Harm(origin)) return;
    if (shop[i].exitBy>t && WorkshopBot(i) && magnitude<365.0 && !Harm(shop[i].landing)
        && D2(origin,shop[i].lip)<405.0 && Cosine(Yaw(NULL_VECTOR,motion)-Yaw(origin,shop[i].landing))>0.92) return;
    float depth=role[i]==TFClass_Medic && !mainBoss[i] ? 62.0 : 82.0;
    if (navEdge[i] && edgeKind[navEdge[i]]==DROP && role[i]!=TFClass_Medic) depth=cvDrop.FloatValue;
    float direction=ArcTangent2(motion[1],motion[0]);
    // Probe only to the intended stop at the wrench position. The ray
    // beyond it could start inside the sentry and read as a missing floor.
    if (shop[i].approachTime>t && WorkshopBot(i) && magnitude<217.0 && b[i].service)
    {
        float target[3];
        if (ObjPos(b[i].service,target) && D(origin,target)<96.0 && Cosine(direction-Yaw(origin,target))>0.85)
        {
            Offset(origin,direction,Clamp(D2(origin,target)-43.0,5.0,30.0),ahead);
            if (LiftOnLine(origin,ahead)<0 && Footing(origin,ahead,24.0) && Clearance(origin,ahead,5.0)>0.99) return;
        }
    }
    Offset(origin,direction,Clamp(16.0+magnitude*0.16,38.0,122.0),ahead);
    if (Floor(ahead,ground,depth) || BaseFloor(i,origin,ahead,depth,t) || RampBrake(i,origin,ahead)) return;
    mask&=~IN_JUMP;
    b[i].jumpEnd=0.0;
    b[i].pulseStops++;
    b[i].avoidYaw=direction;
    RegisterEdge(i,direction,t);
    b[i].edgeUntil=t+0.44;
    if (b[i].sideUntil<=t) b[i].side=b[i].stride;
    b[i].sideUntil=t+0.76;
    b[i].blocked=t+0.52;
    if (GetVectorDotProduct(motion,b[i].move)>=0.0) b[i].move=NULL_VECTOR;
    nextPlan[i]=0.0;
    if (navEdge[i] && edgeKind[navEdge[i]]!=TRANSIT)
    {
        linkBlock[navEdge[i]]=t+2.0;
        remain[i]=navEdge[i]=0;
    }
    Label(i,"ledge-stop");
}

// Only the main boss may take this high drop to an enemy.
// Require a broad, traced landing at the enemy's level, not just empty space.
bool LandingBand(float startZ,float targetZ,float landingZ)
{
    return startZ-targetZ>450.0 && startZ-landingZ>270.0 && FloatAbs(landingZ-targetZ)<185.0;
}
bool Descent(int i,int j)
{
    if (!mainBoss[i] || inFlight[i] || cap[i].charging || invuln[j] || hp[i]<225) return false;
    if (now<b[i].dropUntil && (pos[i][2]-b[i].landing[2]<70.0 || Harm(b[i].landing))) b[i].dropUntil=0.0;
    if (now>=b[i].dropUntil)
    {
        float gap=pos[i][2]-pos[j][2];
        if (!grounded[i] || gap<=95.0 || gap>2900.0 || b[i].dropProbe>now || !Visible(i,j)) return false;
        b[i].dropProbe=now+0.66;
        float yaw=Yaw(pos[i],pos[j]);
        for (int x; x<6; x++)
        {
            float angle=yaw+(x%3==0 ? 0.0 : (x%3==1 ? 0.36 : -0.36));
            float p[3],q[3],side[3],test[3];
            bool medium=gap<=450.0;
            Offset(pos[i],angle,medium ? (x<3 ? 178.0 : 267.0) : (x<3 ? 335.0 : 485.0),p);
            if (Clearance(pos[i],p)<0.99 || !Floor(p,q,gap+185.0)) continue;
            if (medium)
            {
                if (FloatAbs(q[2]-pos[j][2])>46.0 || pos[i][2]-q[2]<84.0 || D(pos[j],q)>D(pos[i],pos[j])+48.0) continue;
            }
            else if (!LandingBand(pos[i][2],pos[j][2],q[2])) continue;
            if (Clearance(p,q,4.0,78.0)<0.99) continue;
            bool wide=true;
            for (int k; k<4; k++)
            {
                Offset(q,angle+float(k)*1.570796,medium ? 72.0 : 108.0,side);
                if (!Floor(side,test,57.0) || FloatAbs(test[2]-q[2])>43.0) { wide=false; break; }
            }
            if (!wide) continue;
            b[i].landing=q;
            b[i].dropUntil=now+Clamp(SquareRoot(gap/400.0)+1.28,1.8,4.2);
            break;
        }
    }
    if (now>=b[i].dropUntil) return false;
    b[i].jumpEnd=0.0;
    navEdge[i]=remain[i]=0;
    nextPlan[i]=0.0;
    float aim[3];
    aim=b[i].landing;
    if (!grounded[i])
    {
        aim[0]-=speed[i][0]*0.24;
        aim[1]-=speed[i][1]*0.24;
    }
    Drive(i,Yaw(pos[i],aim));
    Label(i,"boss-descent");
    return true;
}

// A horizontal hull raised by one step clips an uphill plane at its
// leading edge. Reconstruct the surface in short samples, then sweep the
// body parallel to it. Never promote a line of sight to a walkable path.
float PlaneRise(const float n[3],float dx,float dy)
{
    return -(n[0]*dx+n[1]*dy)/MaxF(n[2],0.01);
}
float HullRise(const float n[3])
{
    return 22.0*(FloatAbs(n[0])+FloatAbs(n[1]))/MaxF(n[2],0.01);
}
bool SlopePath(const float a[3],const float z[3],bool exact=false)
{
    float len=D2(a,z);
    if (len<7.0 || len>335.0 || Harm(a)) return false;
    int steps=RoundToCeil(len/26.0);
    float last[3],n[3],p[3],next[3],m[3];
    if (!Floor(a,last,39.0) || FloatAbs(last[2]-a[2])>32.0) return false;
    TR_GetPlaneNormal(INVALID_HANDLE,n);
    if (n[2]<0.70) return false;
    bool slope;
    float dx=(z[0]-a[0])/float(steps),dy=(z[1]-a[1])/float(steps);
    for (int k=1;k<=steps;k++)
    {
        p[0]=a[0]+float(k)*dx;
        p[1]=a[1]+float(k)*dy;
        p[2]=last[2];
        if (!Floor(p,next,35.0)) return false;
        TR_GetPlaneNormal(INVALID_HANDLE,m);
        if (m[2]<0.70) return false;
        float h=next[2]-last[2];
        float u=PlaneRise(n,dx,dy),v=PlaneRise(m,dx,dy);
        if (h<MinF(u,v)-6.0 || h>MaxF(u,v)+6.0) return false;
        if (FloatAbs(h)>0.5 && (FloatAbs(u)>0.5 || FloatAbs(v)>0.5)) slope=true;
        // Avoid long flat searches when this was really a wall.
        if (!slope && k>=4 && !exact) return false;
        float lift=MaxF(18.0,MaxF(HullRise(n),HullRise(m))+3.0);
        if (Clearance(last,next,lift,82.0+lift-18.0)<0.991) return false;
        last=next;
        n=m;
    }
    return slope && (!exact || FloatAbs(last[2]-z[2])<22.0);
}
bool RampSteer(int i,const float goal[3],bool safe=false)
{
    if (safe && !Safe(i,pos[i],goal,g_CvarMedicDanger.FloatValue*0.68)) return false;
    if (!SlopePath(pos[i],goal)) return false;
    pilot[i].rampBy=now+0.18;
    pilot[i].rampYaw=Yaw(pos[i],goal);
    pilot[i].slopes++;
    b[i].unstuck=b[i].edgeUntil=tac[i].evadeUntil=0.0;
    if (!cap[i].charging && !inFlight[i] && tac[i].vaultUntil<=now) b[i].jumpEnd=0.0;
    Drive(i,pilot[i].rampYaw);
    return true;
}
bool RampBrake(int i,const float a[3],const float z[3])
{
    if (!SlopePath(a,z)) return false;
    pilot[i].slopeBrakes++;
    return true;
}
float SurfaceAt(int n,const float p[3])
{
    if (n>fileNodes || halfX[n]<0.01 || halfY[n]<0.01 ||
        (surfaceZ[n][0]==surfaceZ[n][1] && surfaceZ[n][0]==surfaceZ[n][2] && surfaceZ[n][0]==surfaceZ[n][3])) return centre[n][2];
    float u=Clamp(0.5+(p[0]-centre[n][0])/(2.0*halfX[n]),0.0,1.0);
    float v=Clamp(0.5+(p[1]-centre[n][1])/(2.0*halfY[n]),0.0,1.0);
    float north=surfaceZ[n][0]+u*(surfaceZ[n][1]-surfaceZ[n][0]);
    float south=surfaceZ[n][2]+u*(surfaceZ[n][3]-surfaceZ[n][2]);
    return north+v*(south-north);
}

// ---- Bounded A* and local steering ---------------------------------------
void Queue(int n)
{
    int at = heapPos[n];
    if (!at) at=++heapN;
    while (at>1 && priority[heap[at/2]]>priority[n])
    {
        heap[at]=heap[at/2];
        heapPos[heap[at]]=at;
        at/=2;
    }
    heap[at]=n;
    heapPos[n]=at;
}
int Pop()
{
    int top=heap[1], last=heap[heapN--], at=1;
    heapPos[top]=-1;
    if (!heapN) return top;
    while (at*2<=heapN)
    {
        int kid=at*2;
        if (kid<heapN && priority[heap[kid+1]]<priority[heap[kid]]) kid++;
        if (priority[heap[kid]]>=priority[last]) break;
        heap[at]=heap[kid];
        heapPos[heap[at]]=at;
        at=kid;
    }
    heap[at]=last;
    heapPos[last]=at;
    return top;
}
float SegmentDist(const float p[3], const float a[3], const float z[3])
{
    float line[3], delta[3];
    MakeVectorFromPoints(a,z,line);
    MakeVectorFromPoints(a,p,delta);
    float t=Clamp(GetVectorDotProduct(delta,line)/MaxF(GetVectorDotProduct(line,line),1.0),0.0,1.0);
    ScaleVector(line,t);
    SubtractVectors(delta,line,delta);
    return GetVectorLength(delta);
}
bool Safe(int i, const float a[3], const float z[3], float radius)
{
    for (int j=1; j<=MaxClients; j++)
    {
        if (!alive[j] || team[j]==team[i] || (!mainBoss[j] && !minion[j])
            || SegmentDist(pos[j],a,z)>=(mainBoss[j] ? radius : radius*0.55)) continue;
        if ((pos[j][2]-a[2])*(pos[j][2]-z[2])<=0.0 || FloatAbs(pos[j][2]-a[2])<96.0 || FloatAbs(pos[j][2]-z[2])<96.0) return false;
        float left[3],right[3];
        left=a;
        right=z;
        left[2]+=60.0;
        right[2]+=60.0;
        if (Sight(eye[j],left) || Sight(eye[j],right)) return false;
    }
    return !Harm(z);
}
bool OutOfTime()
{
    if (deadline<=0.0) return false;
    if (!sliceExpired && (GetEngineTime()>=deadline || nTraces-traceBase>=246)) { sliceExpired=true; overBudget++; }
    return sliceExpired;
}
bool Search(int i, int start, int goal, int danger, float radius)
{
    remain[i]=0;
    navEdge[i]=0;
    if (start<1 || goal<1 || goal>nodes || start>nodes || start==goal) return false;
    plans++;
    stamp++;
    heapN=0;
    seen[start]=stamp;
    heapPos[start]=0;
    distG[start]=priority[start]=0.0;
    Queue(start);
    int quota=2400;
    while (heapN && quota-- > 0)
    {
        if (!(quota%32) && OutOfTime()) return false;
        int a=Pop();
        expanded++;
        if (a==goal)
        {
            routeCost[i]=distG[a];
            while (a!=start)
            {
                if (remain[i]>=PATH_LEN) { remain[i]=0; return false; }
                path[i][remain[i]++]=prevEdge[a];
                a=parent[a];
            }
            return true;
        }
        for (int e=head[a]; e; e=linkNext[e])
        {
            int n=linkTo[e];
            if (i>0 && shop[i].rejectEdge==e && shop[i].rejectUntil>now) continue;
            if (i>0 && edgeKind[e]==TRANSIT && WorkshopBot(i) && shop[i].source) continue;
            if (linkBlock[e]>now || avoidNode[n]>now || (seen[n]==stamp && heapPos[n]<0)) continue;
            if (danger && (edgeKind[e]!=WALK || SegmentDist(pos[danger],centre[a],centre[n])<radius)) continue;
            if ((team[i]==2 && tfFlags[n]&0x8000) || (team[i]==3 && tfFlags[n]&0x10000)) continue;
            float alt=distG[a]+cost[e]+(CostlyEdge(i,e) ? 880.0 : 0.0);
            if (walkLimit>0.0 && edgeKind[e]==DROP)
            {
                float fall=centre[a][2]-centre[n][2];
                if (fall>walkLimit && D2(centre[a],centre[n])<fall*1.25) continue;
                alt+=MinF(fall*1.6,400.0);
            }
            if (flags[n]&0x80) alt+=350.0;
            if (flags[n]&1) alt+=35.0;
            if (seen[n]==stamp && alt>=distG[n]) continue;
            if (seen[n]!=stamp) heapPos[n]=0;
            seen[n]=stamp;
            distG[n]=alt;
            parent[n]=a;
            prevEdge[n]=e;
            priority[n]=alt+D(centre[n],centre[goal])*(padsLearned ? 0.28 : 1.0);
            Queue(n);
        }
    }
    return false;
}
bool Plan(int i, const float goal[3], int danger = 0, float maxLen = NEVER)
{
    float r = danger ? g_CvarMedicDanger.FloatValue*0.68 : 0.0;
    float d=D(pos[i],goal);
    if (d>maxLen || Harm(goal) || (danger && (!Safe(i,goal,goal,r) || !Safe(i,pos[i],pos[i],r)))) return false;
    float directLimit=danger && (!fileNodes || !remain[i]) ? 1450.0 : 640.0;
    if (d<directLimit && (!danger || Safe(i,pos[i],goal,r)) && LineWalk(pos[i],goal,directLimit))
    {
        remain[i]=navEdge[i]=pathGoal[i]=0;
        pathPoint[i]=goal;
        pathOK[i]=true;
        pathDanger[i]=danger;
        routeCost[i]=d;
        return true;
    }
    if (!nodes) return false;
    int dst=Nearest(goal,320.0);
    if (!dst) return false;
    bool reuse=(pathGoal[i]==dst && pathDanger[i]==danger && D(goal,pathPoint[i])<270.0);
    if (reuse && nextPlan[i]>now && !pathOK[i]) return false;
    if (!reuse || nextPlan[i]<=now || !remain[i])
    {
        if (plans < cvBudget.IntValue && expanded < 2100 && !OutOfTime())
        {
            int start=Nearest(pos[i],310.0);
            pathGoal[i]=dst;
            pathDanger[i]=danger;
            pathPoint[i]=goal;
            pathOK[i]=Search(i,start,dst,danger,r);
            nextPlan[i]=now + (pathOK[i] ? GetRandomFloat(1.1,1.7) : 0.65);
        }
        else if (!reuse) return false;
    }
    if (!pathOK[i] || !remain[i] || (maxLen<NEVER && routeCost[i]>maxLen)) return false;
    int near=path[i][remain[i]-1];
    if (linkBlock[near]>now || avoidNode[linkTo[near]]>now || Harm(centre[linkTo[near]]))
    {
        linkBlock[near]=MaxF(linkBlock[near],now+1.0);
        nextPlan[i]=0.0;
        return false;
    }
    if (danger)
    {
        float last[3], total;
        last=pos[i];
        for (int k=remain[i]-1; k>=0; k--)
        {
            int n=linkTo[path[i][k]];
            if (!Safe(i,last,centre[n],r)) return false;
            total+=D(last,centre[n]);
            last=centre[n];
        }
        if (total+D(last,goal)>maxLen || !Safe(i,last,goal,r) || !LineWalk(last,goal)) return false;
    }
    return true;
}
void Jump(int i)
{
    if (now<b[i].jumpNext) return;
    if (mainBoss[i] && grounded[i] && cvExplore && cvExplore.BoolValue && trek[i].stairBy<=now && !trek[i].lift)
    {
        float elapsed=now-mind[i].lastHop;
        if (mind[i].lastHop && (elapsed<1.12 || (elapsed<3.2 && D(pos[i],mind[i].takeoff)<126.0)))
        {
            mind[i].suppressed++;
            return;
        }
        mind[i].lastHop=now;
        mind[i].takeoff=pos[i];
    }
    b[i].jumpEnd=now+0.065;
    b[i].jumpNext=now+0.29;
    if (!grounded[i]) b[i].airPress++;
}
void Progress(int i)
{
    if (!b[i].walk || D(b[i].checkpoint,pos[i])>42.0 || !grounded[i])
    {
        b[i].progress=now;
        b[i].checkpoint=pos[i];
        return;
    }
    if (now-b[i].progress < g_CvarStuckTime.FloatValue) return;
    RememberBlock(i);
    if (navEdge[i] && edgeKind[navEdge[i]]==TRANSIT) linkBlock[navEdge[i]]=now+4.0;
    nextPlan[i]=0.0;
    remain[i]=navEdge[i]=0;
    b[i].progress=now;
    b[i].unstuck=now+0.54;
    b[i].blocked=now+1.5;
    b[i].failures++;
    b[i].side=-b[i].stride;
    b[i].stride=b[i].side;
    b[i].sideUntil=now+1.2;
    if (b[i].failures>=3)
    {
        b[i].ignore=b[i].target;
        b[i].ignoreUntil=now+3.5;
        b[i].failures=0;
        if (b[i].buildUntil>0.0 && !b[i].settle && now>=job6[i].deadline) ForgetSite(i);
        b[i].roamUntil=0.0;
    }
}
void Drive(int i, float yaw, float factor = 1.0)
{
    b[i].walk=true;
    b[i].move[0]=Cosine(yaw)*g_CvarMoveSpeed.FloatValue*factor;
    b[i].move[1]=Sine(yaw)*g_CvarMoveSpeed.FloatValue*factor;
    b[i].move[2]=0.0;
    if (!b[i].aim)
    {
        float point[3];
        Offset(eye[i],yaw,200.0,point);
        Aim(i,point);
    }
}
void Stop(int i)
{
    b[i].walk=true;
    b[i].move=NULL_VECTOR;
    b[i].progress=now;
}
void Steer(int i, const float goal[3], float stop = 0.0, bool drop = false, bool safe = false)
{
    float len=D2(pos[i],goal), yaw=Yaw(pos[i],goal);
    if (len<=stop && FloatAbs(pos[i][2]-goal[2])<70.0) { Stop(i); return; }
    if (!grounded[i]) { Drive(i,yaw); return; }
    if (len<9.0 && stop<=0.0 && FloatAbs(pos[i][2]-goal[2])<64.0) { Stop(i); return; }
    if (b[i].unstuck>now && !safe) yaw+=b[i].side*1.92;
    if (b[i].edgeUntil>now && Cosine(yaw-b[i].avoidYaw)>0.64) yaw+=b[i].side*1.28;
    float probe=Clamp(len,30.0,108.0);
    float forwardGoal[3], floorPos[3];
    Offset(pos[i],yaw,probe,forwardGoal);
    float clear=Clearance(pos[i],forwardGoal);
    float limit=drop ? cvDrop.FloatValue : 80.0;
    if (safe || (role[i]==TFClass_Medic && !mainBoss[i])) limit=62.0;
    bool floorOk=Floor(forwardGoal,floorPos,limit) && Footing(pos[i],forwardGoal,limit);
    if (floorOk && safe) floorOk=Safe(i,pos[i],floorPos,g_CvarMedicDanger.FloatValue*0.68);
    if (!safe && clear<0.98 && cvExplore && cvExplore.BoolValue && Tread(i,yaw)) return;
    if ((clear<0.98 || !floorOk || goal[2]-pos[i][2]>18.0) && RampSteer(i,forwardGoal,safe)) return;
    if (!safe && (clear<0.98 || !floorOk) && goal[2]-pos[i][2]>18.0 && Vault(i,yaw,len)) return;
    if (!floorOk && clear>=0.98) RegisterEdge(i,yaw,now);
    if (floorOk && clear>=0.98)
    {
        if (!mainBoss[i] && goal[2]-pos[i][2]>30.0 && len<130.0 && !safe) Jump(i);
        Drive(i,yaw);
        return;
    }
    if (floorOk && !safe && clear<0.98 && (!mainBoss[i] || (RoomAbove(pos[i],50.0) &&
        (b[i].blocked>now || D2(speed[i],NULL_VECTOR)<110.0))) &&
        Clearance(pos[i],forwardGoal,53.0,108.0)>0.98)
    {
        Jump(i);
        b[i].keys|=IN_DUCK;
        Drive(i,yaw);
        return;
    }
    if (floorOk && clear<0.98 && Clearance(pos[i],forwardGoal,12.0,59.0)>0.98)
    {
        b[i].keys|=IN_DUCK;
        Drive(i,yaw);
        return;
    }
    b[i].blocked=now+0.38;
    if (!safe && clear<0.95)
    {
        trek[i].probeYaw=yaw;
        trek[i].probeUntil=now+0.17;
    }
    float side = b[i].sideUntil>now ? b[i].side : b[i].stride;
    float best=-NEVER, choice;
    for (int k=1; k<=10; k++)
    {
        float sign=k%2 ? side : -side;
        float turn=sign*float((k+1)/2)*0.56;
        float angle=yaw+turn;
        float p[3], land[3];
        Offset(pos[i],angle,120.0,p);
        float fraction=Clearance(pos[i],p);
        if (fraction<0.42) continue;
        Offset(pos[i],angle,105.0*fraction,p);
        if (!Floor(p,land,limit) || !Footing(pos[i],p,limit) || (safe && !Safe(i,pos[i],land,g_CvarMedicDanger.FloatValue*0.68))) continue;
        float score=fraction*2.2+Cosine(turn)+(sign==side ? 0.36 : 0.0);
        if (score>best) { best=score; choice=turn; }
        if (best>3.03) break;
    }
    if (best>-NEVER)
    {
        b[i].side=choice<0.0 ? -1.0 : 1.0;
        b[i].sideUntil=now+0.62;
        Drive(i,yaw+choice);
    }
    else
    {
        Stop(i);
        if (navEdge[i]) linkBlock[navEdge[i]]=now+3.2;
        remain[i]=navEdge[i]=0;
        b[i].sideUntil=now+0.48;
        b[i].unstuck=now+0.44;
        b[i].roamUntil=0.0;
        // A failed step is not a rejected building preview. WatchSite owns the deadline.
        b[i].side=-side;
        nextPlan[i]=0.0;
    }
}
void Follow(int i, const float goal[3], float stop, bool safe = false)
{
    while (remain[i])
    {
        int e=path[i][remain[i]-1], n=linkTo[e];
        navEdge[i]=e;
        if (linkBlock[e]>now || avoidNode[n]>now || Harm(centre[n]))
        {
            nextPlan[i]=0.0;
            remain[i]=navEdge[i]=0;
            Stop(i);
            return;
        }
        if (edgeKind[e]==TRANSIT)
        {
            if (WorkshopBot(i) && shop[i].source)
            {
                ClearWorkshopRoute(i);
                Steer(i,goal,stop);
                return;
            }
            int src=fromNode[e];
            if (D(pos[i],centre[n])<145.0)
            {
                remain[i]--;
                padEnd[i]=0.0;
                continue;
            }
            if (padDest[i]!=n || !padEnd[i])
            {
                padDest[i]=n;
                padEnd[i]=now+3.2;
            }
            if (now>padEnd[i])
            {
                linkBlock[e]=now+8.0;
                nextPlan[i]=padEnd[i]=0.0;
                break;
            }
            if (D(pos[i],centre[src])<38.0 || !grounded[i])
            {
                airGuide[i]=centre[n];
                liftUntil[i]=now+5.5;
                Drive(i,Yaw(pos[i],centre[n]));
            }
            else Steer(i,centre[src]);
            return;
        }
        float radius=38.0;
        if (remain[i]>1 && edgeKind[path[i][remain[i]-2]]==TRANSIT) radius=27.0;
        if (D2(centre[n],pos[i])<=radius && FloatAbs(centre[n][2]-pos[i][2])<65.0 && centre[n][2]-pos[i][2]<25.0)
        {
            remain[i]--;
            continue;
        }
        if (remain[i]>1 && edgeKind[path[i][remain[i]-2]]==WALK && !safe)
        {
            int further=linkTo[path[i][remain[i]-2]];
            if (D(pos[i],centre[further])<280.0 && LineWalk(pos[i],centre[further]))
            {
                remain[i]--;
                continue;
            }
        }
        if (flags[n]&1) b[i].keys|=IN_DUCK;
        if (!mainBoss[i] && (flags[n]&2) && grounded[i] && D(pos[i],centre[n])<118.0 && centre[n][2]-pos[i][2]<21.0) Jump(i);
        Steer(i,centre[n],0.0,edgeKind[e]==DROP,safe);
        return;
    }
    navEdge[i]=0;
    Steer(i,goal,stop,false,safe);
}
void Move(int i, const float goal[3], float stop = 0.0)
{
    if (D(pos[i],goal)<stop) { Stop(i); return; }
    if (!grounded[i])
    {
        if (inFlight[i] && liftUntil[i]>now) Drive(i,Yaw(pos[i],airGuide[i]));
        else Drive(i,Yaw(pos[i],goal));
        return;
    }
    if (FloatAbs(goal[2]-pos[i][2])>18.0 && D2(pos[i],goal)<335.0 && SlopePath(pos[i],goal,true))
    {
        remain[i]=navEdge[i]=0;
        Steer(i,goal,stop);
        return;
    }
    if (goal[2]-pos[i][2]>20.0 && D2(pos[i],goal)<135.0 && Vault(i,Yaw(pos[i],goal),D2(pos[i],goal))) return;
    if (Plan(i,goal)) { Follow(i,goal,stop); return; }
    navEdge[i]=0;
    // Never seek a random lift while fetching supplies or returning to a building.
    if (WorkshopBot(i) && (shop[i].source || b[i].supply || b[i].buildUntil>now))
    {
        toPad[i]=0.0;
        Steer(i,goal,stop);
        return;
    }
    if (cvPads.BoolValue && nPads && (b[i].blocked>now || goal[2]-pos[i][2]>240.0) && now>=padRetry[i] && D(pos[i],goal)>360.0)
    {
        float best=NEVER;
        int candidate=-1;
        for (int k; k<nPads; k++)
        {
            float d=D(pos[i],pad[k]);
            if (d>2100.0 || FloatAbs(pos[i][2]-pad[k][2])>385.0 || (wantsLift[k] && goal[2]<pad[k][2]-170.0)) continue;
            float score=d+D2(pad[k],goal)*0.48+(nearPad[i]==k ? 590.0 : 0.0);
            if (score<best) { candidate=k; best=score; }
        }
        if (candidate>=0)
        {
            nearPad[i]=candidate;
            padSpot[i]=pad[candidate];
            toPad[i]=now+Clamp(D(pos[i],padSpot[i])/220.0+1.2,2.0,8.0);
        }
        padRetry[i]=MaxF(now+2.0,toPad[i]+2.0);
    }
    if (toPad[i]>now && D(pos[i],goal)>300.0)
    {
        if (D(pos[i],padSpot[i])<30.0) { toPad[i]=0.0; }
        else if (Plan(i,padSpot[i])) { Follow(i,padSpot[i],0.0); return; }
        else if (D(pos[i],padSpot[i])<585.0) { Steer(i,padSpot[i]); return; }
    }
    Steer(i,goal,stop);
}
void Retreat(int i, int enemy, float side = 0.0)
{
    float p[3];
    if (ExitLane(i,enemy,side)) return;
    Offset(pos[i],Yaw(pos[enemy],pos[i])+side,270.0,p);
    navEdge[i]=0;
    Steer(i,p);
}


// Direction matters. Ignore isolated shelves when choosing among map items.
// Only a complete flood may rule a location out. The graph can grow mid-round.
bool ConnectedSet(int i,bool localGraph=false)
{
    if ((!fileNodes && !localGraph) || nodes>1700) return false;
    int start=Nearest(pos[i],136.0);
    if (!start) return false;
    if (floodFrom==start && floodTeam==team[i] && floodEdges==edges) return true;
    if (OutOfTime()) return false;
    floodFrom=0;
    floodID++;
    floodMark[start]=floodID;
    floodQueue[0]=start;
    int count=1;
    for (int k; k<count; k++)
    {
        if (k>=720 || (k>0 && !(k%64) && OutOfTime())) return false;
        for (int e=head[floodQueue[k]]; e; e=linkNext[e])
        {
            int n=linkTo[e];
            if (floodMark[n]==floodID || (team[i]==2 && tfFlags[n]&0x8000) || (team[i]==3 && tfFlags[n]&0x10000)) continue;
            floodMark[n]=floodID;
            floodQueue[count++]=n;
        }
    }
    floodTeam=team[i];
    floodEdges=edges;
    floodFrom=start;
    return true;
}
bool CanVisit(int i,const float point[3])
{
    int n=Nearest(point,115.0);
    return !n || floodMark[n]==floodID || (D(pos[i],point)<405.0 && LineWalk(pos[i],point));
}

// Register geometric hazards even if the short-range fan found a side step.
// A single brake may be normal. Repeated near-reversals need a new waypoint.
void RegisterEdge(int i,float yaw,float t)
{
    if (!cvEdges.BoolValue || t-tac[i].lastBounce<0.16) return;
    if (t-tac[i].lastBounce>2.4 || D(pos[i],tac[i].edgeOrigin)>222.0 || !tac[i].bounces)
    {
        tac[i].edgeOrigin=pos[i];
        tac[i].edgeNormal=yaw;
        tac[i].bounces=0;
    }
    RememberBlock(i);
    tac[i].lastBounce=t;
    tac[i].bounces++;
}
bool Detour(int i)
{
    float best=-NEVER,side=b[i].sideUntil>now ? b[i].side : b[i].stride;
    if (side==0.0) side=1.0;
    int j=b[i].target;
    for (int k; k<10; k++)
    {
        float a=tac[i].edgeNormal+side*(k%2 ? -1.0 : 1.0)*(1.60+float(k/2%3)*0.45);
        float p[3],q[3];
        Offset(pos[i],a,k<6 ? 206.0 : 109.0,p);
        if (!Floor(p,q,56.0) || !LineWalk(pos[i],q) || !Footing(pos[i],q,56.0)) continue;
        if (!mainBoss[i] && !Safe(i,pos[i],q,role[i]==TFClass_Medic ? 245.0 : 125.0)) continue;
        float score=0.4*D(pos[i],q)+(k%2 ? 0.0 : 32.0)-float(k)*4.0;
        if (j>0 && alive[j])
        {
            float delta=D(pos[i],pos[j])-D(q,pos[j]);
            score+=delta*(mainBoss[i] ? 0.48 : -0.18);
        }
        if (score>best) { best=score; tac[i].edgeWaypoint=q; }
    }
    if (best==-NEVER) return false;
    tac[i].reroutes++;
    tac[i].evadeUntil=now+1.37;
    b[i].roamUntil=b[i].unstuck=toPad[i]=0.0;
    b[i].patrolAt=now+2.85;
    nextPlan[i]=0.0;
    remain[i]=navEdge[i]=0;
    return true;
}
void ResolveEdge(int i)
{
    if (pilot[i].rampBy>now && Cosine(Yaw(NULL_VECTOR,b[i].move)-pilot[i].rampYaw)>0.9) return;
    if (fight[i].clearBy>now || fight[i].blastUntil>now || fight[i].highUntil>now) return;
    if (WorkshopBot(i) && (pilot[i].guided>now || shop[i].approachTime>now || shop[i].detourUntil>now || shop[i].padUntil>now)) return;
    if (!cvEdges.BoolValue || !grounded[i] || inFlight[i] || b[i].dropUntil>now || tac[i].vaultUntil>now
        || (mainBoss[i] && cap[i].charging) || Harm(pos[i])) return;
    if (!b[i].walk || D2(b[i].move,NULL_VECTOR)<5.0 || b[i].defend>now)
    {
        tac[i].evadeUntil=0.0;
        return;
    }
    if (!mainBoss[i] && ((role[i]==TFClass_Medic && (tac[i].rescueBlock==2 || (b[i].keys&IN_ATTACK))) ||
        (b[i].target>0 && D(pos[i],pos[b[i].target])<240.0))) return;
    float heading=ArcTangent2(b[i].move[1],b[i].move[0]);
    if (now-tac[i].staleSince>2.1 || D(pos[i],tac[i].stalePos)>152.0 || !tac[i].staleSince)
    {
        tac[i].staleSince=now;
        tac[i].stalePos=pos[i];
        tac[i].reversals=0;
    }
    else if (Cosine(heading-tac[i].lastHeading)<-0.59 && (b[i].blocked>now || now-tac[i].lastBounce<1.4))
        tac[i].reversals++;
    tac[i].lastHeading=heading;
    if (now>=tac[i].evadeUntil && now-tac[i].lastBounce<2.1 && D(pos[i],tac[i].edgeOrigin)<226.0
        && (tac[i].bounces>=2 || (tac[i].bounces && tac[i].reversals>=2)))
    {
        tac[i].bounces=tac[i].reversals=0;
        Detour(i);
    }
    if (tac[i].evadeUntil<=now) return;
    if (D(pos[i],tac[i].edgeWaypoint)<36.0 || !LineWalk(pos[i],tac[i].edgeWaypoint)
        || (!mainBoss[i] && !Safe(i,pos[i],tac[i].edgeWaypoint,role[i]==TFClass_Medic ? 245.0 : 125.0)))
    {
        tac[i].evadeUntil=0.0;
        return;
    }
    b[i].jumpEnd=0.0;
    Drive(i,Yaw(pos[i],tac[i].edgeWaypoint));
    Label(i,"ledge-detour");
}

// A small upward ledge often fails the forward floor ray (starts at z+38).
// Validate the approach, headroom and a landing beyond the lip before takeoff.
bool VaultLane(const float from[3],const float to[3])
{
    float rise=to[2]-from[2],len=D2(from,to);
    if (rise<21.0 || rise>60.0 || len<34.0 || len>134.0 || Harm(to)) return false;
    float high[3],mid[3],q[3];
    high=to;
    high[2]=from[2];
    if (Clearance(from,high,rise+3.0,132.0)<0.99 || Clearance(to,to,2.0)<0.99) return false;
    AddVectors(from,to,mid);
    ScaleVector(mid,0.5);
    mid[2]=to[2];
    if (!Floor(mid,q,rise+23.0) || q[2]<from[2]-19.0) return false;
    Offset(to,Yaw(from,to),29.0,mid);
    return Floor(mid,q,24.0) && FloatAbs(q[2]-to[2])<20.0;
}
bool Vault(int i,float yaw,float dist)
{
    if (b[i].jumpNext>now || tac[i].vaultRest>now || inFlight[i] || (mainBoss[i] && cap[i].charging)) return false;
    float p[3],q[3];
    Offset(pos[i],yaw,Clamp(dist,76.0,128.0),p);
    p[2]+=40.0;
    if (!Floor(p,q,44.0) || !VaultLane(pos[i],q)) return false;
    if (RampSteer(i,q)) return true;
    tac[i].vaultFloor=q;
    tac[i].vaultUntil=now+0.72;
    tac[i].vaultRest=now+1.23;
    tac[i].vaultAir=false;
    tac[i].vaults++;
    Jump(i);
    b[i].keys|=IN_DUCK;
    Drive(i,yaw);
    return true;
}
bool GuideVault(int i)
{
    if (now>=tac[i].vaultUntil) return false;
    float dist=D2(pos[i],tac[i].vaultFloor);
    if ((grounded[i] && (tac[i].vaultAir || now>tac[i].vaultUntil-0.54)) || Harm(tac[i].vaultFloor)
        || (mainBoss[i] && cap[i].charging) || b[i].defend>now)
    {
        tac[i].vaultUntil=0.0;
        return false;
    }
    if (!grounded[i]) tac[i].vaultAir=true;
    if (dist>16.0) Drive(i,Yaw(pos[i],tac[i].vaultFloor),dist<60.0 ? 0.5 : 1.0);
    else Stop(i);
    if (!tac[i].vaultAir || speed[i][2]>0.0) b[i].keys|=IN_DUCK;
    return true;
}

// Keep the pitch of ordinary mobility abilities in their adapter. For a
// wall-jumping boss search for an opening, then request jump edges. FF2R
// and the engine remain responsible for validity and impulse.
public bool WorldSurface(int entity,int mask,any unused)
{
    return entity==0;
}
bool RoomAbove(const float feet[3],float height)
{
    float top[3];
    top=feet;
    top[2]+=Clamp(height+25.0,96.0,412.0);
    return Clearance(feet,top,5.0,81.0)>0.985;
}
bool NearWorldWall(int i)
{
    float lo[3]={-61.0,-61.0,4.0}, hi[3]={61.0,61.0,63.0};
    nTraces++;
    TR_TraceHullFilter(pos[i],pos[i],lo,hi,MASK_SOLID,WorldSurface,0);
    return TR_StartSolid() || TR_DidHit();
}
bool FindOpening(int i,int j,float dz,float out[3])
{
    float base=Yaw(pos[i],pos[j]),best=-NEVER;
    // Search backwards and sideways as well. A book or table can cover
    // the target's entire projection onto the lower floor.
    for (int k;k<32;k++)
    {
        if (k>5 && OutOfTime()) break;
        float a=base+float(k%8)*0.785398+float(job6[i].climbs%3)*0.22;
        float p[3],q[3],z[3],upper[3];
        Offset(pos[i],a,139.0+float(k/8)*132.0,p);
        if (!Floor(p,q,76.0) || !RoomAbove(q,dz) || !LineWalk(pos[i],q)) continue;
        z=q;
        z[2]+=64.0;
        upper=z;
        upper[2]+=MinF(dz,401.0);
        float score=-D(pos[i],q)*0.48-D2(pos[j],q)*0.73;
        if (Sight(z,eye[j])) score+=225.0;
        if (Sight(upper,eye[j])) score+=311.0;
        if (job6[i].climbs && D(q,job6[i].runway)<91.0) score-=175.0;
        if (score>best) { best=score; out=q; }
    }
    return best>-NEVER;
}
void EndClimb(int i,bool success)
{
    if (success) job6[i].climbsOK++;
    else
    {
        b[i].blocked=now+1.65;
        nextPlan[i]=0.0;
        if (job6[i].climbs%2==0)
        {
            b[i].ignore=job6[i].climbTarget;
            b[i].ignoreUntil=now+3.1;
        }
    }
    job6[i].climbNext=now+(success ? 0.64 : 1.7);
    job6[i].climbEnd=job6[i].takeoff=0.0;
    job6[i].climbTarget=0;
}
bool ClimbTurn(int i,int j,bool seenEnemy,float dist)
{
    if (!cap[i].wall || cap[i].charging || inFlight[i] || Harm(pos[i])) return false;
    float dz=pos[j][2]-pos[i][2];
    if (job6[i].climbTarget && (j!=job6[i].climbTarget || job6[i].climbEnd<now ||
        (dz<36.0 && (seenEnemy || grounded[i])) || (job6[i].takeoff>0.0 && grounded[i] && now-job6[i].takeoff>0.35)))
    {
        EndClimb(i,j==job6[i].climbTarget && dz<50.0 && pos[i][2]>job6[i].climbFrom+37.0);
        return false;
    }
    if (!job6[i].climbTarget)
    {
        if (!grounded[i] || job6[i].climbNext>now || dz<61.0 || dz>670.0 || dist>900.0 || D2(pos[i],pos[j])>625.0) return false;
        if (seenEnemy && dist>320.0 && now-act[i].lastDamage<1.0 && GunLeft(i)>0) return false;
        job6[i].climbNext=now+0.9;
        float start[3];
        start=pos[i];
        if (!RoomAbove(start,dz) || (job6[i].climbs>0 && D2(pos[i],job6[i].runway)<107.0 && !seenEnemy))
        {
            if (!FindOpening(i,j,dz,start)) return false;
        }
        job6[i].climbs++;
        job6[i].climbTarget=j;
        job6[i].climbFrom=pos[i][2];
        job6[i].runway=start;
        job6[i].climbEnd=now+2.1+D(pos[i],start)/234.0;
        job6[i].climbPeak=0.0;
        job6[i].takeoff=0.0;
        job6[i].rebounds=0;
        b[i].unstuck=b[i].roamUntil=toPad[i]=tac[i].evadeUntil=0.0;
        remain[i]=navEdge[i]=0;
    }
    job6[i].climbPeak=MaxF(pos[i][2]-job6[i].climbFrom,job6[i].climbPeak);
    if (!job6[i].takeoff)
    {
        if (D2(pos[i],job6[i].runway)>35.0 || !RoomAbove(pos[i],dz))
        {
            Move(i,job6[i].runway,9.0);
            Label(i,"seek-opening");
            return true;
        }
        if (!grounded[i]) return false;
        if (cvExplore && cvExplore.BoolValue && cap[i].wall && !cap[i].jumps && !NearWorldWall(i))
        {
            EndClimb(i,false);
            return false;
        }
        job6[i].takeoff=now;
        job6[i].climbEnd=now+2.25;
        Jump(i);
    }
    float angle=Yaw(pos[i],pos[j]);
    if (grounded[i])
    {
        // Do not ask for an unmeasured leap over a pit.
        float p[3];
        Offset(pos[i],angle,84.0,p);
        if (Footing(pos[i],p,84.0)) Drive(i,angle,0.70);
        else Stop(i);
    }
    else
    {
        Drive(i,angle);
        int limit=cvAir.IntValue;
        if (job6[i].wallReset && limit>0) limit+=2;
        if (now>=b[i].jumpNext && now-job6[i].takeoff>=0.19 && b[i].airPress<limit && dz>16.0)
        {
            bool wall=NearWorldWall(i);
            if ((wall && speed[i][2]<245.0) || (b[i].airPress==0 && speed[i][2]<130.0)
                || (job6[i].rebounds>0 && job6[i].wallReset && speed[i][2]<85.0))
            {
                Jump(i);
                if (wall) job6[i].rebounds++;
            }
        }
    }
    Label(i,job6[i].rebounds ? "wall-jump" : "climb");
    return true;
}
// Last resort for narrow shelves or a crouched player below a book. The
// normal flank and edge fan require at least 109 units of walkable space.
bool ShortStep(int i,int j)
{
    float best=-NEVER,base=Yaw(pos[i],pos[j]),goal[3];
    bool duck;
    for (int k;k<24;k++)
    {
        if (k>7 && OutOfTime()) break;
        float p[3],q[3],angle=base+float(k%12)*0.5236+float(job6[i].lateral%2)*0.25;
        Offset(pos[i],angle,k<12 ? 88.0 : 51.0,p);
        if (!Floor(p,q,50.0) || FloatAbs(q[2]-pos[i][2])>28.0 || !Footing(pos[i],p,50.0)) continue;
        if (!mainBoss[i] && !act[i].summon && !Safe(i,pos[i],q,136.0)) continue;
        bool low=Clearance(pos[i],p,8.0,81.0)<0.985;
        if (low && Clearance(pos[i],p,8.0,59.0)<0.985) continue;
        float score=D(pos[i],q)+(low ? 0.0 : 26.0);
        if (D(job6[i].shortDest,q)<56.0 && job6[i].lateral) score-=157.0;
        float view[3];
        view=q;
        view[2]+=low ? 43.0 : 64.0;
        if (Sight(view,eye[j])) score+=100.0;
        if (pos[j][2]-pos[i][2]>60.0 && RoomAbove(q,125.0)) score+=86.0;
        if (score>best) { best=score; goal=q; duck=low; }
    }
    if (best==-NEVER) return false;
    job6[i].shortDest=goal;
    job6[i].shortUntil=now+0.76;
    job6[i].lateral++;
    job6[i].low=duck;
    act[i].escapeTo=goal;
    act[i].escapeUntil=job6[i].shortUntil;
    return true;
}

// Sample real movement independently of Steer/Stop. Walking a circle or
// switching between two unreachable enemies is not progress.
void NewWindow(int i,float distance)
{
    act[i].began=now;
    act[i].home=pos[i];
    act[i].lastSpot=pos[i];
    act[i].travelled=0.0;
    act[i].bestDistance=distance;
    act[i].samples=act[i].cursor=act[i].passes=0;
    act[i].lastEnemy=b[i].target;
}
bool NoProgress(int i,float distance,bool productive,bool vertical=false)
{
    if (!act[i].began || productive || now-act[i].lastRecord>1.35)
    {
        act[i].lastRecord=now;
        NewWindow(i,distance);
        return false;
    }
    if (now-act[i].lastRecord<0.37) return false;
    act[i].lastRecord=now;
    float delta=D(pos[i],act[i].lastSpot);
    if (delta>650.0 || (act[i].lastEnemy==b[i].target && distance+135.0<act[i].bestDistance))
    {
        NewWindow(i,distance);
        return false;
    }
    if (act[i].lastEnemy!=b[i].target)
    {
        act[i].lastEnemy=b[i].target;
        act[i].bestDistance=distance;
    }
    act[i].travelled+=delta;
    act[i].lastSpot=pos[i];
    for (int k=3;k<=act[i].samples;k++)
    {
        int m=(act[i].cursor+TRACK_COUNT-k)%TRACK_COUNT;
        if (D(trail[i][m],pos[i])<91.0) { act[i].passes++; break; }
    }
    trail[i][act[i].cursor]=pos[i];
    act[i].cursor=(act[i].cursor+1)%TRACK_COUNT;
    if (act[i].samples<TRACK_COUNT) act[i].samples++;
    if (now-act[i].began<(vertical ? MinF(2.35,cvLoopTime.FloatValue) : cvLoopTime.FloatValue)) return false;
    float net=D(pos[i],act[i].home);
    bool stuck=net<218.0 || act[i].passes>=3 || (net<405.0 && act[i].travelled>net*2.2);
    NewWindow(i,distance);
    return stuck;
}

// Look for a place with a firing lane, not the point directly above/below
// the enemy. Shortlist supported local points and connected walk areas.
#define LANE_BREAK 0
#define LANE_SNIPER 1
#define LANE_PUSH 2
float LaneUtility(int mode,float range,float height,float pathLen,bool line,float ideal)
{
    float score=Clamp(height,-200.0,265.0)*(mode==LANE_SNIPER ? 1.26 : 0.49)-pathLen*0.23;
    score+=line ? 670.0 : 0.0;
    score-=FloatAbs(ideal-range)*(mode==LANE_SNIPER ? 0.59 : 0.39);
    if (mode==LANE_SNIPER && range<755.0) score-=1500.0;
    return score;
}
bool FiringLane(int i,int j,int mode,float out[3])
{
    float best=-NEVER,second=-NEVER,other[3];
    float angle=Yaw(pos[i],pos[j]),gap=D(pos[i],pos[j]);
    float ideal=mode==LANE_SNIPER ? cvPerch.FloatValue : (mainBoss[i] || act[i].summon ? 195.0 : 525.0);
    bool levels=mode==LANE_BREAK && FloatAbs(pos[i][2]-pos[j][2])>70.0 && D2(pos[i],pos[j])<427.0;
    bool known=ConnectedSet(i);
    int start=nodes ? GetRandomInt(1,nodes) : 1;
    int probes;
    for (int k;k<79;k++)
    {
        if (k>5 && OutOfTime()) break;
        int n;
        float p[3],q[3],view[3],side[3];
        if (k<14)
        {
            float a=angle+float((k/2)+1)*(k%2 ? 1.0 : -1.0)*0.78;
            float radius=k<8 ? (mode==LANE_SNIPER ? 435.0 : 304.0) : 167.0;
            if (levels) radius=k<8 ? 271.0 : 476.0;
            if (mode==LANE_PUSH) a=angle+float(k%5-2)*0.36;
            Offset(pos[i],a,radius,p);
        }
        else
        {
            if (!nodes) break;
            n=1+(start-1+(k-14)*(1+nodes/65))%nodes;
            if (!head[n] || avoidNode[n]>now || (known && floodMark[n]!=floodID)) continue;
            if ((team[i]==2 && (tfFlags[n]&0x8000)) || (team[i]==3 && (tfFlags[n]&0x10000))) continue;
            p=centre[n];
        }
        float dist=D(pos[i],p),range=D(pos[j],p);
        if (dist<143.0 || dist>(mode==LANE_BREAK ? 996.0 : 1640.0) || Harm(p)) continue;
        if (act[i].badUntil>now && D(p,act[i].badSpot)<168.0) continue;
        if (mode==LANE_SNIPER && (range<690.0 || SegmentDist(pos[j],pos[i],p)<MinF(605.0,gap-10.0))) continue;
        if (mode==LANE_PUSH && range>gap-52.0 && gap>460.0) continue;
        if (mode==LANE_BREAK && !mainBoss[i] && !act[i].summon && range<258.0) continue;
        if (++probes>26) break;
        if (!Floor(p,q,68.0) || Clearance(q,q,3.0)<0.985) continue;
        view=q;
        view[2]+=64.0;
        bool line=Sight(view,eye[j]);
        if (mode==LANE_SNIPER && !line) continue;
        float score=LaneUtility(mode,range,q[2]-pos[j][2],dist,line,ideal);
        if (levels && mainBoss[i] && pos[j][2]>pos[i][2] && RoomAbove(q,pos[j][2]-q[2])) score+=360.0;
        if (levels && line) score+=310.0;
        if (n && mode==LANE_SNIPER && (tfFlags[n]&0x00200000)) score+=120.0;
        if (n) score+=MinF(35.0,now-visited[n])*2.65;
        if (mode==LANE_BREAK && dist<242.0) score-=105.0;
        if (mode==LANE_PUSH) score+=(gap-range)*0.66;
        if (score<second-140.0) continue;
        if (!n && !LineWalk(pos[i],q)) continue;
        if (mode==LANE_SNIPER)
        {
            // Prefer cover one strafe away while retaining a shot.
            for (int x;x<2;x++)
            {
                Offset(view,Yaw(view,eye[j])+(x ? 1.57 : -1.57),98.0,side);
                if (!Sight(side,eye[j])) score+=65.0;
            }
        }
        for (int c=1;c<=MaxClients;c++)
        {
            if (c==i || !alive[c] || team[c]!=team[i]) continue;
            if (D(pos[c],q)<165.0 || (act[c].advanceUntil>now && D(act[c].advance,q)<160.0)) score-=110.0;
        }
        if (score>best) { other=out; second=best; out=q; best=score; }
        else if (score>second) { other=q; second=score; }
    }
    if (best>-NEVER && Plan(i,out,0,2490.0)) return true;
    if (second>-NEVER && Plan(i,other,0,2490.0)) { out=other; return true; }
    return false;
}

// A low shelf can be invisible from a nav centre. Only step off if a whole
// continuous strip of supported ground, a clear descent and a wide bottom
// are traced. Never treat a jump across an unmeasured void as a walk.
bool ShelfExit(int i,int j)
{
    if (!grounded[i] || inFlight[i] || (role[i]==TFClass_Medic && !mainBoss[i]) || Harm(pos[i])) return false;
    float angle=j>0 ? Yaw(pos[i],pos[j]) : DegToRad(pilot[i].facing[1])+1.5708*float(fight[i].noContact%4);
    float limit=mainBoss[i] && hp[i]>240 ? 470.0 : 242.0;
    // A nearby ramp edge can invalidate all samples on a fixed radius.
    // Alternate depths, measuring the entire strip at <=34 HU intervals.
    int scans=mainBoss[i] ? 24 : 12;
    for (int k;k<scans;k++)
    {
        if (k>(j ? 2 : 5) && OutOfTime()) break;
        int arc=k%12;
        float a=angle+float((arc+1)/2)*(arc%2 ? 0.5236 : -0.5236);
        if (k>=12) a+=0.2617994;
        float p[3],ground[3],test[3],foot[3];
        float len=k<12 ? 163.0 : 240.0;
        Offset(pos[i],a,len,p);
        if (!Floor(p,ground,limit) || pos[i][2]-ground[2]<67.0 || Clearance(pos[i],p)<0.985 || Clearance(p,ground,4.0,78.0)<0.985) continue;
        if (LiftOnLine(ground,ground)>=0 || (!mainBoss[i] && !act[i].summon && !Safe(i,ground,ground,213.0))) continue;
        bool safe=true;
        int samples=RoundToCeil(len/34.0);
        for (int m=1;m<samples;m++)
        {
            Offset(pos[i],a,len*float(m)/float(samples),test);
            if (!Floor(test,foot,limit) || foot[2]<ground[2]-25.0 || foot[2]>pos[i][2]+16.0) { safe=false; break; }
        }
        if (!safe) continue;
        for (int m=0;m<5;m++)
        {
            Offset(ground,a+float(m)*1.256637,m==0 ? 95.0 : 50.0,test);
            if (!Floor(test,foot,37.0) || FloatAbs(foot[2]-ground[2])>28.0 || Clearance(foot,foot,3.0)<0.98) { safe=false; break; }
        }
        if (!safe) continue;
        b[i].landing=ground;
        b[i].dropUntil=now+1.32;
        b[i].jumpEnd=0.0;
        Drive(i,a,0.86);
        Label(i,"shelf-exit");
        return true;
    }
    return false;
}
bool GuideShelf(int i)
{
    if (act[i].stepAway<=now || b[i].dropUntil<=now) return false;
    if (Harm(b[i].landing) || Harm(pos[i]) || (grounded[i] && pos[i][2]-b[i].landing[2]<40.0))
    {
        b[i].dropUntil=act[i].stepAway=0.0;
        return false;
    }
    float aim[3];
    aim=b[i].landing;
    for (int k;k<2;k++) aim[k]-=speed[i][k]*(grounded[i] ? 0.07 : 0.18);
    b[i].jumpEnd=0.0;
    if (D2(aim,pos[i])<20.0) Stop(i);
    else Drive(i,Yaw(pos[i],aim),0.82);
    Label(i,"shelf-exit");
    return true;
}
bool WatchProgress(int i,int j)
{
    if (!j || !alive[j] || inFlight[i] || cap[i].charging || !grounded[i] || Harm(pos[i]) ||
        b[i].dropUntil>now || b[i].defend>now || tac[i].vaultUntil>now) return false;
    bool medic=role[i]==TFClass_Medic && !mainBoss[i] && !act[i].summon;
    bool engineer=role[i]==TFClass_Engineer && !mainBoss[i] && !act[i].summon;
    // Supplies, construction and tools own a separate deadline and fallback.
    if ((b[i].supply && job6[i].shopping>now) || (engineer && job6[i].busy>now))
    {
        NewWindow(i,D(pos[i],pos[j]));
        act[i].lastRecord=now;
        return false;
    }
    if (engineer && shop[i].source && shop[i].progressRef && now-shop[i].lastCall<2.1) return false;
    if (job6[i].climbEnd>now) return false;
    if (medic && (tac[i].rescueBlock==0 || tac[i].rescueBlock==2 || act[i].boltUntil>now)) return false;
    bool useful=act[i].lastDamage+1.05>now || act[i].lastGain+0.9>now || act[i].workGrace>now;
    float distance=D(pos[i],pos[j]);
    if (medic && b[i].job>0 && b[i].job<=MaxClients && alive[b[i].job]) distance=D(pos[i],pos[b[i].job]);
    if (medic && distance<350.0 && b[i].job && (b[i].keys&IN_ATTACK)) return false;
    bool vertical=FloatAbs(pos[i][2]-pos[j][2])>78.0 && D2(pos[i],pos[j])<380.0 && !Visible(i,j);
    if (!NoProgress(i,distance,useful,vertical) || act[i].reconsider>now) return false;
    act[i].stalls++;
    act[i].reconsider=now+1.8;
    act[i].badSpot=pos[i];
    act[i].badUntil=now+7.8;
    act[i].perchUntil=act[i].advanceUntil=tac[i].evadeUntil=0.0;
    b[i].roamUntil=b[i].unstuck=toPad[i]=padEnd[i]=0.0;
    RememberBlock(i);
    pathOK[i]=false;
    remain[i]=navEdge[i]=pathGoal[i]=0;
    nextPlan[i]=0.0;
    b[i].blocked=now+1.55;
    b[i].stride=(act[i].stalls%2) ? 1.0 : -1.0;
    if (engineer)
    {
        if (b[i].buildUntil>now) ForgetSite(i);
        b[i].service=0;
        tac[i].workUntil=0.0;
    }
    if (act[i].stalls%2==0)
    {
        b[i].ignore=j;
        b[i].ignoreUntil=now+3.1;
    }
    return true;
}
bool ImmediateThreat(int i,int j,float d,bool visible)
{
    if (invuln[i]) return false;
    if (visible && invuln[j] && d<695.0) return true;
    if (mainBoss[i] || act[i].summon) return false;
    if (role[i]==TFClass_Sniper) return PressingSniper(i,d,visible);
    if (role[i]==TFClass_Engineer) return EngineerDanger(i,j,d,visible);
    return role[i]==TFClass_Medic && ((visible && d<430.0) || (revives>0 && act[i].escapeUntil>now));
}
bool BreakLoop(int i)
{
    int j=b[i].target;
    if ((fight[i].highUntil>now && b[i].target>0 && D(pos[i],pos[b[i].target])>490.0) || (!mainBoss[i] && role[i]==TFClass_Medic && revives && !act[i].summon) || fight[i].clearBy>now || fight[i].blastUntil>now || fight[i].trackArc || sense[i].jumpMode || sense[i].supportUntil>now || sense[i].medicFallBack>now ||
        (mainBoss[i] && cvReaction && cvReaction.FloatValue>0.0 && j>0 &&
        (!noticed[i][j] || now-sampledAt[i][j]>0.19 || !InView(i,eye[j]) || !Visible(i,j))))
    {
        act[i].escapeUntil=act[i].stepAway=0.0;
        return false;
    }
    if (WorkshopBot(i))
    {
        // Building jobs have progress timers of their own. A combat
        // flank must never steal the return route or the retreat.
        act[i].escapeUntil=act[i].stepAway=0.0;
        return false;
    }
    bool flight=GuideShelf(i);
    if (j<1 || !alive[j] || team[j]==team[i]) return flight;
    float d=D(pos[i],pos[j]);
    bool visible=Visible(i,j);
    if (!flight && ImmediateThreat(i,j,d,visible))
    {
        act[i].escapeUntil=job6[i].shortUntil=0.0;
        return false;
    }
    bool stuck=!flight && now>=act[i].escapeUntil && WatchProgress(i,j);
    if (stuck)
    {
        if (g_CvarDebug.BoolValue) Record("loop uid=%d state=%s enemy=%d z=%.0f",GetClientUserId(i),b[i].state,j,pos[i][2]);
        float dest[3];
        bool below=pos[i][2]-pos[j][2]>63.0;
        bool sniper=role[i]==TFClass_Sniper && !act[i].summon && !mainBoss[i];
        if (!sniper && (below || act[i].stalls%2==0) && ShelfExit(i,j))
        {
            flight=true;
            act[i].stepAway=b[i].dropUntil;
        }
        else if (FiringLane(i,j,sniper ? LANE_SNIPER : LANE_BREAK,dest))
        {
            act[i].escapeTo=dest;
            act[i].escapeUntil=now+Clamp(1.15+D(pos[i],dest)/235.0,1.5,4.6);
        }
        else if (Detour(i))
        {
            act[i].escapeTo=tac[i].edgeWaypoint;
            tac[i].evadeUntil=0.0;
            act[i].escapeUntil=now+1.32;
        }
        else if (!ShortStep(i,j))
        {
            b[i].unstuck=now+0.63;
            b[i].side=b[i].stride;
            return false;
        }
        act[i].recoveries++;
    }
    if (!flight && act[i].escapeUntil<=now) return false;
    bool small=job6[i].shortUntil>now;
    if (!flight && (D(pos[i],act[i].escapeTo)<(small ? 14.0 : 53.0) || Harm(act[i].escapeTo) || (visible && d<238.0 && FloatAbs(pos[i][2]-pos[j][2])<75.0)
        || b[i].defend>now || cap[i].charging || (role[i]==TFClass_Medic && !act[i].summon && !mainBoss[i] && revives)))
    {
        act[i].escapeUntil=job6[i].shortUntil=0.0;
        return false;
    }
    b[i].keys=b[i].locked=b[i].weapon=0;
    act[i].focus=0;
    Attack(i,j,d,visible,mainBoss[i] || act[i].summon);
    if (mainBoss[i] && cap[i].ams && ready)
    {
        BossData cfg=FF2R_GetBossData(i);
        if (cfg) Rage(i,cfg,d,false);
    }
    if (!flight && small)
    {
        if (job6[i].low) b[i].keys|=IN_DUCK;
        b[i].jumpEnd=0.0;
        Drive(i,Yaw(pos[i],job6[i].shortDest),0.43);
        Label(i,"short-step");
    }
    else if (!flight)
    {
        Move(i,act[i].escapeTo,24.0);
        Label(i,"loop-flank");
    }
    return true;
}

// Per-player recovery. Avoid sending the entire team away from a ramp
// because one player reached a corner at the wrong angle.
void RememberBlock(int i)
{
    if (now-sense[i].cornerAt>3.8 || D(pos[i],sense[i].corner)>240.0)
    {
        sense[i].corner=pos[i];
        sense[i].blocks=0;
    }
    sense[i].cornerAt=now;
    sense[i].blocks++;
    int e=navEdge[i];
    if (e && edgeKind[e]!=TRANSIT)
    {
        int slot=sense[i].cursor;
        sense[i].oldEdge[slot]=e;
        sense[i].forget[slot]=now+6.0;
        sense[i].cursor=(slot+1)%4;
    }
}
bool CostlyEdge(int i,int e)
{
    if (i<1 || !sense[i].blocks) return false;
    for (int n;n<4;n++)
        if (sense[i].oldEdge[n]==e && sense[i].forget[n]>now) return true;
    return false;
}
bool OnMarker(int i)
{
    for (int k;k<revives;k++)
    {
        float p[3];
        if (ObjPos(markers[k],p) && D(pos[i],p)<103.0) return true;
    }
    return false;
}
bool TakePass(int i,bool near)
{
    float best=-NEVER,base=Yaw(NULL_VECTOR,b[i].move);
    if (D2(NULL_VECTOR,b[i].move)<5.0) base=b[i].avoidYaw;
    if (b[i].target>0 && near) base=Yaw(pos[i],pos[b[i].target]);
    float goal[3];
    int sign=sense[i].usualSide==1 ? -1 : 1;
    for (int k;k<16;k++)
    {
        if (k>=6 && OutOfTime()) break;
        float p[3],q[3],turn=float(k%2 ? -sign : sign)*(1.09+float(k/2%4)*0.52);
        float len=near ? (k<8 ? 112.0 : 79.0) : (k<8 ? 282.0 : 154.0);
        Offset(pos[i],base+turn,len,p);
        if (!Floor(p,q,70.0) || LiftOnLine(pos[i],q)>=0 || (!LineWalk(pos[i],q) && !SlopePath(pos[i],q,true))) continue;
        if (!mainBoss[i] && !Safe(i,pos[i],q,160.0)) continue;
        float score=len+Cosine(turn)*41.0+(k%2 ? 0.0 : 34.0);
        if (sense[i].badBy>now && D(q,sense[i].bad)<135.0) score-=380.0;
        int j=b[i].target;
        if (j>0 && alive[j])
        {
            float v[3];
            v=q; v[2]+=60.0;
            if (Sight(v,eye[j])) score+=60.0;
            score+=Clamp((D(pos[i],pos[j])-D(q,pos[j]))*0.48,-80.0,80.0);
        }
        if (score>best) { best=score; goal=q; sense[i].usualSide=turn>0.0 ? 1 : -1; }
    }
    if (best<=-NEVER) return false;
    sense[i].bad=sense[i].pass=goal;
    sense[i].badBy=now+7.0;
    sense[i].passBy=now+Clamp(0.42+D(pos[i],goal)/205.0,0.7,2.1);
    sense[i].pinnedAt=0.0;
    sense[i].exits++;
    if (near) sense[i].markerMoves++;
    b[i].unstuck=b[i].edgeUntil=b[i].roamUntil=tac[i].evadeUntil=act[i].advanceUntil=0.0;
    b[i].jumpEnd=0.0;
    nextPlan[i]=0.0;
    navEdge[i]=remain[i]=pathGoal[i]=0;
    pathOK[i]=false;
    return true;
}
bool RouteRecovery(int i)
{
    if (fight[i].clearBy>now || !grounded[i] || !b[i].controlled || inFlight[i] || cap[i].charging || b[i].dropUntil>now ||
        tac[i].vaultUntil>now || b[i].defend>now || sense[i].jumpMode || Harm(pos[i]) ||
        WorkshopBot(i) || (!mainBoss[i] && !act[i].summon && role[i]==TFClass_Medic) ||
        sense[i].supportUntil>now || act[i].escapeUntil>now || job6[i].climbEnd>now)
    {
        sense[i].passBy=0.0;
        return false;
    }
    int j=b[i].target;
    if (j>0 && alive[j] && D(pos[i],pos[j])<154.0 && Visible(i,j))
    {
        sense[i].passBy=0.0;
        return false;
    }
    if (sense[i].passBy>now && (D(pos[i],sense[i].pass)<35.0 || Harm(sense[i].pass))) sense[i].passBy=0.0;
    if (sense[i].passBy<=now && sense[i].nextPass<=now)
    {
        bool byMarker=mainBoss[i] && revives && D2(speed[i],NULL_VECTOR)<52.0 && OnMarker(i);
        if (!byMarker) sense[i].pinnedAt=0.0;
        else if (!sense[i].pinnedAt) sense[i].pinnedAt=now;
        bool jam=byMarker && (now-b[i].progress>0.42 || now-sense[i].pinnedAt>0.48);
        if (!jam && !(sense[i].blocks>=3 && now-sense[i].cornerAt<0.7 && D(pos[i],sense[i].corner)<243.0)) return false;
        sense[i].nextPass=now+1.65;
        if (!TakePass(i,jam)) return false;
        sense[i].blocks=1;
    }
    if (sense[i].passBy<=now) return false;
    Steer(i,sense[i].pass,17.0);
    Label(i,"route-around");
    return true;
}

// Move through a constriction along the centreline, compensating for
// lateral inertia. Do not run the wide obstacle fan inside a 64 HU door.
void CentreLane(int i,float yaw,float offset,float scale)
{
    float lateral=Along(speed[i],yaw+1.570796);
    float steer=Clamp((offset-lateral*0.085)*0.033,-1.15,1.15);
    Drive(i,yaw+steer,scale);
}
bool MineDoor(int i)
{
    if (!mineMap || trek[i].outside || now-trek[i].first>19.0 || !grounded[i]) return false;
    float x=pos[i][0],y=pos[i][1],z=pos[i][2];
    if (trek[i].spawn[0]>0.0 || trek[i].spawn[2]>132.0 || x>=55.0 || x< -492.0 || y<65.0 || y>965.0 || z<48.0 || z>115.0)
    {
        if (x>53.0) trek[i].outside=true;
        return false;
    }
    float p[3]={-162.0,480.0,65.0};
    float error=480.0-y;
    float dx=p[0]-x;
    if (x< -86.0 && FloatAbs(error)>5.0)
    {
        if (x> -159.0 && FloatAbs(error)>49.0) { p[0]=-195.0; dx=p[0]-x; }
        if (Clearance(pos[i],p,12.0,81.0)>0.98)
        {
            float limit=Clamp(0.75/MaxF(0.075,g_CvarTick.FloatValue),3.0,7.5);
            float vx=dx*limit-speed[i][0]*0.14;
            float vy=error*limit-speed[i][1]*0.14;
            Drive(i,ArcTangent2(vy,vx),Clamp(SquareRoot(vx*vx+vy*vy)/g_CvarMoveSpeed.FloatValue,0.035,0.84));
        }
        else Steer(i,p);
    }
    else
    {
        if (x>=-86.0 && FloatAbs(error)>58.0) { Steer(i,p); return true; }
        p[0]=78.0;
        float vx=x< -73.0 ? 187.0 : 255.0;
        float vy=Clamp(error*5.8-speed[i][1]*0.16,-125.0,125.0);
        Drive(i,ArcTangent2(vy,vx),SquareRoot(vx*vx+vy*vy)/g_CvarMoveSpeed.FloatValue);
    }
    p[2]=eye[i][2];
    Aim(i,p);
    b[i].jumpEnd=0.0;
    b[i].keys=0;
    b[i].progress=now;
    Label(i,"door-centre");
    return true;
}
int ObstacleHP(int e)
{
    if (!Entity(e)) return 0;
    char name[48];
    GetEntityClassname(e,name,sizeof(name));
    if (!StrEqual(name,"func_breakable") && !StrEqual(name,"func_breakable_surf") &&
        !StrEqual(name,"prop_physics") && !StrEqual(name,"prop_dynamic") && !StrEqual(name,"prop_dynamic_override")) return 0;
    if (HasEntProp(e,Prop_Data,"m_takedamage") && GetEntProp(e,Prop_Data,"m_takedamage")<2) return 0;
    if (Prop(e,"m_iTeamNum")>1 || Owner(e,"m_hOwnerEntity")>0) return 0;
    if (HasEntProp(e,Prop_Data,"m_iHealth")) return GetEntProp(e,Prop_Data,"m_iHealth");
    return Prop(e,"m_iHealth");
}
bool Breach(int i,float yaw,float range)
{
    if (!grounded[i] || cap[i].charging || sense[i].jumpMode || b[i].defend>now || Harm(pos[i])) return false;
    float point[3],start[3],hit[3];
    start=eye[i];
    start[2]=pos[i][2]+44.0;
    Offset(start,yaw,range,point);
    nTraces++;
    TR_TraceRayFilter(start,point,MASK_SHOT,RayType_EndPoint,NoPlayers,i);
    if (!TR_DidHit() || TR_StartSolid()) return false;
    int e=TR_GetEntityIndex();
    int health=ObstacleHP(e);
    if (health<=0) return false;
    TR_GetEndPosition(hit);
    int ref=EntIndexToEntRef(e);
    if (ref==trek[i].skip && now<trek[i].rejectBy) return false;
    float dist=D2(pos[i],hit);
    if (ref!=trek[i].frag || health<trek[i].hit)
    {
        trek[i].blockBy=now+2.65;
        trek[i].hit=health;
        trek[i].frag=ref;
        trek[i].aim=hit;
    }
    if (now>=trek[i].blockBy)
    {
        trek[i].skip=ref;
        trek[i].rejectBy=now+6.0;
        trek[i].frag=0;
        nextPlan[i]=0.0;
        return false;
    }
    int w=GetPlayerWeaponSlot(i,2);
    if (!EquippedBy(i,w) || WeaponKind(w,2)!=Melee) return false;
    if (dist>39.0)
    {
        float near[3],floorPos[3];
        Offset(pos[i],yaw,MinF(dist-26.0,75.0),near);
        if (!Floor(near,floorPos,54.0) || Harm(floorPos)) return false;
        Drive(i,yaw,dist<67.0 ? 0.5 : 0.95);
    }
    else Stop(i);
    b[i].keys=b[i].weapon=b[i].locked=0;
    b[i].jumpEnd=0.0;
    act[i].focus=0;
    shop[i].wrenchAim=false;
    Want(i,w);
    Aim(i,hit);
    if (gun[i]==w && D(eye[i],hit)<68.0 && FireReady(i,w))
    {
        b[i].keys|=IN_ATTACK;
        trek[i].blows++;
    }
    trek[i].lastDoor=now;
    Label(i,"breach");
    return true;
}
bool DoorDuty(int i)
{
    if (cap[i].charging || inFlight[i] || sense[i].jumpMode || !grounded[i]) return false;
    if (MineDoor(i)) return true;
    bool cage=mineMap && pos[i][0]>2390.0 && pos[i][0]<2560.0 && pos[i][1]>736.0 && pos[i][1]<1056.0 &&
        pos[i][2]>=51.0 && pos[i][2]<135.0;
    if (cage && Breach(i,3.141593,176.0)) return true;
    if (cage && now-trek[i].first<11.0)
    {
        float leave[3]={2290.0,956.0,64.0};
        if (LineWalk(pos[i],leave)) { Drive(i,3.141593); FaceRoute(i); Label(i,"leave-cage"); return true; }
    }
    if (trek[i].frag && now-trek[i].lastDoor<0.42)
    {
        if ((!b[i].target || D(pos[i],pos[b[i].target])>130.0) &&
            Breach(i,Yaw(pos[i],trek[i].aim),142.0)) return true;
        trek[i].frag=0;
        b[i].blocked=b[i].unstuck=nextPlan[i]=0.0;
    }
    return false;
}
// A 32 HU tread is narrower than the player's hull. Locate the vertical
// face and sample the next tread just past its lip, not two steps ahead.
bool Tread(int i,float yaw)
{
    if (now<trek[i].nextStep || !grounded[i] || inFlight[i] || cap[i].charging || b[i].defend>now ||
        sense[i].jumpMode || b[i].jumpNext>now || Harm(pos[i])) return false;
    float a[3],z[3],face[3],normal[3],p[3],land[3];
    a=pos[i];a[2]+=21.0;
    Offset(a,yaw,72.0,z);
    nTraces++;
    TR_TraceRayFilter(a,z,MASK_PLAYERSOLID,RayType_EndPoint,NoPlayers,i);
    if (!TR_DidHit() || TR_StartSolid()) return false;
    TR_GetEndPosition(face);
    TR_GetPlaneNormal(INVALID_HANDLE,normal);
    if (FloatAbs(normal[2])>0.16 || D2(face,a)>68.0) return false;
    float up=ArcTangent2(-normal[1],-normal[0]);
    if (Cosine(up-yaw)<0.78) return false;
    Offset(face,up,9.0,p);
    p[2]=pos[i][2]+37.0;
    if (!Floor(p,land,53.0)) return false;
    float height=land[2]-pos[i][2];
    if (height<19.0 || height>70.0 || !RoomAbove(pos[i],103.0)) return false;
    for (int k=0;k<2;k++)
    {
        float q[3],end[3];
        Offset(land,up+(k ? 1.570796 : -1.570796),14.0,q);
        if (!Floor(q,end,23.0) || FloatAbs(end[2]-land[2])>10.0) return false;
    }
    if (mainBoss[i] && mind[i].lastHop && now-mind[i].lastHop<2.45 &&
        D2(pos[i],mind[i].takeoff)<95.0 && pos[i][2]<mind[i].takeoff[2]+15.0)
    {
        mind[i].suppressed++;
        return false;
    }
    float edge[3];
    Offset(face,up,-8.0,edge);
    edge[2]=pos[i][2];
    if (Clearance(pos[i],edge,height+3.0,height+76.0)<0.985) return false;
    trek[i].stairBy=now+0.70;
    trek[i].stepYaw=up;
    trek[i].stepZ=land[2];
    trek[i].nextStep=now+0.34;
    trek[i].steps++;
    if (mainBoss[i]) { mind[i].lastHop=now;mind[i].takeoff=pos[i]; }
    b[i].unstuck=b[i].edgeUntil=tac[i].vaultUntil=0.0;
    Jump(i);
    b[i].keys|=IN_DUCK;
    Drive(i,up,0.67);
    Label(i,"step-up");
    return true;
}
bool StairGuide(int i)
{
    if (trek[i].stairBy<=now || cap[i].charging || inFlight[i] || Harm(pos[i])) return false;
    if (grounded[i] && (pos[i][2]>=trek[i].stepZ-5.0 || now>trek[i].stairBy-0.46))
    {
        trek[i].stairBy=0.0;
        return false;
    }
    Drive(i,trek[i].stepYaw,speed[i][2]<-30.0 ? 0.46 : 0.70);
    if (speed[i][2]>0.0 || grounded[i]) b[i].keys|=IN_DUCK;
    Label(i,"step-up");
    return true;
}

// Strong launchers in Crevice are disabled until a pressure plate fires.
// The desire to reach the upper deck survives target loss inside the pit.
int ChooseLift(int i,float height)
{
    int id=-1;
    float best=NEVER;
    for (int k;k<nPads;k++)
    {
        if (!wantsLift[k] || (trek[i].badLift==k+1 && now<trek[i].retry) || Harm(pad[k])) continue;
        float delta=pad[k][2]-pos[i][2],d=D2(pad[k],pos[i]);
        if (delta>158.0 || delta<(creviceMap && pos[i][2]<-880.0 ? -950.0 : -340.0) || d>3200.0) continue;
        if (creviceMap && pad[k][2]>-900.0) continue;
        if (!creviceMap && height>1200.0 && pushPower[k]>0.0 && pushPower[k]<400.0) continue;
        float score=d+FloatAbs(delta)*1.75;
        if (d<780.0 && Clearance(pos[i],pad[k],21.0,76.0)<0.95) score+=420.0;
        if (score<best) { id=k; best=score; }
    }
    return id;
}
bool ExitPit(int i)
{
    if (!cvPads.BoolValue || !nPads || !grounded[i] || cap[i].charging || sense[i].jumpMode || Harm(pos[i])) return false;
    bool deep=creviceMap && pos[i][2]<-880.0;
    float height;
    for (int j=1;j<=MaxClients;j++)
    {
        if (!alive[j] || team[j]==team[i] || hidden[j]) continue;
        if (D(pos[i],pos[j])<380.0 && Visible(i,j)) { trek[i].lift=0; return false; }
        height=MaxF(height,pos[j][2]-pos[i][2]);
    }
    if (!deep && (height<830.0 || deskMap)) { trek[i].lift=0; return false; }
    if (!deep && !mainBoss[i] && (b[i].defend>now || WorkshopBot(i) || role[i]==TFClass_Medic)) return false;
    if (deep && mind[i].by && WalkTurn(i)) { Brake(i);return true; }
    if (trek[i].lift>nPads) trek[i].lift=0;
    if (trek[i].lift && (now>=trek[i].committed || (trek[i].plate && now-trek[i].plate>1.15)))
    {
        trek[i].badLift=trek[i].lift;
        trek[i].retry=now+5.0;
        trek[i].lift=0;
        trek[i].missed++;
        nextPlan[i]=0.0;
    }
    if (!trek[i].lift)
    {
        int k=ChooseLift(i,height);
        if (k<0) return false;
        trek[i].lift=k+1;
        trek[i].plate=0.0;
        trek[i].committed=now+Clamp(D(pos[i],pad[k])/145.0+2.8,4.0,20.0);
        trek[i].base=pad[k][2];
        mind[i].best=NEVER;
        mind[i].closer=now;
        mind[i].railBy=0.0;
        trek[i].stuckSince=now;
        trek[i].lastMove=pos[i];
        act[i].escapeUntil=act[i].stepAway=0.0;
        nextPlan[i]=0.0;
    }
    int n=trek[i].lift-1;
    float dist=D2(pos[i],pad[n]);
    float entry[3];entry=pad[n];
    if (deep)
    {
        float left=D(pos[i],pad[n]);
        if (left+48.0<mind[i].best)
        {
            mind[i].best=left;
            mind[i].closer=now;
        }
        if (now-mind[i].closer>(dist<195.0 ? 3.6 : 2.6) && !trek[i].plate)
        {
            float a=Yaw(pos[i],pad[n]);
            mind[i].closer=now;
            trek[i].committed=now;
            if ((pos[i][2]>pad[n][2]+55.0 && RockDrop(i,a)) || BranchRoute(i,a,false) || Alternate(i,a))
            {
                bool walking=WalkTurn(i);
                Brake(i);
                return walking;
            }
        }
        if (CreviceEntry(i,n,dist,entry)) { cap[i].nextMob=now+0.35;return true; }
    }
    if (!deep && dist<118.0 && FloatAbs(pos[i][2]-pad[n][2])<52.0)
    {
        float steer[3];
        for (int a;a<2;a++) steer[a]=pad[n][a]-pos[i][a]-speed[i][a]*0.105;
        if (dist<18.0 && !trek[i].plate) trek[i].plate=now;
        if (D2(steer,NULL_VECTOR)<5.0) Stop(i);
        else Drive(i,Yaw(NULL_VECTOR,steer),Clamp(D2(steer,NULL_VECTOR)/85.0,0.16,0.80));
        b[i].jumpEnd=b[i].unstuck=0.0;
        b[i].keys&=~IN_JUMP;
        b[i].progress=now;
        Label(i,"pad-hold");
    }
    else
    {
        if (D(pos[i],trek[i].lastMove)>89.0)
        {
            trek[i].stuckSince=now;
            trek[i].lastMove=pos[i];
        }
        else if (now-trek[i].stuckSince>3.15) trek[i].committed=now;
        if (Plan(i,entry)) Follow(i,entry,0.0);
        else Steer(i,entry);
        Label(i,"pad-priority");
    }
    cap[i].nextMob=now+0.35;
    return true;
}
bool LiftAir(int i)
{
    if (!trek[i].lift || grounded[i]) return false;
    if (trek[i].lift<=nPads && D2(pos[i],pad[trek[i].lift-1])<175.0 &&
        (speed[i][2]>460.0 || (trek[i].plate && speed[i][2]>0.0 && pos[i][2]-trek[i].base>150.0)))
    {
        trek[i].launches++;
        trek[i].lift=0;
        trek[i].riseBy=now+5.0;
        cap[i].nextMob=now+1.0;
    }
    return trek[i].riseBy>now;
}
// A landing requires space above it and a supporting rim. Use the target's
// actual platform as fallback when a linear intercept would overshoot it.
bool Platform(const float probe[3],float out[3],float depth)
{
    if (!Floor(probe,out,depth) || Clearance(out,out,3.0,82.0)<0.99) return false;
    float sample[3],p[3];
    for (int k;k<4;k++)
    {
        Offset(out,1.5707963*float(k),28.0,sample);
        if (!Floor(sample,p,32.0) || FloatAbs(p[2]-out[2])>22.0) return false;
    }
    return true;
}
float VerticalPull(int i)
{
    float g=svGravity ? svGravity.FloatValue : 800.0;
    if (HasEntProp(i,Prop_Data,"m_flGravity"))
    {
        float scale=GetEntPropFloat(i,Prop_Data,"m_flGravity");
        if (scale>0.0) g*=scale;
    }
    return Clamp(g,1.0,16000.0);
}
float DescentTime(float vz,float height,float pull)
{
    // Later of the two ballistic roots, valid on the way down.
    float disc=vz*vz+2.0*pull*height;
    if (disc<0.0) return -1.0;
    return (vz+SquareRoot(disc))/pull;
}
bool AirGoal(int i,int j,float out[3])
{
    if (j<1 || !alive[j] || !grounded[j] || hidden[j] || !Visible(i,j)) return false;
    float t=DescentTime(speed[i][2],pos[i][2]-pos[j][2],VerticalPull(i));
    if (t<0.0) return false;
    t=Clamp(t,0.06,1.35);
    if (D2(pos[i],pos[j])>MaxF(300.0,t*(D2(speed[i],NULL_VECTOR)+470.0))) return false;
    float lead[3],probe[3];
    lead=speed[j];lead[2]=0.0;
    ScaleVector(lead,MinF(t,365.0/MaxF(GetVectorLength(lead),1.0)));
    for (int k;k<3;k++)
    {
        probe=pos[j];
        for (int a;a<2;a++) probe[a]+=lead[a]*(1.0-0.5*float(k));
        if (Platform(probe,out,53.0) && FloatAbs(out[2]-pos[j][2])<48.0 &&
            (k==2 || LineWalk(pos[j],out,400.0))) return true;
    }
    return false;
}
bool DeckEdge(int i,float out[3])
{
    // A launched player must clear the shaft before steering onto the lip.
    float p[3];
    p=pos[i];
    if (creviceMap) p[2]=175.0;
    for (int k;k<8;k++)
    {
        float q[3];
        Offset(p,(float((k+i)%8))*0.785398,creviceMap ? 292.0 : 156.0,q);
        if (Platform(q,out,creviceMap ? 294.0 : 520.0) && out[2]<pos[i][2] &&
            Clearance(pos[i],q,20.0,70.0)>0.97) return true;
    }
    return false;
}
void AirCourse(int i)
{
    if (grounded[i])
    {
        trek[i].riseBy=trek[i].dropBy=trek[i].guideBy=0.0;
        return;
    }
    if (cap[i].charging || sense[i].jumpMode || tac[i].vaultUntil>now || trek[i].stairBy>now ||
        shop[i].exitBy>now || fight[i].clearBy>now || act[i].stepAway>now) return;
    bool launch=trek[i].riseBy>now;
    if (launch && creviceMap && pos[i][2]<126.0 && speed[i][2]>0.0)
    {
        // Stay in the shaft. Drifting into an underside loses the impulse.
        if (D2(speed[i],NULL_VECTOR)>65.0) Drive(i,Yaw(speed[i],NULL_VECTOR),0.45);
        else Stop(i);
        Label(i,"pad-rise");
        return;
    }
    if (!launch && !mainBoss[i] && !inFlight[i] && now-b[i].airAt<0.46) return;
    if (now-b[i].airAt<0.21 && !launch) return;
    int j=b[i].target;
    float goal[3];
    bool target=(!launch || trek[i].guideBy<=now) && mainBoss[i] && j>0 && !invuln[j] && AirGoal(i,j,goal);
    if (!target && !launch && !inFlight[i] && speed[i][2]>0.0) return;
    if (!target && launch && trek[i].guideBy<=now && !OutOfTime() && DeckEdge(i,goal))
    {
        trek[i].landing=goal;
        trek[i].guideBy=now+0.74;
    }
    if (!target && trek[i].guideBy>now && !Harm(trek[i].landing)) goal=trek[i].landing;
    else if (!target)
    {
        float p[3];p=pos[i];
        if (speed[i][2]>90.0 || !Platform(p,goal,690.0)) return;
        float soon[3],future[3];
        for (int k;k<3;k++) soon[k]=goal[k]+(k<2 ? speed[i][k]*0.25 : 0.0);
        if (D2(speed[i],NULL_VECTOR)>110.0 && Platform(soon,future,60.0))
        {
            if (!mainBoss[i] && !launch) return;
            goal=future;
        }
        else if (!mainBoss[i] && !launch && D2(speed[i],NULL_VECTOR)<110.0) return;
    }
    float h=pos[i][2]-goal[2],vz=speed[i][2];
    if (h< -30.0 && vz<=0.0) return;
    float t=Clamp(DescentTime(vz,h,VerticalPull(i)),0.13,1.1);
    float correction[3];
    for (int a;a<2;a++) correction[a]=goal[a]-pos[i][a]-speed[i][a]*t;
    float err=D2(correction,NULL_VECTOR);
    if (err>14.0) Drive(i,Yaw(NULL_VECTOR,correction),Clamp(err/105.0,0.24,1.0));
    else Stop(i);
    trek[i].guided++;
    if (!mainBoss[i] || !cap[i].down || vz>45.0 || h<105.0 || now-b[i].airAt<trek[i].downDelay+0.13 ||
        Cond(i,TFCond_Dazed) || Harm(pos[i])) return;
    if (trek[i].downGravity<=0.0 || trek[i].downSpeed<=0.0) return;
    float pull=(svGravity ? svGravity.FloatValue : 800.0)*trek[i].downGravity;
    if (pull<1.0) return;
    float fall=DescentTime(-trek[i].downSpeed,h,pull),p[3],floorPos[3];
    if (fall<=0.0 || fall>1.1) return;
    p=goal;
    for (int a;a<2;a++) p[a]=pos[i][a]+speed[i][a]*fall;
    if (D2(p,goal)>105.0 || !Platform(p,floorPos,55.0) || FloatAbs(floorPos[2]-goal[2])>48.0 ||
        Clearance(pos[i],floorPos,6.0,74.0)<0.97) return;
    if (now>=trek[i].dropBy) trek[i].down++;
    trek[i].dropBy=now+0.16;
    b[i].keys=(b[i].keys&~(IN_ATTACK|IN_ATTACK2|IN_JUMP))|IN_DUCK;
    act[i].focus=0;
    b[i].jumpEnd=0.0;
    if (!b[i].aim) b[i].look[1]=RadToDeg(Yaw(pos[i],goal));
    b[i].aim=true;
    b[i].look[0]=78.0;
    Label(i,"weighdown");
}
bool UnderGun(int i)
{
    if (now-b[i].lastHurt<0.62) return true;
    for (int k;k<sentries;k++)
    {
        float p[3];
        int e=EntRefToEntIndex(sentry[k]);
        if (!ObjPos(sentry[k],p) || Prop(e,"m_iTeamNum")==team[i] || Prop(e,"m_bDisabled") ||
            Prop(e,"m_bBuilding") || Prop(e,"m_iAmmoShells",1)<=0 || D(pos[i],p)>1110.0) continue;
        p[2]+=35.0;
        if (Sight(eye[i],p,e)) return true;
    }
    return false;
}
bool JumpWorth(int i,int j,float d,float dz,bool retreat)
{
    if (trek[i].lift || trek[i].stairBy>now || trek[i].riseBy>now || (creviceMap && pos[i][2]<-890.0 && nPads)) return false;
    if (retreat) return true;
    if (dz< -95.0 || dz>805.0 || (d<350.0 && dz<93.0)) return false;
    if (dz<110.0 && d<1520.0 && b[i].blocked<=now && Visible(i,j)) return false;
    if (dz<145.0 && UnderGun(i)) return false;
    return true;
}

// One ring buffer per player. Measuring path length alone rewards pacing
// back and forth. Keep the window through jumps and through target changes.
bool Circling(int i,bool vertical)
{
    if (now<mind[i].next) return false;
    if (now-mind[i].next>1.3) mind[i].count=0;
    mind[i].next=now+0.26;
    int at=mind[i].cursor;
    breadcrumbs[i][at]=pos[i];
    mind[i].cursor=(at+1)%13;
    if (mind[i].count<13) mind[i].count++;
    int samples=vertical ? 8 : 12;
    if (mind[i].count<=samples) return false;
    float total,far,net;
    bool repeated;
    for (int k=1;k<=samples;k++)
    {
        int n=(at+13-k)%13;
        float step=D(breadcrumbs[i][n],breadcrumbs[i][(n+1)%13]);
        if (step>520.0) { mind[i].count=1; return false; }
        total+=step;
        net=D(pos[i],breadcrumbs[i][n]);
        if (net<95.0 && far>110.0 && k>=5) repeated=true;
        far=MaxF(far,net);
    }
    return far<96.0 || repeated || (total>226.0 && net<MinF(256.0,total*0.34));
}
void ClearDetour(int i)
{
    mind[i].by=mind[i].down=0.0;
    mind[i].hops=0;
    mind[i].count=0;
    mind[i].armed=now+0.62;
    ClearWorkshopRoute(i);
    act[i].stepAway=b[i].dropUntil=act[i].escapeUntil=0.0;
    act[i].began=0.0;
}
void CommitTurn(int i,const float p[3],bool drop)
{
    RememberBlock(i);
    ClearDetour(i);
    fight[i].clearBy=0.0;
    mind[i].attempts++;
    mind[i].origin=pos[i];
    mind[i].dest=p;
    mind[i].by=now+Clamp(1.4+D2(p,pos[i])/170.0,2.1,4.8);
    if (drop)
    {
        mind[i].down=now+1.55;
        b[i].landing=p;
    }
    b[i].jumpEnd=0.0;
    b[i].roamUntil=0.0;
    job6[i].shortUntil=0.0;
}
// Do not credit a plan simply for being selected.
bool TurnFinished(int i)
{
    float shift=D2(pos[i],mind[i].origin);
    bool changed=FloatAbs(pos[i][2]-mind[i].origin[2])>67.0;
    bool arrived=D(pos[i],mind[i].dest)<54.0;
    bool out=grounded[i] && ((arrived && (changed || shift>115.0)) ||
        (!mind[i].hops && shift>235.0 && D(pos[i],mind[i].dest)<D(mind[i].origin,mind[i].dest)-135.0));
    if (!out && now<mind[i].by && !Harm(mind[i].dest)) return false;
    if (out) mind[i].verified++;
    else mind[i].failed++;
    mind[i].badYaw=Yaw(mind[i].origin,mind[i].dest);
    if (!out && mind[i].hops>0 && mind[i].hops<=sizeof(branchPath[]))
    {
        int n=branchPath[i][mind[i].hops-1];
        if (n>0 && n<=nodes) mind[i].badYaw=Yaw(pos[i],centre[n]);
    }
    mind[i].avoid=now+(out ? 4.0 : 10.0);
    ClearDetour(i);
    return true;
}
bool WalkTurn(int i)
{
    if (!mind[i].by || TurnFinished(i)) return false;
    if (mind[i].hops) return FollowBranch(i);
    if (mind[i].down>now)
    {
        act[i].stepAway=b[i].dropUntil=mind[i].down;
        float delta[3];
        for (int k;k<2;k++) delta[k]=mind[i].dest[k]-pos[i][k]-speed[i][k]*0.13;
        Drive(i,Yaw(NULL_VECTOR,delta),Clamp(D2(delta,NULL_VECTOR)/123.0,0.15,0.87));
        Label(i,"rock-down");
    }
    else
    {
        Move(i,mind[i].dest,21.0);
        Label(i,"new-route");
    }
    if (!(b[i].keys&IN_ATTACK)) FaceRoute(i);
    return true;
}
// Descend from a small outcrop only when both the lip and landing are
// clear. A ceiling, a narrow pillar or an unconfirmed void is a rejection.
bool RockDrop(int i,float a)
{
    float depth=mainBoss[i] ? 322.0 : 165.0;
    for (int n;n<10;n++)
    {
        if (n>1 && OutOfTime()) break;
        float yaw=a+float((n+1)/2)*(n%2 ? 0.64 : -0.64);
        float p[3],q[3],land[3],middle[3];
        Offset(pos[i],yaw,n<6 ? 172.0 : 116.0,p);
        if (Clearance(pos[i],p,16.0,82.0)<0.995 || !Floor(p,land,depth) ||
            pos[i][2]-land[2]<54.0 || Clearance(land,p,4.0,82.0)<0.995) continue;
        Offset(pos[i],yaw,D2(pos[i],p)*0.54,q);
        if (!Floor(q,middle,depth) || middle[2]+32.0<land[2] ||
            !Platform(land,q,25.0) || LiftOnLine(pos[i],land)>=0) continue;
        CommitTurn(i,land,true);
        return true;
    }
    return false;
}
bool Alternate(int i,float base)
{
    float dest[3],best=-NEVER;
    int bias=(i+mind[i].attempts)%2 ? 1 : -1;
    for (int k;k<12;k++)
    {
        if (k>1 && OutOfTime()) break;
        float arc=1.05+0.44*float((k/2)%6);
        float yaw=base+arc*float(k%2 ? -bias : bias);
        float p[3],q[3];
        float radius=k<6 ? 373.0 : 215.0;
        if (mind[i].avoid>now && Cosine(yaw-mind[i].badYaw)>0.82) continue;
        Offset(pos[i],yaw,radius,p);
        p[2]+=59.0;
        if (!Floor(p,q,123.0) || LiftOnLine(pos[i],q)>=0 ||
            (!LineWalk(pos[i],q) && !SlopePath(pos[i],q,true))) continue;
        float score=radius+1.8*(q[2]-pos[i][2]);
        for (int n=0;n<mind[i].count;n+=3)
            if (D(q,breadcrumbs[i][n])<129.0) score-=180.0;
        if (score>best) { best=score; dest=q; }
    }
    if (best==-NEVER) return false;
    CommitTurn(i,dest,false);
    return true;
}
bool CourseChange(int i)
{
    int j=b[i].target;
    bool enemy=j>0 && j<=MaxClients && alive[j] && team[j]!=team[i];
    bool height=enemy && FloatAbs(pos[j][2]-pos[i][2])>99.0;
    if (mind[i].by && mind[i].down>now && WorkshopBot(i) && b[i].defend<=now) return true;
    bool busy=sense[i].jumpMode!=0 || cap[i].charging!=0 || fight[i].trackArc ||
        fight[i].blastUntil>now || b[i].defend>now || shop[i].wrenchAim || Harm(pos[i]) ||
        trek[i].riseBy>now || inFlight[i] || tac[i].vaultUntil>now ||
        (role[i]==TFClass_Medic && !mainBoss[i] && (b[i].job || revives || sense[i].medicFallBack>now)) ||
        WorkshopBot(i) || (sense[i].supportUntil>now && !height) ||
        (enemy && !height && D(pos[i],pos[j])<270.0 && Visible(i,j)) ||
        (act[i].lastDamage>0.0 && now-act[i].lastDamage<1.2);
    if (busy)
    {
        if (mind[i].by) ClearDetour(i);
        mind[i].count=mind[i].longSize=0;
        return false;
    }
    if (mind[i].by) return WalkTurn(i);
    if (!mainBoss[i] && (b[i].supply && job6[i].shopping>now)) return false;
    if (!mainBoss[i] && !height && (role[i]==TFClass_Heavy || role[i]==TFClass_Sniper) &&
        (b[i].keys&IN_ATTACK) && enemy && Visible(i,j)) return false;
    bool loop=Revisit(i);
    if (now<mind[i].armed || (!loop && !Circling(i,height)) || !grounded[i] ||
        (!mainBoss[i] && !b[i].walk && b[i].blocked<=now) || act[i].stepAway>now) return false;
    float heading=D2(b[i].move,NULL_VECTOR)>1.0 ? Yaw(NULL_VECTOR,b[i].move) : DegToRad(pilot[i].facing[1]);
    if (height && Visible(i,j)) heading=Yaw(pos[i],pos[j]);
    mind[i].armed=now+0.66;
    bool up=height && pos[j][2]>pos[i][2];
    if ((height && !up && RockDrop(i,heading)) || BranchRoute(i,heading,up) ||
        Alternate(i,heading) || RockDrop(i,heading+3.14))
        return WalkTurn(i);
    RememberBlock(i);
    ClearWorkshopRoute(i);
    b[i].unstuck=now+0.65;
    b[i].roamUntil=0.0;
    return false;
}

// Build more than one frontier even when the map has no NAV. Each seed
// must pass floor and hull checks. TrailNode verifies walkable connections.
void SampleAtlas()
{
    int count=boxes+kits;
    if (!count || fileNodes || nodes>=MAX_GROWTH-24 || atlasIndex>=count*46) return;
    int start=nTraces;
    for (int k;k<3 && nTraces-start<38 && !OutOfTime();k++)
    {
        int n=atlasIndex%count,pass=atlasIndex/count;
        atlasIndex++;
        float a[3],q[3],p[3];
        if (!ObjPos(n<boxes ? ammo[n] : meds[n-boxes],a)) continue;
        Offset(a,float(pass+n*11)*2.399963,pass ? 185.0+float((pass-1)/8)*155.0 : 0.0,p);
        if (pass) p[2]+=(pass%3==0 ? 462.0 : 65.0);
        if (!Floor(p,q,pass ? 685.0 : 147.0) || Clearance(q,q,4.0,82.0)<0.99) continue;
        int old=nodes;
        TrailNode(q);
        if (nodes>old) atlasAdded++;
    }
}

// Longer routes can return to the same corner outside the short window.
// Persist only physical locations, never a target's hidden coordinates.
bool Revisit(int i)
{
    if (now<mind[i].longNext) return false;
    if (now-mind[i].longNext>2.1) mind[i].longSize=0;
    mind[i].longNext=now+0.89;
    bool far;
    int idx=mind[i].longAt;
    bool repeat;
    for (int n=1;n<=mind[i].longSize;n++)
    {
        float d=D(pos[i],pastTurn[i][(idx+15-n)%15]);
        if (d>335.0) far=true;
        if (n>=5 && far && d<116.0) repeat=true;
    }
    pastTurn[i][idx]=pos[i];
    mind[i].longAt=(idx+1)%15;
    if (mind[i].longSize<15) mind[i].longSize++;
    if (repeat) mind[i].longSize=1;
    return repeat;
}
// Bounded directed flood, independent of A*'s path cache. Retain the
// chosen sequence through reassessment. Never cross a blocked connector
// simply because the Euclidean distance to a higher floor is small.
bool BranchRoute(int i,float bearing,bool up)
{
    if (nodes<4 || OutOfTime()) return false;
    int src=Nearest(pos[i],220.0);
    if (!src || !head[src]) return false;
    int count=1,winner=-1;
    int q[192],prev[192];
    float lengths[192],heading[192],best=-NEVER;
    q[0]=src;
    branchSerial++;
    branchStamp[src]=branchSerial;
    int checked;
    for (int k;k<count && count<sizeof(q);k++)
    {
        if ((k%12==0 && OutOfTime()) || checked>810) break;
        int node=q[k];
        for (int e=head[node];e && count<sizeof(q);e=linkNext[e])
        {
            if (++checked>810) break;
            int n=linkTo[e];
            if (branchStamp[n]==branchSerial || edgeKind[e]!=WALK || linkBlock[e]>now ||
                avoidNode[n]>now || CostlyEdge(i,e) || !head[n] || flags[n]&0x80 ||
                (team[i]==2 && tfFlags[n]&0x8000) || (team[i]==3 && tfFlags[n]&0x10000)) continue;
            float dist=lengths[k]+cost[e];
            if (dist>1640.0 || (k==0 && D(centre[n],pos[i])>635.0)) continue;
            float a=k==0 ? Yaw(pos[i],centre[n]) : heading[k];
            if (mind[i].avoid>now && Cosine(a-mind[i].badYaw)>0.86 && !k) continue;
            branchStamp[n]=branchSerial;
            q[count]=n;prev[count]=k;lengths[count]=dist;heading[count]=a;
            int id=count++;
            float shift=D2(pos[i],centre[n]);
            if (shift<266.0 || Harm(centre[n])) continue;
            float dz=Clamp(centre[n][2]-pos[i][2],-260.0,390.0);
            float value=MinF(shift,865.0)-0.22*dist+(up ? dz*2.82 : dz*0.38);
            if (Cosine(a-bearing)>0.81) value-=249.0;
            if (visited[n] && now-visited[n]<6.0) value-=245.0;
            if (value>best) { best=value;winner=id; }
        }
    }
    if (winner<1) return false;
    int at=winner,len;
    while (at>0 && len<sizeof(branchPath[]))
    {
        branchPath[i][len++]=q[at];
        at=prev[at];
    }
    if (at>0) return false;
    CommitTurn(i,centre[q[winner]],false);
    mind[i].multi++;
    mind[i].hops=len;
    mind[i].by=now+Clamp(lengths[winner]/190.0+1.4,3.5,8.8);
    mind[i].limit=now+2.05;
    mind[i].nearest=NEVER;
    return true;
}
bool FollowBranch(int i)
{
    while (mind[i].hops)
    {
        int n=branchPath[i][mind[i].hops-1];
        if (n<=0 || n>nodes || avoidNode[n]>now || Harm(centre[n])) break;
        float d=D(pos[i],centre[n]);
        if (d<48.0 && FloatAbs(pos[i][2]-centre[n][2])<29.0)
        {
            mind[i].hops--;
            mind[i].nearest=NEVER;
            continue;
        }
        if (d+31.0<mind[i].nearest)
        {
            mind[i].nearest=d;
            mind[i].limit=now+2.05;
        }
        if (now>=mind[i].limit) break;
        if (flags[n]&1) b[i].keys|=IN_DUCK;
        Steer(i,centre[n]);
        Label(i,"branch-route");
        if (!(b[i].keys&IN_ATTACK)) FaceRoute(i);
        return true;
    }
    mind[i].by=now;
    TurnFinished(i);
    return false;
}

// Unit vector pointing out of each open side. Match positions, not
// entity numbers: opening order changes between rounds and map versions.
bool GateVector(const float point[3],float out[3])
{
    static const float openings[][4]={
        {384.0,0.0,1.0,0.0},{-352.0,0.0,-1.0,0.0},{-2144.0,384.0,0.0,-1.0},
        {1280.0,-448.0,0.0,1.0},{-3968.0,-1344.0,0.0,1.0},
        {-2368.0,-384.0,0.0,1.0},{-1356.0,2432.0,-1.0,0.0}};
    for (int k;k<sizeof(openings);k++)
    {
        if (FloatAbs(point[0]-openings[k][0])>22.0 || FloatAbs(point[1]-openings[k][1])>22.0) continue;
        out[0]=openings[k][2];out[1]=openings[k][3];out[2]=0.0;
        return true;
    }
    return false;
}
void AdjustLane(int i,const float p[3],const float v[3],const float goal[3],float lead,float scale)
{
    float cmd[3];
    for (int k;k<2;k++) cmd[k]=goal[k]-p[k]-lead*v[k];
    float err=D2(cmd,NULL_VECTOR);
    if (err<3.5) Stop(i);
    else Drive(i,Yaw(NULL_VECTOR,cmd),Clamp(err/scale,0.08,1.0));
}
bool CreviceEntry(int i,int k,float dist,float goal[3])
{
    float outward[3];
    if (!GateVector(pad[k],outward)) return false;
    float yaw=Yaw(NULL_VECTOR,outward);
    Offset(pad[k],yaw,121.0,goal);
    float floorPos[3];
    if (Floor(goal,floorPos,96.0) && FloatAbs(floorPos[2]-pad[k][2])<73.0) goal=floorPos;
    if (dist>248.0 || FloatAbs(pos[i][2]-pad[k][2])>65.0) return false;
    float rel[3];SubtractVectors(pos[i],pad[k],rel);
    float axial=GetVectorDotProduct(outward,rel);
    float side=rel[0]*outward[1]-rel[1]*outward[0];
    float lateral=side+0.077*(speed[i][0]*outward[1]-speed[i][1]*outward[0]);
    if (dist<32.0 || (axial>0.0 && axial<155.0 && FloatAbs(lateral)<6.5 && FloatAbs(side)<8.0))
    {
        if (dist<18.0 && !trek[i].plate) trek[i].plate=now;
        AdjustLane(i,pos[i],speed[i],pad[k],0.082,91.0);
        Label(i,"pad-in");
    }
    else if (axial>112.0 && FloatAbs(side)<142.0 && Clearance(pos[i],goal,14.0,79.0)>0.98)
    {
        AdjustLane(i,pos[i],speed[i],goal,0.09,110.0);
        Label(i,"pad-align");
    }
    else
    {
        float p[3],q[3];
        // A constant-radius arc clips the square corners of walled
        // shafts. Go around the OUTSIDE of the corner before turning in.
        if (mind[i].railBy<=now)
        {
            mind[i].rail=side>=0.0 ? 1.0 : -1.0;
            mind[i].railBy=now+1.42;
        }
        bool valid;
        for (int m;m<2;m++)
        {
            float sign=m ? -mind[i].rail : mind[i].rail;
            float width=118.0;
            float length=136.0;
            if (axial< -56.0 && FloatAbs(side)<102.0)
                length=MinF(axial,-102.0);
            else if (FloatAbs(side)>77.0) sign=side>=0.0 ? 1.0 : -1.0;
            if (FloatAbs(side)>77.0 && FloatAbs(side)<104.0 && axial<40.0 && axial>= -56.0)
                length=MinF(21.0,axial+48.0);
            Offset(pad[k],yaw,length,p);
            p[0]+=outward[1]*width*sign;
            p[1]-=outward[0]*width*sign;
            if (Floor(p,q,93.0) && FloatAbs(q[2]-pos[i][2])<46.0 && Clearance(pos[i],q,15.0,79.0)>0.98)
            {
                mind[i].rail=sign;
                valid=true;
                break;
            }
        }
        if (!valid)
        {
            // The rim is a 24-unit obstruction. Only vault with a
            // verified deck, clear overhead and an unobstructed arc.
            if (dist<101.0 && dist>45.0 && now-mind[i].closer>0.44 && RoomAbove(pos[i],65.0) &&
                Clearance(pos[i],pad[k],41.0,101.0)>0.99 && Clearance(pos[i],pad[k],9.0,76.0)<0.99 &&
                Floor(pad[k],q,50.0) && FloatAbs(q[2]-pos[i][2])<34.0)
            {
                Jump(i);
                b[i].keys|=IN_DUCK;
                Drive(i,Yaw(pos[i],pad[k]),0.78);
                Label(i,"pad-rail");
                return true;
            }
            return false;
        }
        AdjustLane(i,pos[i],speed[i],q,0.055,116.0);
        Label(i,"pad-around");
    }
    b[i].jumpEnd=b[i].unstuck=0.0;
    b[i].keys&=~IN_JUMP;
    FaceRoute(i);
    return true;
}
// Use two distinct door axes, not a line from the spawn to the field.
bool SpawnRoute(int i)
{
    if (!creviceMap || mainBoss[i] || team[i]!=2 || act[i].summon || mind[i].gate<0 ||
        b[i].defend>now || sense[i].jumpMode || shop[i].source || b[i].buildUntil>now ||
        now-trek[i].first>10.0 || Harm(pos[i])) return false;
    float x=pos[i][0],y=pos[i][1];
    if (!mind[i].gate)
    {
        if (y<2520.0 || y>3030.0 || x< -490.0 || x>186.0 || FloatAbs(pos[i][2]-128.0)>48.0) return false;
        mind[i].gate=1;mind[i].gateTime=now;
    }
    if (now-mind[i].gateTime>2.95 || y<1795.0 || !Safe(i,pos[i],pos[i],410.0))
    {
        mind[i].gate=-1;
        return false;
    }
    static const float pathOut[][3]={
        {-128.0,2688.0,128.0},{-128.0,2450.0,128.0},{-352.0,2304.0,128.0},
        {-352.0,2025.0,128.0},{-352.0,1836.0,96.0}};
    float q[3];int m=mind[i].gate-1;
    q=pathOut[m];
    if (D2(pos[i],q)<(m==0 ? 44.0 : (m==4 ? 16.0 : 32.0)) || (m>0 && y<q[1]))
    {
        mind[i].gateTime=now;
        if (++m==sizeof(pathOut))
        {
            mind[i].gate=-1;
            ClearWorkshopRoute(i);
            return false;
        }
        mind[i].gate=m+1;
        q=pathOut[m];
    }
    if (Harm(q) || !Safe(i,pos[i],q,345.0)) { mind[i].gate=-1;return false; }
    b[i].jumpEnd=b[i].unstuck=0.0;
    AdjustLane(i,pos[i],speed[i],q,0.066,75.0);
    FaceRoute(i);
    Label(i,"spawn-gate");
    return true;
}

// The collision-free line through the book is offset from the trigger.
// Work in absolute XY and project into the current view in OnPlayerRunCmd.
void BookAxis(int id,float p[3])
{
    p[0]=id==3 ? 900.0 : 1154.0;
    p[1]=id==3 ? -14.0 : (id==1 ? 840.0 : -840.0);
    p[2]=id==3 ? 246.0 : -32.0;
}
float BookTop(int id) { return id==3 ? 352.0 : 224.0; }
bool BookLanding(int id,float goal[3])
{
    float p[3];BookAxis(id,p);
    p[2]=BookTop(id)+12.0;
    for (int m;m<5;m++)
    {
        float q[3];q=p;
        q[0]+=id==3 ? 172.0 : float(m-2)*60.0;
        q[1]+=id==3 ? float(m-2)*65.0 : (id==1 ? -170.0 : 170.0);
        if (Platform(q,goal,34.0) && FloatAbs(goal[2]-BookTop(id))<16.0 &&
            Clearance(p,goal,3.0,77.0)>0.98) return true;
    }
    return false;
}
void BookSteer(int i,const float p[3],const float v[3],int &buttons)
{
    int id=mind[i].desk;
    if (!id || mind[i].phase<2) return;
    float q[3];BookAxis(id,q);
    buttons&=~IN_JUMP;
    if (p[2]>=BookTop(id)+2.5 || mind[i].phase>=3)
    {
        AdjustLane(i,p,v,mind[i].padGoal,0.19,82.0);
        return;
    }
    if (v[2]>50.0 || p[2]>q[2]+8.0) buttons|=IN_DUCK;
    AdjustLane(i,p,v,q,v[2]>50.0 ? 0.132 : 0.088,50.0);
}
void EndBook(int i,bool landed)
{
    if (landed) mind[i].landings++;
    else mind[i].collisions++;
    mind[i].desk=mind[i].phase=0;
    mind[i].rest=now+(landed ? 2.5 : 10.0);
    mind[i].count=0;
    if (!landed)
    {
        padRetry[i]=now+7.5;
        if (WorkshopBot(i)) trek[i].seekUntil=now;
    }
    ClearWorkshopRoute(i);
}
bool DeskPass(int i)
{
    if (!deskMap || !cvPads.BoolValue || !nPads || cap[i].charging || sense[i].jumpMode ||
        mind[i].rest>now || Harm(pos[i]) || b[i].defend>now)
    {
        mind[i].desk=mind[i].phase=0;
        return false;
    }
    int id=mind[i].desk;
    float p[3],q[3];
    if (!id)
    {
        int j=b[i].target;
        bool high=j>0 && alive[j] && pos[j][2]-pos[i][2]>112.0 && (!mainBoss[i] || Visible(i,j));
        bool engineer=WorkshopBot(i);
        bool seek=engineer && !shop[i].source && b[i].buildUntil<=now && cvHigh.BoolValue &&
            now-trek[i].first<7.2 && pos[i][2]<35.0;
        float nearest=NEVER;
        for (int k;k<nPads;k++)
        {
            if (!wantsLift[k]) continue;
            int candidate=pad[k][2]>100.0 ? 3 : (pad[k][1]>0.0 ? 1 : 2);
            BookAxis(candidate,q);
            if (D2(pad[k],q)>73.0 || FloatAbs(pad[k][2]-q[2])>58.0 || pos[i][2]<q[2]-57.0 ||
                pos[i][2]>BookTop(candidate)-22.0) continue;
            float gap=D2(q,pos[i]);
            bool direct=gap<89.0 && (speed[i][2]>110.0 || inFlight[i] || toPad[i]>now || trek[i].lift);
            if (!direct && (!grounded[i] || (!seek && !high && toPad[i]<=now) ||
                (engineer && !seek) || gap>(seek ? 1910.0 : 1250.0) || revives && role[i]==TFClass_Medic)) continue;
            if (!direct && (b[i].supply || mind[i].by || fight[i].blastUntil>now)) continue;
            if (seek && !direct && ((hadNest[i] && D2(q,lastNest[i])<590.0) || !SpreadNests(i,q,460.0)))
                gap+=425.0;
            if (gap<nearest) { id=candidate;nearest=gap; }
        }
        if (!id || !BookLanding(id,mind[i].padGoal)) return false;
        mind[i].desk=id;
        mind[i].phase=nearest<89.0 && (inFlight[i] || speed[i][2]>110.0) ? 2 : 1;
        mind[i].expires=now+Clamp(nearest/197.0+2.8,3.1,8.5);
        mind[i].padFrom=now;
        trek[i].lift=0;
        ClearWorkshopRoute(i);
    }
    BookAxis(id,p);
    if (grounded[i] && mind[i].phase==3 && pos[i][2]>=BookTop(id)-16.0)
    {
        EndBook(i,true);
        return false;
    }
    if (now>mind[i].expires || (mind[i].phase<3 && grounded[i] && !mainBoss[i] && !Safe(i,pos[i],pos[i],410.0)))
    {
        EndBook(i,false);
        return false;
    }
    if (mind[i].phase==1)
    {
        q=p;q[0]-=134.0;
        if (id==3) q[2]=230.0;
        if (D2(pos[i],p)<104.0 && (speed[i][2]>130.0 || inFlight[i]))
        {
            mind[i].phase=2;
            mind[i].expires=now+2.35;
            b[i].jumpEnd=0.0;
        }
        else if (D2(pos[i],q)<46.0 && FloatAbs(pos[i][1]-p[1])<23.0 && FloatAbs(pos[i][2]-p[2])<43.0)
        {
            mind[i].phase=2;
            mind[i].expires=now+2.35;
            b[i].jumpEnd=0.0;
        }
        else
        {
            if (now-mind[i].padFrom>2.35 && Circling(i,true))
            {
                EndBook(i,false);
                return false;
            }
            if (D2(pos[i],q)<220.0 && LineWalk(pos[i],q)) AdjustLane(i,pos[i],speed[i],q,0.083,95.0);
            else Move(i,q,12.0);
            FaceRoute(i);
            Label(i,"book-entry");
            return true;
        }
    }
    if (mind[i].phase==2 && pos[i][2]>BookTop(id)+2.5)
    {
        mind[i].phase=3;
        mind[i].passes++;
        mind[i].expires=now+2.15;
    }
    BookSteer(i,pos[i],speed[i],b[i].keys);
    FaceRoute(i);
    Label(i,mind[i].phase==3 ? "book-land" : "book-axis");
    return true;
}

// ---- Shared weapons and engagement --------------------------------------
enum Kind { None, Melee, Shot, Pistol, Rocket, Grenade, Flame, Flare, Rifle, Bow, Rotary, Syringe, Bolt, Bullets, Sticky, Medigun, Builder }
Kind Identify(const char[] name, int slot)
{
    if (StrContains(name,"medigun")>=0) return Medigun;
    if (StrContains(name,"builder")>=0 || StrContains(name,"pda")>=0) return Builder;
    if (slot==2 || StrContains(name,"tf_weapon_bat")==0 || StrContains(name,"tf_weapon_shovel")==0
        || StrContains(name,"tf_weapon_fists")==0 || StrContains(name,"tf_weapon_wrench")==0
        || StrContains(name,"tf_weapon_club")==0 || StrContains(name,"tf_weapon_sword")==0) return Melee;
    if (StrContains(name,"rocketlauncher")>=0 || StrContains(name,"particle_cannon")>=0) return Rocket;
    if (StrContains(name,"grenadelauncher")>=0 || StrContains(name,"cannon")>=0) return Grenade;
    if (StrContains(name,"pipebomb")>=0) return Sticky;
    if (StrContains(name,"flamethrower")>=0) return Flame;
    if (StrContains(name,"flaregun")>=0) return Flare;
    if (StrContains(name,"sniperrifle")>=0) return Rifle;
    if (StrContains(name,"compound_bow")>=0) return Bow;
    if (StrContains(name,"minigun")>=0) return Rotary;
    if (StrContains(name,"syringe")>=0) return Syringe;
    if (StrContains(name,"crossbow")>=0 || StrContains(name,"rescue")>=0) return Bolt;
    if (StrContains(name,"pistol")>=0 || StrContains(name,"revolver")>=0 || StrContains(name,"handgun")>=0) return Pistol;
    if (StrContains(name,"shotgun")>=0 || StrContains(name,"scattergun")>=0 || StrContains(name,"pep_brawler")>=0 || StrContains(name,"soda_popper")>=0 || StrContains(name,"sentry_revenge")>=0) return Shot;
    if (StrContains(name,"smg")>=0 || StrContains(name,"pomson")>=0 || StrContains(name,"raygun")>=0) return Bullets;
    return None;
}
Kind WeaponKind(int w, int slot)
{
    if (!Entity(w)) return None;
    char name[64];
    GetEntityClassname(w,name,sizeof(name));
    return Identify(name,slot);
}
int Ammo(int i, int idx)
{
    if (idx<0) return -1;
    if (HasEntProp(i,Prop_Data,"m_iAmmo") && idx<GetEntPropArraySize(i,Prop_Data,"m_iAmmo"))
        return GetEntProp(i,Prop_Data,"m_iAmmo",4,idx);
    if (HasEntProp(i,Prop_Send,"m_iAmmo") && idx<GetEntPropArraySize(i,Prop_Send,"m_iAmmo"))
        return GetEntProp(i,Prop_Send,"m_iAmmo",4,idx);
    return -1;
}
float Reach(Kind kind)
{
    switch (kind)
    {
        case Melee: return 96.0;
        case Shot: return 650.0;
        case Flame: return 305.0;
        case Syringe: return 465.0;
        case Rotary: return 1460.0;
        case Pistol: return 1690.0;
        case Bullets: return 1230.0;
        case Bolt: return 2080.0;
        case Flare: return 1850.0;
        case Rocket: return 2300.0;
        case Grenade: return 1150.0;
        case Sticky: return 850.0;
        case Bow: return 2300.0;
        case Rifle: return 6000.0;
    }
    return 0.0;
}
float Projectile(Kind kind, int def)
{
    switch (kind)
    {
        case Rocket: return def==127 ? 1980.0 : (def==414 ? 1540.0 : 1100.0);
        case Grenade: return def==308 ? 1513.0 : 1216.0;
        case Sticky: return 900.0;
        case Flare: return 2000.0;
        case Syringe: return 1000.0;
        case Bow: return 2400.0;
        case Bolt: return 2400.0;
    }
    return 0.0;
}
bool EquippedBy(int i,int w)
{
    if (!Entity(w)) return false;
    if (Owner(w,"m_hOwner")==i || Owner(w,"m_hOwnerEntity")==i) return true;
    if (HasEntProp(w,Prop_Data,"m_hOwnerEntity") && GetEntPropEnt(w,Prop_Data,"m_hOwnerEntity")==i) return true;
    return false;
}
int Reserve(int i,int w,int slot)
{
    int idx=Prop(w,"m_iPrimaryAmmoType",-1);
    if (idx<1 && HasEntProp(w,Prop_Data,"m_iPrimaryAmmoType")) idx=GetEntProp(w,Prop_Data,"m_iPrimaryAmmoType");
    if (idx<1 || idx>=32) idx=slot+1;
    return Ammo(i,idx);
}
float FireTime(int w)
{
    return HasEntProp(w,Prop_Send,"m_flNextPrimaryAttack") ? GetEntPropFloat(w,Prop_Send,"m_flNextPrimaryAttack") : 0.0;
}
bool FireReady(int i,int w)
{
    return FireTime(w)<=now && (!HasEntProp(i,Prop_Send,"m_flNextAttack") || GetEntPropFloat(i,Prop_Send,"m_flNextAttack")<=now);
}
// NextBot may call Weapon_Switch directly, outside the command packet.
// Only hold a weapon already in hand for the current short action.
public Action SwitchGuard(int i,int w)
{
    if (!running || !b[i].controlled || !b[i].locked || !g_CvarEnable.BoolValue || !IsClientInGame(i) || !IsPlayerAlive(i)
        || b[i].team!=GetClientTeam(i) || b[i].lockEnd<GetGameTime() || b[i].valid<GetGameTime()
        || (act[i].summon ? !cvMinions.BoolValue : (b[i].boss ? !g_CvarBossEnable.BoolValue : !g_CvarRedEnable.BoolValue))) return Plugin_Continue;
    int keep=EntRefToEntIndex(b[i].locked);
    if (!Entity(keep) || keep==w || keep!=GetEntPropEnt(i,Prop_Send,"m_hActiveWeapon") || !EquippedBy(i,keep)) return Plugin_Continue;
    if (HasEntProp(keep,Prop_Send,"m_iBuildState") && !Entity(Owner(keep,"m_hObjectBeingBuilt"))) return Plugin_Continue;
    b[i].switches++;
    return Plugin_Handled;
}
void Want(int i, int w)
{
    if (!Entity(w)) return;
    b[i].weapon=EntIndexToEntRef(w);
    if (b[i].seeking!=b[i].weapon) b[i].seeking=0;
    b[i].locked=b[i].weapon;
    b[i].lockEnd=now+Clamp(g_CvarTick.FloatValue+0.07,0.16,0.36);
}
int Magazine(int w, Kind kind)
{
    if (kind==Melee || kind==Rotary || kind==Flame || kind==Rifle || kind==Bow) return -1;
    int clip=Prop(w,"m_iClip1",-1);
    return clip==255 ? -1 : clip;
}
bool Useful(Kind kind,int clip,int reserve)
{
    if (kind==Melee) return true;
    if (kind==Builder || kind==None || kind==Medigun) return false;
    return clip>0 || reserve!=0;
}
float GunScore(Kind kind,int slot,float d,bool boss,bool active,int clip)
{
    if (kind==Melee) return d<(boss ? 126.0 : 79.0) ? 280.0 : -235.0;
    float score=(slot==0 ? 180.0 : 114.0);
    if (kind==Sticky) score-=90.0;
    if (d>Reach(kind)) score-=220.0;
    if (d<190.0 && (kind==Rocket || kind==Grenade)) score-=142.0;
    if (kind==Rifle && d<365.0) score-=120.0;
    if (clip==0) score-=100.0;
    if (active) score+=22.0;
    return score;
}
bool Jammed(int i,int w)
{
    return b[i].stallUntil>now && b[i].stalled==EntIndexToEntRef(w);
}
void Stall(int i,int ref)
{
    b[i].stalled=ref;
    b[i].stallUntil=now+4.0;
    b[i].watching=b[i].seeking=b[i].locked=0;
}
void Consider(int i,int w,int slot,float d,bool boss,int &chosen,Kind &result,float &best)
{
    if (!EquippedBy(i,w) || Jammed(i,w)) return;
    if (ShieldMeter(i,w)) { job6[i].skips++; return; }
    Kind kind=WeaponKind(w,slot);
    if (kind==None || kind==Builder || kind==Medigun) return;
    if (kind==Sticky && !boss && !act[i].summon && role[i]==TFClass_DemoMan && cvTrap && cvTrap.BoolValue &&
        Prop(w,"m_iItemDefinitionIndex")!=130) return;
    int clip=Magazine(w,kind);
    if (kind!=Melee && !Useful(kind,clip,Reserve(i,w,slot))) return;
    float score=GunScore(kind,slot,d,boss,gun[i]==w,clip);
    if (boss && job6[i].shield && kind==Pistol && d>=126.0 && d<=2250.0 && clip!=0)
        score+=d>Reach(Shot) ? 200.0 : 45.0;
    if (kind==Rifle && d<455.0 && Prop(w,"m_iItemDefinitionIndex")==526) score-=260.0;
    if (role[i]==TFClass_Engineer && kind==Pistol && d>428.0 && clip!=0) score+=108.0;
    if (score>best) { best=score; chosen=w; result=kind; }
}
Kind SelectWeapon(int i, float d, bool boss, int &chosen)
{
    if (b[i].seeking && now-b[i].seekSince>1.25 && EntRefToEntIndex(b[i].seeking)!=gun[i])
        Stall(i,b[i].seeking);
    if (boss && RushStyle(i))
    {
        int bat=GetPlayerWeaponSlot(i,2);
        int j=b[i].target;
        bool sameFloor=j>0 && FloatAbs(pos[i][2]-pos[j][2])<86.0;
        if (sameFloor && d<272.0) sense[i].chargeMelee=now+0.64;
        if (((sameFloor && (d<272.0 || (d<398.0 && sense[i].chargeMelee>now))) || sense[i].forcedRush>now)
            && EquippedBy(i,bat) && WeaponKind(bat,2)==Melee)
        {
            chosen=bat;
            if (gun[i]!=bat && job6[i].trySlot<=now && (ShieldMeter(i,gun[i]) ||
                (b[i].seeking==EntIndexToEntRef(bat) && now-b[i].seekSince>0.44)))
            {
                FakeClientCommand(i,"slot3");
                job6[i].trySlot=now+0.65;
            }
            Want(i,bat);
            if (gun[i]==bat) b[i].seeking=0;
            else if (!b[i].seeking) { b[i].seeking=b[i].weapon; b[i].seekSince=now; }
            return Melee;
        }
    }
    float best=-NEVER;
    Kind result=None;
    chosen=-1;
    int slots[3];
    for (int slot; slot<=2; slot++)
    {
        slots[slot]=GetPlayerWeaponSlot(i,slot);
        Consider(i,slots[slot],slot,d,boss,chosen,result,best);
    }
    // Custom loadouts can have several entities sharing a slot.
    if ((boss || minion[i]) && HasEntProp(i,Prop_Send,"m_hMyWeapons"))
    {
        int count=GetEntPropArraySize(i,Prop_Send,"m_hMyWeapons");
        for (int k; k<count && k<64; k++)
        {
            int w=GetEntPropEnt(i,Prop_Send,"m_hMyWeapons",k);
            if (w<=MaxClients || w==slots[0] || w==slots[1] || w==slots[2] || !Entity(w)) continue;
            Kind kind=WeaponKind(w,-1);
            int slot=kind==Melee ? 2 : (kind==Pistol ? 1 : 0);
            Consider(i,w,slot,d,boss,chosen,result,best);
        }
    }
    if (chosen<1 && EquippedBy(i,slots[2]) && WeaponKind(slots[2],2)==Melee)
    {
        chosen=slots[2];
        result=Melee;
    }
    if (chosen>0)
    {
        Want(i,chosen);
        if (boss && job6[i].shield && gun[i]!=chosen && job6[i].trySlot<=now
            && (ShieldMeter(i,gun[i]) || (b[i].seeking==b[i].weapon && now-b[i].seekSince>0.45)))
        {
            job6[i].trySlot=now+0.65;
            for (int s;s<3;s++)
                if (slots[s]==chosen) { FakeClientCommand(i,"slot%d",s+1); break; }
        }
        if (gun[i]==chosen) b[i].seeking=0;
        else if (b[i].seeking!=b[i].weapon)
        {
            b[i].seeking=b[i].weapon;
            b[i].seekSince=now;
        }
    }
    return result;
}
// A pressed button is not a hit. Require clip, reserve or next-attack progress.
bool ObserveFire(int i,int w,Kind kind)
{
    if (!Entity(w) || w!=gun[i] || kind==Bow || kind==Sticky || kind==Rotary || kind==Flame) return true;
    int ref=EntIndexToEntRef(w);
    int rounds=Magazine(w,kind);
    if (rounds<0 && kind!=Melee) rounds=Reserve(i,w,0);
    float when=FireTime(w);
    if (b[i].watching!=ref || now-b[i].shotTime>0.65 || b[i].remaining!=rounds || (rounds!=0 && when>b[i].nextFire+0.001))
    {
        if (b[i].watching==ref && (when>b[i].nextFire+0.001 || rounds<b[i].remaining)) b[i].shots++;
        b[i].watchAt=now;
        b[i].remaining=rounds;
        b[i].nextFire=when;
        b[i].watching=ref;
    }
    b[i].shotTime=now;
    if (now-b[i].watchAt<(rounds==0 ? 3.4 : 1.8)) return true;
    Stall(i,ref);
    return false;
}
void Predict(int i, int j, Kind kind, int w, float point[3])
{
    point=pos[j];
    point[2]+=Clamp((eye[j][2]-pos[j][2])*0.68,22.0,70.0);
    if (kind==Rifle || kind==Bow) point[2]=eye[j][2]+1.0;
    if (kind==Rocket && grounded[j]) point[2]=pos[j][2]+7.0;
    float v=Projectile(kind,Entity(w) ? Prop(w,"m_iItemDefinitionIndex") : 0);
    if (v>0.0 && cvBallistic && cvBallistic.BoolValue)
    {
        if (kind==Grenade || kind==Sticky)
        {
            if (PipeSolution(i,j,kind==Grenade ? (v>1350.0 ? 1500.0 : 1200.0) : v,0.0,kind==Sticky,point,false)) return;
        }
        else { LeadPoint(i,j,kind,w,point); return; }
    }
    if (v>0.0)
    {
        float t=MinF(1.15,D(eye[i],point)/v);
        for (int k; k<2; k++) point[k]+=speed[j][k]*t*0.9;
        if (!grounded[j]) point[2]+=Clamp(speed[j][2]*t-400.0*t*t,-75.0,210.0);
        if (kind==Grenade || kind==Sticky) point[2]+=360.0*t*t;
        if (kind==Syringe || kind==Flare || kind==Bolt || kind==Bow) point[2]+=100.0*t*t;
    }
    if (!Sight(eye[i],point))
    {
        point=eye[j];
        if (!Sight(eye[i],point)) point[2]-=24.0;
    }
}
Kind Attack(int i, int j, float d, bool visible, bool boss)
{
    int w;
    Kind kind=SelectWeapon(i,d,boss,w);
    if (visible) TrackFocus(i,j,kind,w);
    if (w>0 && gun[i]==w && kind!=Melee && Magazine(w,kind)==0)
    {
        // Reload is a paid ability key for some AMS bosses. Empty fire
        // lets the weapon handle its normal automatic reload in that case.
        if (!boss || (job6[i].shield && !cap[i].ams)) b[i].keys|=IN_RELOAD;
        else if (visible && !invuln[j] && (d<=Reach(kind) || (job6[i].shield && kind==Pistol && d<=2250.0))) b[i].keys|=IN_ATTACK;
        if (b[i].keys&(IN_RELOAD|IN_ATTACK)) ObserveFire(i,w,kind);
        if (visible) Aim(i,eye[j]);
        return kind;
    }
    if (!visible)
    {
        if (!boss && kind==Rifle && Cond(i,TFCond_Zoomed) && b[i].lastAlt<now)
        {
            b[i].keys|=IN_ATTACK2;
            b[i].lastAlt=now+0.6;
        }
        return kind;
    }
    float aim[3];
    if (kind==Grenade && cvBallistic && cvBallistic.BoolValue && w>0 && d>155.0)
    {
        float launch=Prop(w,"m_iItemDefinitionIndex")==308 ? 1500.0 : 1200.0;
        if (!PipeSolution(i,j,launch,0.0,false,aim,true))
        {
            fight[i].arcStop++;
            Aim(i,eye[j]);
            return kind;
        }
        fight[i].arcSolve++;
    }
    else Predict(i,j,kind,w,aim);
    Aim(i,aim);
    float effective=Reach(kind);
    if (boss && job6[i].shield && kind==Pistol) effective=2250.0;
    if (!boss && role[i]==TFClass_Engineer && kind==Pistol && d<2250.0 && b[i].supplyType!=GET_AMMO) effective=2250.0;
    if (w<=0 || w!=gun[i] || invuln[j] || d>effective) return kind;
    if (kind==Rotary && !boss && !invuln[i] && d>1220.0) return kind;
    if (kind==Melee && FloatAbs(pos[j][2]-pos[i][2])>89.0) return kind;
    if (!ObserveFire(i,w,kind)) return None;
    if (kind==Rifle && !Cond(i,TFCond_Zoomed) && (d>420.0 || Prop(w,"m_iItemDefinitionIndex")==526) && !boss)
    {
        if (b[i].lastAlt<now) { b[i].keys|=IN_ATTACK2; b[i].lastAlt=now+0.6; }
        return kind;
    }
    if (kind==Bow || kind==Sticky)
    {
        if (b[i].lastGun!=w || b[i].chargeSince==0.0) b[i].chargeSince=now;
        b[i].lastGun=w;
        if (now-b[i].chargeSince>(kind==Bow ? 0.86 : 0.22))
        {
            b[i].chargeSince=0.0;
            b[i].holdUntil=now+(kind==Bow ? 0.56 : 0.42);
            return kind;
        }
        if (b[i].holdUntil>now) return kind;
    }
    if (kind==Flame && !boss && d<185.0 && now>b[i].lastAlt && !invuln[i] && Prop(w,"m_iItemDefinitionIndex")!=594)
    {
        b[i].keys|=IN_ATTACK2;
        b[i].lastAlt=now+1.12;
    }
    else if (kind==Sticky && !boss && b[i].lastAlt<now && (!cvTrap || !cvTrap.BoolValue || Fuse(i,j,Prop(w,"m_iItemDefinitionIndex"))))
    {
        b[i].lastAlt=now+1.45;
        b[i].keys|=IN_ATTACK2;
    }
    else b[i].keys|=IN_ATTACK;
    return kind;
}
int EnemyBoss(int i, bool primaryOnly=false)
{
    float best=NEVER;
    int pick;
    for (int j=1; j<=MaxClients; j++)
    {
        if (!alive[j] || team[i]==team[j] || hidden[j] || (!mainBoss[j] && (primaryOnly || !minion[j]))) continue;
        float d=D(pos[i],pos[j]);
        if (!primaryOnly && cvTactics && cvTactics.BoolValue)
        {
            float rank=ThreatCost(i,j,d,Visible(i,j));
            if (rank<best) { best=rank; pick=j; }
            continue;
        }
        float s=d+(minion[j] ? 320.0 : 0.0);
        if (role[i]==TFClass_Engineer && !act[i].summon && !mainBoss[i] && D(pos[i],pos[j])<570.0 &&
            (FloatAbs(pos[i][2]-pos[j][2])<94.0 || Visible(i,j)))
        {
            float gap=D(pos[i],pos[j]);
            if (-4000.0+gap<best) { best=-4000.0+gap; pick=j; }
            continue;
        }
        if (invuln[j] && !primaryOnly) s+=370.0;
        if (b[i].target==j) s-=90.0;
        if (b[i].ignore==j && b[i].ignoreUntil>now && D(pos[i],pos[j])>220.0) s+=1350.0;
        if (s<best) { best=s; pick=j; }
    }
    return pick;
}
void AirPlay(int i, float d, bool elevated)
{
    if (inFlight[i] || grounded[i] || now-b[i].airAt<0.20 || speed[i][2]>165.0 || !b[i].walk) return;
    bool scout=role[i]==TFClass_Scout, wall=cap[i].wall;
    int count=cap[i].jumps;
    if (scout && count<2) count=2;
    if (wall && count<2) count=2;
    if (count>cvAir.IntValue) count=cvAir.IntValue;
    if (b[i].airPress>=count) return;
    if (wall)
    {
        float p[3];
        Offset(pos[i],ArcTangent2(b[i].move[1],b[i].move[0]),54.0,p);
        if (Clearance(pos[i],p)<0.96) { Jump(i); return; }
    }
    if (elevated || (!mainBoss[i] && (d>380.0 || (scout && d<310.0)))) Jump(i);
}
bool StrafeThreat(int i, bool isBoss)
{
    if (invuln[i]) return false;
    for (int j=1; j<=MaxClients; j++)
    {
        if (!alive[j] || grounded[j] || team[i]==team[j] || hidden[j]) continue;
        if (!isBoss && !mainBoss[j]) continue;
        float h=pos[j][2]-pos[i][2];
        if (h<25.0 || h>690.0 || D2(pos[i],pos[j])>540.0) continue;
        bool gardener=role[j]==TFClass_Soldier && ((Entity(gun[j]) && Prop(gun[j],"m_iItemDefinitionIndex")==MARKET_GARDENER_DEF) || Cond(j,TFCond_BlastJumping));
        if (!gardener && speed[j][2]>-135.0) continue;
        float t=Clamp((speed[j][2]+SquareRoot(speed[j][2]*speed[j][2]+1600.0*MaxF(h-75.0,0.0)))/800.0,0.04,0.55);
        float p[3];
        p=pos[j];
        for (int k; k<2; k++) p[k]+=(speed[j][k]-speed[i][k])*t;
        if (D2(pos[i],p)>(gardener ? 210.0 : 152.0) || !Visible(i,j)) continue;
        float yaw=ArcTangent2(speed[j][1],speed[j][0])+1.571;
        if (Cosine(yaw-Yaw(p,pos[i]))<0.0) yaw+=3.141593;
        Offset(pos[i],yaw,245.0,p);
        Steer(i,p);
        Label(i,gardener ? "dodge-gardener" : "dodge-stomp");
        return true;
    }
    return false;
}


// special_razorback_shield uses definition 200 as a durability meter.
// The real pistol is a different entity. Never score this meter as a gun.
bool ShieldMeter(int i,int w)
{
    if (!job6[i].shield || !Entity(w) || Prop(w,"m_iItemDefinitionIndex",-1)!=200) return false;
    char cls[48];
    GetEntityClassname(w,cls,sizeof(cls));
    return job6[i].offhand ? StrContains(cls,"tf_weapon_pistol")==0 : StrEqual(cls,"tf_weapon_handgun_scout_primary");
}
int GunLeft(int i)
{
    int result;
    for (int slot;slot<2;slot++)
    {
        int w=GetPlayerWeaponSlot(i,slot);
        if (!Entity(w) || ShieldMeter(i,w) || Jammed(i,w)) continue;
        Kind kind=WeaponKind(w,slot);
        if (kind==None || kind==Melee || kind==Builder || kind==Medigun) continue;
        int clip=Magazine(w,kind),ammunition=Reserve(i,w,slot);
        if (clip>0) result+=clip;
        if (ammunition>0) result+=ammunition;
    }
    return result;
}
bool BulletKind(Kind k)
{
    return k==Pistol || k==Bullets || k==Rifle || k==Rotary || k==Shot;
}
void GearProfile(int i,BossData boss)
{
    AbilityData shield=boss.GetAbility("special_razorback_shield");
    job6[i].shield=shield!=null;
    job6[i].offhand=shield && shield.GetBool("secondary");
    AbilityData wall=boss.GetAbility("special_wall_jump");
    job6[i].wallReset=wall && wall.GetBool("double",true);
    job6[i].backup=job6[i].dodge=job6[i].disarm=-1;
    if (!cap[i].ams) return;
    AbilityData a=boss.GetAbility("rage_dodge_hitscan");
    if (a) job6[i].dodge=a.GetInt("slot",-1);
    a=boss.GetAbility("rage_weapon_steal");
    if (a) job6[i].disarm=a.GetInt("slot",-1);
    a=boss.GetAbility("rage_random_slot");
    if (a)
    {
        int low=a.GetInt("low",-1),high=a.GetInt("high",low);
        char key[64];
        for (int s=low;s>=4 && s<=high && s-low<24;s++)
        {
            FormatEx(key,sizeof(key),"rage_new_weapon_%d",s);
            if (boss.GetAbility(key)) { job6[i].backup=a.GetInt("slot",-1); break; }
        }
    }
}
float GearValue(int i,int slot,float d,int left,bool seenEnemy,bool fire,bool armed)
{
    // Costs, cooldowns, flags and the final transaction are still checked by Cast.
    if (slot==job6[i].backup)
    {
        if (left<=4) return 145.0;
        if (left<16 && d>190.0) return 98.0;
        return seenEnemy && d>280.0 ? 51.0 : -1.0;
    }
    if (slot==job6[i].dodge)
    {
        if (left<=4 && hp[i]>maxHP[i]*0.34) return -1.0;
        return fire ? 125.0 : -1.0;
    }
    if (slot==job6[i].disarm)
        return armed && seenEnemy && left>6 && d<585.0 ? 86.0 : -1.0;
    return -2.0;
}

// Estimate time of intercept. A pipe receives a second 200 HU/s along
// weapon-up. The required view is below the velocity vector by atan(200/v).
float AimGravity()
{
    return svGravity && svGravity.FloatValue>0.0 ? svGravity.FloatValue : 800.0;
}
bool PipeSolution(int i,int j,float launch,float delay,bool sticky,float aim[3],bool trace)
{
    float dest[3],offset[3],at[3],aimZ=sticky ? 8.0 : 42.0;
    float g=AimGravity(),v=SquareRoot(launch*launch+40000.0);
    float travel=Clamp((D(eye[i],pos[j])-16.0)/v,0.03,1.6);
    float yaw=Yaw(eye[i],pos[j]),upAngle=ArcTangent2(200.0,launch);
    float pitch,dist,dz;
    for (int k;k<6;k++)
    {
        float co=Cosine(yaw),si=Sine(yaw);
        offset[0]=eye[i][0]+16.0*co+8.0*si;
        offset[1]=eye[i][1]+16.0*si-8.0*co;
        offset[2]=eye[i][2]-6.0;
        float t=travel+delay;
        dest=pos[j];
        float lead=MinF(t,1.55);
        for (int x;x<2;x++) dest[x]+=speed[j][x]*lead;
        dest[2]+=aimZ;
        if (!grounded[j]) dest[2]+=Clamp(speed[j][2]*t-0.5*g*t*t,-100.0,275.0);
        dist=D2(offset,dest);
        dz=dest[2]-offset[2]+0.5*g*travel*travel;
        yaw=Yaw(offset,dest);
        float next=SquareRoot(dist*dist+dz*dz)/v;
        if (next>1.92 || dist<16.0 || (k==5 && FloatAbs(next-travel)>0.050)) return false;
        travel=next;
        pitch=ArcTangent2(dz,dist)-upAngle;
    }
    if (pitch>1.26 || pitch< -1.42) return false;
    Offset(eye[i],yaw,500.0*Cosine(pitch),aim);
    aim[2]+=500.0*Sine(pitch);
    if (!trace) return true;
    float prev[3];
    prev=eye[i];
    if (!Sight(prev,offset)) return false;
    prev=offset;
    int steps=travel>0.72 ? 7 : 4;
    for (int k=1;k<=steps;k++)
    {
        float t=travel*float(k)/float(steps);
        Offset(offset,yaw,v*Cosine(pitch+upAngle)*t,at);
        at[2]+=v*Sine(pitch+upAngle)*t-0.5*g*t*t;
        if (!Sight(prev,at)) return false;
        prev=at;
    }
    return true;
}
void LeadPoint(int i,int j,Kind kind,int w,float aim[3])
{
    float v=Projectile(kind,Entity(w) ? Prop(w,"m_iItemDefinitionIndex") : 0);
    float base[3];
    base=aim;
    float t=MinF(1.45,D(eye[i],base)/v);
    for (int rep;rep<4;rep++)
    {
        aim=base;
        for (int a;a<2;a++) aim[a]+=speed[j][a]*t;
        if (!grounded[j]) aim[2]+=Clamp(speed[j][2]*t-0.5*AimGravity()*t*t,-85.0,255.0);
        if (kind==Flare || kind==Syringe || kind==Bow || kind==Bolt) aim[2]+=AimGravity()*0.12*t*t;
        t=Clamp((D(eye[i],aim)-17.0)/v,0.0,1.45);
    }
    if (!Sight(eye[i],aim)) aim=base;
}
int PipeOwner(int w)
{
    int c=Owner(w,"m_hThrower");
    if (c<1 || c>MaxClients) c=Owner(w,"m_hOwnerEntity");
    if (c<1 || c>MaxClients) return 0;
    return c;
}
public void RegisterSticky(any ref)
{
    int e=EntRefToEntIndex(ref);
    if (!Entity(e) || !running) return;
    int owner=PipeOwner(e);
    if (!owner || !IsClientInGame(owner) || !IsFakeClient(owner) || mainBoss[owner] || act[owner].summon) return;
    int k=stickyCursor[owner];
    stickyCursor[owner]=(k+1)%12;
    stickyRef[owner][k]=ref;
    stickyTime[owner][k]=GetGameTime();
    fight[owner].stickySeen++;
}
bool Fuse(int i,int j,int def)
{
    bool valuable;
    float fuse=def==1150 ? 0.56 : 0.84;
    for (int k;k<12;k++)
    {
        int ref=stickyRef[i][k];
        if (!ref) continue;
        int e=EntRefToEntIndex(ref);
        if (!Entity(e) || PipeOwner(e)!=i)
        {
            stickyRef[i][k]=0;
            continue;
        }
        if (now-stickyTime[i][k]<fuse) continue;
        float loc[3];
        GetEntPropVector(e,Prop_Send,"m_vecOrigin",loc);
        if (D(loc,pos[i])<169.0 && !invuln[i]) return false;
        if (valuable) continue;
        loc[2]+=7.0;
        for (int c=1;c<=MaxClients;c++)
        {
            if (!alive[c] || team[c]==team[i] || invuln[c] || hidden[c] || primed[c] ||
                (!mainBoss[c] && !minion[c] && c!=j) || D(pos[c],loc)>171.0) continue;
            float hit[3];
            hit=pos[c]; hit[2]+=34.0;
            for (int a;a<2;a++) hit[a]+=speed[c][a]*0.053;
            if (D(hit,loc)<132.0 && Sight(loc,hit,e)) { valuable=true; break; }
        }
    }
    return valuable;
}
void ClearTrap(int i)
{
    fight[i].trackArc=0;
    fight[i].chargeAt=fight[i].dropAt=0.0;
}
bool Traps(int i,int j,float d,bool visible)
{
    if (!cvTrap || !cvTrap.BoolValue || mainBoss[i] || act[i].summon || role[i]!=TFClass_DemoMan) return false;
    int w=GetPlayerWeaponSlot(i,1);
    if (!EquippedBy(i,w) || WeaponKind(w,1)!=Sticky) { ClearTrap(i); return false; }
    int def=Prop(w,"m_iItemDefinitionIndex",-1);
    if (def==265 || def==130) return false; // training and selective detonation
    bool charge=fight[i].trackArc==1;
    bool boom=!charge && fight[i].detNext<=now && Fuse(i,j,def);
    if (boom)
    {
        Want(i,w);
        fight[i].trackArc=2;
        if (gun[i]==w) b[i].keys|=IN_ATTACK2;
        Aim(i,eye[j]);
        if (d<388.0) Retreat(i,j);
        else Stop(i);
        Label(i,"sticky-detonate");
        return true;
    }
    if (!charge) fight[i].trackArc=0;
    if (charge && (!visible || d<268.0 || d>1410.0 || invuln[j] || fight[i].judgeBy<now ||
        fight[i].arcWeapon!=EntIndexToEntRef(w) || fight[i].killSlot!=j))
    {
        ClearTrap(i);
        fight[i].trapWait=now+1.5;
        return false;
    }
    int clip=Magazine(w,Sticky);
    if (!charge && (!visible || d<398.0 || d>1190.0 || invuln[j] || !grounded[j] || hp[i]<maxHP[i]*0.42 ||
        fight[i].trapWait>now || b[i].supply || clip<0 || (clip==0 && Reserve(i,w,1)<=0) || OutOfTime())) return false;
    if (!charge)
    {
        fight[i].judgeBy=now+2.35;
        fight[i].chargePlan=Clamp((d-470.0)/1070.0,0.14,0.64);
        if (def==1150) fight[i].chargePlan*=0.5;
        fight[i].arcWeapon=EntIndexToEntRef(w);
        fight[i].killSlot=j;
    }
    float point[3],time=fight[i].chargePlan;
    float lead=fight[i].chargeAt ? MaxF(0.0,fight[i].dropAt-now) : time;
    float launch=900.0+time*(def==1150 ? 1250.0 : 375.0);
    if (!PipeSolution(i,j,launch,lead,true,point,true))
    {
        fight[i].arcStop++;
        fight[i].trapWait=now+1.25;
        ClearTrap(i);
        return false;
    }
    fight[i].trackArc=1;
    fight[i].arcSolve++;
    Want(i,w);
    Aim(i,point);
    if (gun[i]==w)
    {
        if (clip==0 && !fight[i].chargeAt) b[i].keys|=IN_RELOAD;
        else if (FireReady(i,w) || fight[i].chargeAt) b[i].keys|=IN_ATTACK;
    }
    if (d<570.0) Retreat(i,j,0.32*b[i].stride);
    else if (d>890.0) Move(i,pos[j],770.0);
    else Stop(i);
    Label(i,"sticky-charge");
    return true;
}
// Mark actual button edges. Do not count an attempted shot as an entity.
void TrapInput(int i,float t,int &mask)
{
    if (fight[i].trackArc==0) return;
    if (!cvTrap || !cvTrap.BoolValue || role[i]!=TFClass_DemoMan || b[i].boss || act[i].summon)
    {
        ClearTrap(i);
        return;
    }
    int w=GetEntPropEnt(i,Prop_Send,"m_hActiveWeapon");
    if (fight[i].trackArc==2)
    {
        if ((mask&IN_ATTACK2) && w==GetPlayerWeaponSlot(i,1) && t>=fight[i].detNext)
        {
            fight[i].stickyBoom++;
            fight[i].detNext=t+0.24;
            b[i].keys&=~IN_ATTACK2;
            fight[i].trackArc=0;
        }
        else mask&=~IN_ATTACK2;
        return;
    }
    if (w!=EntRefToEntIndex(fight[i].arcWeapon) || !Entity(w)) { mask&=~IN_ATTACK; return; }
    if (!fight[i].chargeAt)
    {
        if (!(mask&IN_ATTACK) || !AttackReady(w,"m_flNextPrimaryAttack",t) || !AttackReady(i,"m_flNextAttack",t))
        {
            mask&=~IN_ATTACK;
            return;
        }
        fight[i].chargeAt=t;
        fight[i].dropAt=t+fight[i].chargePlan;
    }
    if (t<fight[i].dropAt) mask|=IN_ATTACK;
    else
    {
        mask&=~IN_ATTACK;
        b[i].keys&=~IN_ATTACK;
        fight[i].stickyIssued++;
        fight[i].trapWait=t+2.45;
        ClearTrap(i);
    }
}

// FF2R may expose robot bosses and minions through different combinations
// of BossData and minion state. Dead minions are excluded in Snapshot.
void DiscoverRobot(int i, BossData boss)
{
    if (now>=nextModel[i])
    {
        nextModel[i]=now+1.1;
        robot[i]=buster[i]=false;
        blastZone[i]=300.0;
        if (boss)
        {
            AbilityData ability=boss.GetAbility("rage_sentry_buster");
            buster[i]=ability!=null;
            if (ability) blastZone[i]=Clamp(float(ability.GetInt("radius",300)),140.0,1000.0);
            robot[i]=buster[i] || boss.GetAbility("special_robot")!=null;
        }
        if (!buster[i])
        {
            char model[160];
            GetClientModel(i,model,sizeof(model));
            if (StrContains(model,"models/bots/",false)==0) robot[i]=true;
            if (StrContains(model,"sentry_buster",false)>=0) buster[i]=robot[i]=true;
        }
    }
    primed[i]=buster[i] && (GetEntityMoveType(i)==MOVETYPE_NONE ||
        (hp[i]<=1 && (Cond(i,TFCond_HalloweenKartNoTurn) || Cond(i,TFCond_UberchargedOnTakeDamage))));
}
bool CoverThreat(int i,int j)
{
    for (int c=1;c<=MaxClients;c++)
    {
        if (!alive[c] || team[c]!=team[i] || (role[c]!=TFClass_Medic && role[c]!=TFClass_Engineer)) continue;
        if (D(pos[c],pos[j])<322.0) return true;
    }
    for (int k;k<sentries;k++)
    {
        float p[3];
        if (ObjPos(sentry[k],p,team[i]) && D(p,pos[j])<445.0) return true;
    }
    return false;
}
float ThreatCost(int i,int j,float d,bool visible)
{
    float costHere=d;
    bool add=minion[j] || robot[j];
    if (!visible) costHere+=655.0+MinF(440.0,FloatAbs(pos[j][2]-pos[i][2]));
    if (b[i].target==j) costHere-=87.0;
    if (fight[i].hitBy==j && now-fight[i].lastHit<2.1) costHere-=402.0;
    if (add && d<1500.0 && visible)
    {
        costHere-=d<680.0 ? 337.0 : 90.0;
        if (CoverThreat(i,j)) costHere-=380.0;
        if (buster[j] && !primed[j]) costHere-=1210.0;
    }
    if (d<165.0 && visible) costHere-=2750.0;
    if (mainBoss[j] && d<290.0 && visible) costHere-=725.0;
    if (invuln[j]) costHere+=2600.0;
    if (primed[j]) costHere+=5000.0;
    if (b[i].ignore==j && b[i].ignoreUntil>now && d>220.0) costHere+=1350.0;
    return costHere;
}
int BlastEscape(int i)
{
    int pick;
    float best=NEVER;
    for (int c=1;c<=MaxClients;c++)
    {
        if (!alive[c] || !primed[c] || team[c]==team[i]) continue;
        float d=D(pos[i],pos[c]);
        if (d<blastZone[c]+164.0 && d<best) { best=d; pick=c; }
    }
    return pick;
}

// ---- Ability adapters: use the live character data, never the filename ----
void Analyse(int i, BossData boss)
{
    cap[i].mobility=boss.GetAbility("special_mobility")!=null;
    cap[i].demo=boss.GetAbility("special_democharge")!=null;
    cap[i].wall=boss.GetAbility("special_wall_jump")!=null;
    cap[i].anchor=boss.GetAbility("special_anchor")!=null;
    AbilityData downAbility=boss.GetAbility("special_weighdown");
    cap[i].down=downAbility!=null;
    trek[i].downDelay=downAbility ? MaxF(0.0,downAbility.GetFloat("delay",3.0)) : 3.0;
    if (downAbility)
    {
        trek[i].downSpeed=downAbility.GetFloat("velocity",1000.0);
        trek[i].downGravity=downAbility.GetFloat("gravity",6.0);
    }
    cap[i].menu=boss.GetAbility("special_menu_manager")!=null;
    cap[i].dan=boss.GetAbility("rage_danmaku_teleport")!=null;
    AbilityData am=boss.GetAbility("rage_ability_management");
    cap[i].ams=am && am.GetInt("slot")==0;
    GearProfile(i,boss);
    cap[i].jumps=boss.GetInt("brain_air_jumps",0);
    if (boss.GetAbility("special_triple_jump") || boss.GetAbility("special_multi_jump")) cap[i].jumps=2;
    cap[i].area=cap[i].summons=false;
    cap[i].radius=g_CvarRageRadius.FloatValue;
    StringMapSnapshot keys=boss.Snapshot();
    for (int x; x<keys.Length; x++)
    {
        char name[128];
        keys.GetKey(x,name,sizeof(name));
        if (StrContains(name,"rage_",false)!=0) continue;
        ConfigData a=boss.GetSection(name);
        if (!a || a.GetInt("slot",a.GetInt("arg0"))!=0) continue;
        if (StrContains(name,"rage_cloneattack")==0) cap[i].summons=true;
        float range=a.GetFloat("radius");
        if (StrContains(name,"rage_stun")==0 && StrContains(name,"rage_stunsg")!=0)
            range=a.GetFloat("distance",range);
        if (range>0.0 && range<=3000.0)
        {
            cap[i].radius=cap[i].area ? MinF(range,cap[i].radius) : range;
            cap[i].area=true;
        }
    }
    delete keys;
    cap[i].radius=Clamp(boss.GetFloat("brain_rage_radius",cap[i].radius),60.0,3000.0);
    MatchRules(i,boss);
    cap[i].refresh=now+4.0;
}
int Cluster(int i, float range, int &enemies)
{
    int nearby[P], count, best;
    enemies=0;
    for (int j=1; j<=MaxClients; j++)
    {
        if (!alive[j] || team[j]==team[i] || hidden[j]) continue;
        enemies++;
        if (invuln[j] || D(pos[i],pos[j])>range || !Visible(i,j)) continue;
        nearby[count++]=j;
    }
    float limit=g_CvarRageClusterRadius.FloatValue;
    for (int x; x<count; x++)
    {
        int size;
        for (int y; y<count; y++)
            if (D(pos[nearby[x]],pos[nearby[y]])<=limit) size++;
        if (size>best) best=size;
    }
    return best;
}
bool RageWindow(int group, int need, int enemyCount, float health, bool exception)
{
    return group>=need || (exception && group>0 && (health<0.24 || enemyCount==1));
}
bool CanSummon(int i)
{
    for (int j=1; j<=MaxClients; j++)
        if (j!=i && IsClientInGame(j) && !IsPlayerAlive(j) && GetClientTeam(j)>1 && !FF2R_GetBossData(j)) return true;
    return false;
}
bool SpellFlags(int i, int mask, BossData boss, bool summon)
{
    if ((mask & MENU_FLAG_SUMMON) && !summon) return false;
    if ((mask & MENU_FLAG_LASTLIFE) && boss.Lives!=1) return false;
    if ((mask & MENU_FLAG_GROUND) && !grounded[i]) return false;
    if ((mask & MENU_FLAG_MAGIC) && Cond(i,TFCond_Sapped)) return false;
    if (!(mask & MENU_FLAG_MIND) && Cond(i,TFCond_Dazed)) return false;
    if (mask & MENU_FLAG_PARTNER)
    {
        for (int j=1; j<=MaxClients; j++)
            if (j!=i && alive[j] && team[j]==team[i] && mainBoss[j]) return true;
        return false;
    }
    return true;
}
bool Mana(BossData boss, ConfigData spell, bool ams, bool pay, float &total)
{
    total=0.0;
    if (ams)
    {
        total=spell.GetFloat("cost");
        float available=boss.GetCharge(0);
        if (total<0.0 || available<total) return false;
        if (pay && spell.GetBool("consume",true)) boss.SetCharge(0,available-total);
        return true;
    }
    ConfigData prices=spell.GetSection("cost");
    if (!prices) return true;
    StringMapSnapshot keys=prices.Snapshot();
    bool ok=true;
    for (int x; x<keys.Length; x++)
    {
        char key[32], field[48];
        keys.GetKey(x,key,sizeof(key));
        FormatEx(field,sizeof(field),"charge%s",key);
        ConfigData v=prices.GetSection(key);
        float price=v ? v.GetFloat("cost") : prices.GetFloat(key);
        float available=boss.GetFloat(field);
        if (price<0.0 || available<price) { ok=false; break; }
        total+=price;
        if (pay && (!v || v.GetBool("consume",true))) boss.SetFloat(field,available-price);
    }
    delete keys;
    return ok;
}
bool Slots(ConfigData spell, bool ams, int &lo, int &hi)
{
    lo=spell.GetInt(ams ? "cast_low" : "low",-1);
    hi=spell.GetInt(ams ? "cast_high" : "high",lo);
    if (lo==-1) lo=hi;
    return lo>=4 && hi>=lo && hi-lo<=64 && hi<65536;
}
void Cast(int i, BossData boss, bool ams, bool window, float d)
{
    if (!cvSpells.BoolValue || cap[i].nextSpell>now) return;
    cap[i].nextSpell=now+0.52;
    AbilityData manager=boss.GetAbility(ams ? "rage_ability_management" : "special_menu_manager");
    if (!manager || (!ams && (manager.GetInt("limit",-1)>0 || manager.GetInt("weapon",-1)!=-1))) return;
    ConfigData spells=manager.GetSection("spells");
    if (!spells) return;
    bool summon=CanSummon(i);
    int j=b[i].target;
    bool gear=ams && cvGear.BoolValue && j>0 && alive[j] && !invuln[j]
        && (job6[i].backup>0 || job6[i].dodge>0 || job6[i].disarm>0);
    int left=gear ? GunLeft(i) : 0;
    bool sight=gear && Visible(i,j);
    int enemyGun=gear ? gun[j] : -1;
    bool armed=Entity(enemyGun) && enemyGun!=GetPlayerWeaponSlot(j,2);
    bool fire=gear && job6[i].bulletAt>0.0 && now-job6[i].bulletAt<1.15;
    StringMapSnapshot keys=spells.Snapshot();
    float best=-NEVER;
    int lo, hi;
    ConfigData pick;
    char key[128], label[128];
    for (int x; x<keys.Length; x++)
    {
        keys.GetKey(x,key,sizeof(key));
        ConfigData spell=spells.GetSection(key);
        if (!spell || spell.GetBool("disabled") || spell.GetFloat("delayfor")>=now || !Slots(spell,ams,lo,hi)) continue;
        int mask=spell.GetInt("flags");
        if (!SpellFlags(i,mask,boss,summon)) continue;
        bool spawn=(mask & MENU_FLAG_SUMMON)!=0;
        float utility=gear && lo==hi ? GearValue(i,lo,d,left,sight,fire,armed) : -2.0;
        if (utility==-1.0 || (!window && !spawn && utility<0.0)) continue;
        float amount;
        if (!Mana(boss,spell,ams,false,amount)) continue;
        spell.GetString("name",label,sizeof(label),key);
        float score=GetRandomFloat(0.0,15.0);
        if (utility>=0.0) score+=utility;
        if (mask & MENU_FLAG_PRIORITY) score+=10.0;
        if (spawn)
        {
            score+=40.0;
            if (StrContains(label,"buster",false)>=0) score+=sentries ? 48.0 : -130.0;
            if (StrContains(label,"scout",false)>=0 && d>1000.0) score+=16.0;
            if (StrContains(label,"medic",false)>=0 && hp[i]<maxHP[i]*0.55) score+=22.0;
            score+=MinF(amount*0.012,35.0);
        }
        else if (ams && utility<0.0)
        {
            if (StrContains(label,"dodge",false)>=0 && now-b[i].lastHurt<1.25) score+=30.0;
            if (StrContains(label,"cripple",false)>=0 && d<330.0) score+=23.0;
            if (StrContains(label,"weapon",false)>=0 && d>325.0) score+=19.0;
        }
        if (score>=0.0 && score>best) { best=score; pick=spell; }
    }
    if (pick && Slots(pick,ams,lo,hi))
    {
        float amount;
        // Exactly one transaction. Slots 1..3 belong to passive abilities.
        if (Mana(boss,pick,ams,false,amount) && Mana(boss,pick,ams,true,amount))
        {
            pick.SetFloat("delayfor",now+pick.GetFloat("cooldown"));
            float global=pick.GetFloat("global cooldown");
            if (global>0.0)
            {
                for (int x; x<keys.Length; x++)
                {
                    keys.GetKey(x,key,sizeof(key));
                    ConfigData other=spells.GetSection(key);
                    if (other && other.GetFloat("delayfor")<now+global) other.SetFloat("delayfor",now+global);
                }
            }
            cap[i].nextSpell=now+2.75;
            castCount[i]++;
            job6[i].lastCast=lo;
            if (lo==job6[i].backup)
            {
                b[i].seeking=b[i].watching=b[i].locked=b[i].weapon=0;
                b[i].keys&=~IN_ATTACK;
                act[i].focus=0;
                job6[i].trySlot=0.0;
            }
            if (g_CvarDebug.BoolValue) LogMessage("[Brain] %N spell slots %d..%d cost %.1f",i,lo,hi,amount);
            delete keys;
            FF2R_DoBossSlot(i,lo,hi);
            return;
        }
    }
    delete keys;
}
void Rage(int i, BossData boss, float d, bool retreat)
{
    cap[i].allowRage=0.0;
    if (!cap[i].menu && !cap[i].ams && (boss.RageDamage<0.0 || boss.RageDamage>=99999.0 || boss.GetCharge(0)<boss.RageMin || cap[i].nextRage>now)) return;
    int foes;
    int count=Cluster(i,cap[i].radius,foes);
    bool window=!retreat && RageWindow(count,g_CvarRageCluster.IntValue,foes,float(hp[i])/float(maxHP[i]),cvCrisis.BoolValue);
    if (cap[i].ams || cap[i].menu)
    {
        if (!cap[i].charging && !retreat) Cast(i,boss,cap[i].ams,window,d);
        return;
    }
    if (window && (!cap[i].summons || cap[i].area || CanSummon(i)))
        cap[i].allowRage=now+g_CvarTick.FloatValue+0.035;
}
// FF2R 1.3.319 calls Bosses_UseRage on bots from OnPlayerRunCmd, every 0.2 s.
// Pause only the spend check, never the charge or passive slots. Restore on
// the same command, even if FF2R loaded earlier than this plugin.
void Restore(int i)
{
    if (!guardBoss[i]) return;
    BossData saved=guardBoss[i];
    guardBoss[i]=null;
    if (ready && IsClientInGame(i))
    {
        BossData boss=FF2R_GetBossData(i);
        if (boss && boss==saved && boss.RageMode==2) boss.RageMode=guardMode[i];
    }
}
public void OnPlayerRunCmdPre(int i, int buttons, int impulse, const float vel[3], const float angles[3],
    int weapon, int subtype, int cmdnum, int tickcount, int seed, const int mouse[2])
{
    if (guardBoss[i]) Restore(i);
    if (!running || !ready || !mainBoss[i] || !b[i].controlled || !b[i].boss || !g_CvarEnable.BoolValue || !g_CvarBossEnable.BoolValue) return;
    float t=GetGameTime();
    if (b[i].valid<t || !IsClientInGame(i) || !IsFakeClient(i) || !IsPlayerAlive(i)) return;
    if (cap[i].ams && !cvSpells.BoolValue) return;
    if (!cap[i].ams && cap[i].allowRage>=t && cap[i].nextRage<t) return;
    BossData boss=FF2R_GetBossData(i);
    if (!boss || boss.RageMode==2 || boss.RageDamage<=1.0 || boss.RageDamage>=99999.0 || boss.GetCharge(0)<boss.RageMin) return;
    guardMode[i]=boss.RageMode;
    guardBoss[i]=boss;
    boss.RageMode=2;
}
public void OnPlayerRunCmdPost(int i, int buttons, int impulse, const float vel[3], const float angles[3],
    int weapon, int subtype, int cmdnum, int tickcount, int seed, const int mouse[2])
{
    if (guardBoss[i]) Restore(i);
}
public void FF2R_OnAbility(int i, const char[] name, AbilityData cfg)
{
    if (i<1 || i>MaxClients || !cfg || !IsClientInGame(i) || !IsFakeClient(i)) return;
    if (StrContains(name,"rage_danmaku_teleport",false)==0)
    {
        int add=cfg.GetInt("charges",1);
        cap[i].charges=cfg.GetBool("add",true) ? cap[i].charges+add : add;
        cap[i].danNext=GetGameTime()+0.28;
        cap[i].pending=false;
    }
    if (StrContains(name,"rage_",false)!=0 || cfg.GetInt("slot",cfg.GetInt("arg0"))!=0) return;
    float t=GetGameTime();
    if (cap[i].lastSlot+0.15<t) rageCount[i]++;
    cap[i].lastSlot=t;
    cap[i].nextRage=t+0.85;
    cap[i].allowRage=0.0;
}
int Button(int bit) { return bit>=0 && bit<=25 ? (1<<bit) : 0; }
int EffectiveButton(int button, int dash, bool swapped)
{
    if (!swapped || dash<=11) return button;
    if (button==dash) return 11;
    return button==11 ? dash : button;
}
float HoldFor(float charge, bool tele, bool dual, float d)
{
    if (tele) return charge+0.045;
    return charge*Clamp(d/1400.0,0.48,dual ? 0.83 : 0.99);
}
void Mobility(int i, int j, BossData boss, float d, bool visible, bool retreat)
{
    int dash=0;
    if (cap[i].demo)
    {
        AbilityData shield=boss.GetAbility("special_democharge");
        if (shield) dash=shield.GetInt("button",13);
        if (dash!=11 && dash!=25) dash=13;
    }
    if (cap[i].dan && cap[i].charges>0)
    {
        AbilityData point=boss.GetAbility("rage_danmaku_teleport");
        if (point)
        {
            if (cap[i].pending)
            {
                if (point.GetInt("_holding")==1) cap[i].charges--;
                cap[i].pending=false;
                return;
            }
            if (now>=cap[i].danNext && visible && d>470.0 && !retreat)
            {
                b[i].keys=Button(point.GetInt("button",11));
                cap[i].danNext=now+MaxF(0.6,point.GetFloat("delay",1.0));
                cap[i].pending=true;
                Aim(i,pos[j]);
                Label(i,"point-teleport");
            }
            return;
        }
    }
    if (inFlight[i]) return;
    AbilityData m=boss.GetAbility("special_mobility");
    float dz=pos[j][2]-pos[i][2];
    if (m && cap[i].charging)
    {
        if (m.GetBool("incooldown",true) || cap[i].until<now) cap[i].charging=0;
        else
        {
            if (cap[i].charging==2) Aim(i,eye[j]);
            else TrackRun(i,j,retreat);
            return;
        }
    }
    if (dash && !retreat && visible && grounded[i] && d>245.0 && d<780.0 && now>cap[i].dashNext
        && HasEntProp(i,Prop_Send,"m_flChargeMeter") && GetEntPropFloat(i,Prop_Send,"m_flChargeMeter")>=99.0
        && LineWalk(pos[i],pos[j],780.0))
    {
        b[i].keys=Button(EffectiveButton(dash,dash,defaultFirst));
        cap[i].dashNext=now+1.5;
        Label(i,"shield-charge");
        return;
    }
    if (m && !m.GetBool("incooldown",true) && cap[i].nextMob<=now && !Cond(i,TFCond_Charging) && !Cond(i,TFCond_Dazed))
    {
        int options=m.GetInt("options",1);
        float charge=MaxF(0.001,m.GetFloat("charge",1.5));
        bool emergency=m.GetFloat("emergencyfor")>now;
        bool dual=(options&3)==3;
        bool tele=(options&2) && (m.GetInt("targets",3)&2) && !retreat && !invuln[j]
            && (emergency || d>g_CvarMobilityTeleportRange.FloatValue || (!dual && (dz>96.0 || b[i].blocked>now || d>560.0)));
        bool jump=(options&1) && (emergency || (grounded[i] && (retreat || d>g_CvarMobilityJumpRange.FloatValue
            || dz>78.0 || (b[i].blocked>now && d>175.0))));
        if (jump && !tele && !emergency && fight[i].blockedCeiling>now) jump=false;
        if (jump && !tele && !emergency && cvExplore && cvExplore.BoolValue && !JumpWorth(i,j,d,dz,retreat))
        {
            trek[i].quiet++;
            jump=false;
        }
        if (jump && !emergency)
        {
            float ceiling[3];
            ceiling=pos[i];
            ceiling[2]+=145.0;
            if (Clearance(pos[i],ceiling)<0.90 || (!tele && !RunHeadroom(i,Yaw(pos[i],pos[j]),dz)))
            {
                jump=false;
                if (!tele && !retreat && d>195.0 && !OutOfTime())
                {
                    fight[i].blockedCeiling=now+1.25;
                    fight[i].roofStops++;
                    if (OpenRoute(i))
                    {
                        b[i].keys&=~IN_JUMP;
                        b[i].jumpEnd=0.0;
                        Move(i,fight[i].clearGoal,22.0);
                        Label(i,"roof-detour");
                    }
                }
            }
        }
        int button=Button(EffectiveButton(m.GetInt("button",11),dash,defaultFirst));
        if (button && (emergency || charge<=30.0) && (tele || jump))
        {
            bool vertical=dz>92.0 && D2(pos[i],pos[j])<115.0;
            tac[i].runway=false;
            tac[i].guided=false;
            tac[i].chargeStart=now;
            if (jump && !tele && !emergency && !vertical)
            {
                if (!PrepareRun(i,j,retreat))
                {
                    cap[i].nextMob=now+0.27;
                    return;
                }
                tac[i].runway=true;
            }
            float hold=emergency ? 0.07 : HoldFor(charge,tele,dual,d);
            cap[i].button=button;
            cap[i].charging=tele ? 2 : 1;
            cap[i].release=now+MaxF(GetTickInterval()*2.0,hold);
            tac[i].runDeadline=cap[i].release;
            if (tac[i].runway)
            {
                tac[i].runDeadline+=0.38;
                if (dual)
                {
                    tac[i].runDeadline=MinF(tac[i].runDeadline,now+charge*0.89);
                    cap[i].release=MinF(cap[i].release,tac[i].runDeadline);
                }
            }
            cap[i].until=tac[i].runDeadline+0.16;
            cap[i].nextMob=cap[i].until+0.55;
            cap[i].pitch=-58.0;
            cap[i].yaw=RadToDeg(Yaw(pos[i],pos[j]));
            if (b[i].walk) cap[i].yaw=RadToDeg(ArcTangent2(b[i].move[1],b[i].move[0]));
            if (tele) Aim(i,eye[j]);
            mobCount[i]++;
            if (g_CvarDebug.BoolValue) LogMessage("[Brain] %N mobility mode=%d mask=%d hold=%.2f",i,cap[i].charging,button,hold);
            return;
        }
    }
    if ((!cvExplore || !cvExplore.BoolValue) && cap[i].down && !grounded[i] && !retreat && dz < -92.0 && D2(pos[i],pos[j])<135.0)
    {
        AbilityData wd=boss.GetAbility("special_weighdown");
        if (wd && now-b[i].airAt>wd.GetFloat("delay",3.0))
        {
            b[i].keys|=IN_DUCK;
            b[i].look[0]=80.0;
            b[i].aim=true;
            Label(i,"weighdown");
        }
    }
    if (cap[i].anchor && grounded[i] && !retreat && visible && d<83.0 && now-b[i].lastHurt<0.6 && GetVectorLength(speed[i])<135.0)
        b[i].keys|=IN_DUCK;
}


// Special_mobility multiplies the pre-existing m_vecVelocity XY in the
// default subplugin's Post hook. A view change by itself gives no speed.
float Along(const float v[3],float angle)
{
    return v[0]*Cosine(angle)+v[1]*Sine(angle);
}
bool RunClear(int i,float yaw,float len)
{
    float p[3];
    Offset(pos[i],yaw,len,p);
    return (Clearance(pos[i],p)>0.985 && Footing(pos[i],p,69.0)) || SlopePath(pos[i],p);
}
bool PrepareRun(int i,int j,bool retreat)
{
    float facing=Yaw(pos[i],pos[j])+(retreat ? 3.14159265 : 0.0);
    float base=facing;
    if (tac[i].runway && now-tac[i].lastCheck<0.34) base=tac[i].runAngle;
    float best=-NEVER,chosen;
    for (int k; k<9; k++)
    {
        float a=base;
        if (k==1) a=facing;
        else if (k==2 && D2(b[i].move,NULL_VECTOR)>30.0) a=ArcTangent2(b[i].move[1],b[i].move[0]);
        else if (k>=3) a=facing+(k%2 ? 1.0 : -1.0)*float((k-1)/2)*0.43;
        if (Cosine(a-facing)<0.12 || !RunClear(i,a,102.0)) continue;
        float score=Cosine(a-facing)*2.2+Clamp(Along(speed[i],a)/385.0,-1.0,1.0);
        if (k==0 && tac[i].runway) score+=0.28;
        if (score>best) { best=score; chosen=a; }
        if (score>2.94) break;
    }
    if (best==-NEVER) return false;
    tac[i].runAngle=chosen;
    tac[i].lastCheck=now;
    cap[i].yaw=RadToDeg(chosen);
    Drive(i,chosen);
    b[i].jumpEnd=0.0;
    Label(i,"jump-run");
    return true;
}
void TrackRun(int i,int j,bool retreat)
{
    if (!tac[i].runway || tac[i].guided) return;
    if (!grounded[i]) return;
    float projected=Along(speed[i],tac[i].runAngle);
    if (projected>=cvRun.FloatValue && projected>=0.64*D2(speed[i],NULL_VECTOR) && !RunClear(i,tac[i].runAngle,100.0)
        && now-tac[i].chargeStart>0.32 && !Harm(pos[i]))
    {
        // Take off on the last safe step instead of braking into a wall.
        cap[i].release=now;
        tac[i].lastCheck=now;
        tac[i].runDeadline=now;
        Drive(i,tac[i].runAngle);
    }
    else if (!PrepareRun(i,j,retreat))
    {
        tac[i].lastCheck=0.0;
        cap[i].release=now;
        tac[i].runDeadline=now;
    }
}
void ReleaseInput(int i,float time,int &mask,float angles[3])
{
    mask&=~(IN_ATTACK|IN_ATTACK2|IN_ATTACK3|IN_RELOAD|IN_DUCK|IN_JUMP);
    if (cap[i].charging==2)
    {
        if (time<cap[i].release) mask|=cap[i].button;
        return;
    }
    if (time<cap[i].release) { mask|=cap[i].button; return; }
    if (tac[i].runway && !tac[i].guided)
    {
        float v[3];
        GetEntPropVector(i,Prop_Data,"m_vecVelocity",v);
        float along=Along(v,tac[i].runAngle);
        bool enough=along>=cvRun.FloatValue && along>=0.64*D2(v,NULL_VECTOR);
        bool lane=tac[i].lastCheck>0.0 && time-tac[i].lastCheck<0.42;
        if (enough && lane && cvTactics && cvTactics.BoolValue && !RunHeadroom(i,tac[i].runAngle,0.0))
        {
            lane=false;
            fight[i].roofStops++;
            fight[i].blockedCeiling=time+1.45;
        }
        if (!enough && lane && time<tac[i].runDeadline)
        {
            mask|=cap[i].button;
            return;
        }
        if (!enough || !lane)
        {
            // Non-upward release cancels a regular jump without spending it.
            angles[0]=0.0;
            if (b[i].edgeUntil>time || !lane) Stop(i);
            cap[i].charging=0;
            cap[i].nextMob=time+0.47;
            tac[i].runway=false;
            tac[i].missed++;
            return;
        }
        tac[i].guided=true;
        tac[i].launchSpeed=along;
        tac[i].lastLaunch=time;
        tac[i].flightGuide=time+0.56;
        tac[i].releases++;
        cap[i].until=time+0.11;
    }
    angles[0]=cap[i].pitch;
    angles[1]=cap[i].yaw;
    angles[2]=0.0;
}
void FinishRun(int i)
{
    if (!mainBoss[i]) return;
    if (tac[i].guided && !grounded[i] && speed[i][2]>305.0 && now-tac[i].lastLaunch<0.54)
    {
        tac[i].takeoffs++;
        tac[i].guided=false;
        tac[i].runway=false;
        Record("jump uid=%d along=%.0f xy=%.0f vz=%.0f",GetClientUserId(i),tac[i].launchSpeed,D2(speed[i],NULL_VECTOR),speed[i][2]);
    }
    if (!cap[i].charging && !tac[i].guided) tac[i].runway=false;
    if (tac[i].guided && now>tac[i].flightGuide) { tac[i].guided=false; tac[i].runway=false; }
    if (now<tac[i].flightGuide && !grounded[i]) Drive(i,tac[i].runAngle);
}

// ---- Optional adapter for additional abilities using real buttons ---------
// No command strings or forced FF2R slots. Cooldowns and costs remain in
// the subplugin. Rules are keyed by ability sections, not boss names.
#define MAX_RULES 24
enum struct Rule
{
    char key[96];
    int button;
    int air;
    float minimum;
    float maximum;
    float hold;
    float pitch;
    float interval;
    float rage;
    float radius;
    int group;
    bool line;
    bool ground;
    bool escape;
}
Rule rule[MAX_RULES];
int rules, activeRule[P], enabledRules[P];
float ruleEnd[P], ruleRest[P], retryRule[P][MAX_RULES];
void ClearRules(int i)
{
    activeRule[i]=-1;
    enabledRules[i]=0;
    ruleEnd[i]=ruleRest[i]=0.0;
    for (int r; r<MAX_RULES; r++) retryRule[i][r]=0.0;
}
void ReadRules()
{
    rules=0;
    for (int i=1; i<=MaxClients; i++)
    {
        ClearRules(i);
        cap[i].refresh=0.0;
    }
    char file[PLATFORM_MAX_PATH];
    BuildPath(Path_SM,file,sizeof(file),"configs/ff2_bot_brain_abilities.cfg");
    if (!FileExists(file)) return;
    KeyValues kv=new KeyValues("FF2BrainAbilities");
    if (!kv.ImportFromFile(file))
    {
        LogError("[Brain] Could not parse %s. Using built-in rules.",file);
        delete kv;
        return;
    }
    if (kv.GotoFirstSubKey())
    {
        do
        {
            if (!kv.GetNum("enabled",0)) continue;
            int r=rules;
            kv.GetSectionName(rule[r].key,sizeof(Rule::key));
            int bit=kv.GetNum("button",-1);
            if (bit!=-1 && bit!=1 && bit!=2 && bit!=11 && bit!=13 && bit!=25)
            {
                LogError("[Brain] Rule '%s' has an unsupported button, ignored.",rule[r].key);
                continue;
            }
            rule[r].button=bit;
            rule[r].air=kv.GetNum("air_jumps",-1);
            rule[r].minimum=MaxF(kv.GetFloat("min_distance",0.0),0.0);
            rule[r].maximum=MaxF(kv.GetFloat("max_distance",1200.0),rule[r].minimum);
            rule[r].hold=Clamp(kv.GetFloat("hold",0.08),0.03,5.0);
            rule[r].pitch=kv.GetFloat("release_pitch",999.0);
            rule[r].interval=Clamp(kv.GetFloat("interval",8.0),0.4,9999.0);
            rule[r].rage=kv.GetFloat("min_rage",0.0);
            rule[r].radius=Clamp(kv.GetFloat("radius",550.0),100.0,2500.0);
            rule[r].group=kv.GetNum("min_group",0);
            rule[r].line=kv.GetNum("sight",1)!=0;
            rule[r].ground=kv.GetNum("ground",0)!=0;
            rule[r].escape=kv.GetNum("escape",0)!=0;
            rules++;
        } while (rules<MAX_RULES && kv.GotoNextKey());
    }
    delete kv;
}
void MatchRules(int i, BossData boss)
{
    enabledRules[i]=0;
    for (int r; r<rules; r++)
    {
        if (!boss.GetAbility(rule[r].key)) continue;
        enabledRules[i]|=1<<r;
        if (rule[r].air>=0) cap[i].jumps=rule[r].air;
    }
}
bool RuleTurn(int i, BossData boss, float d, bool visible, bool retreat)
{
    if (activeRule[i]>=0 && now<ruleRest[i]) return true;
    activeRule[i]=-1;
    if (!enabledRules[i] || cap[i].charging || cap[i].pending || inFlight[i]) return false;
    for (int r; r<rules; r++)
    {
        if (!(enabledRules[i]&(1<<r)) || rule[r].button<0 || retryRule[i][r]>now || rule[r].escape!=retreat) continue;
        if (d<rule[r].minimum || d>rule[r].maximum || (rule[r].line && !visible) || (rule[r].ground && !grounded[i])) continue;
        AbilityData a=boss.GetAbility(rule[r].key);
        if (!a || a.GetBool("incooldown") || a.GetFloat("delayfor")>now || boss.GetCharge(0)<rule[r].rage) continue;
        int foes;
        if (rule[r].group>0 && Cluster(i,rule[r].radius,foes)<rule[r].group) continue;
        activeRule[i]=r;
        ruleEnd[i]=now+rule[r].hold;
        ruleRest[i]=ruleEnd[i]+0.12;
        retryRule[i][r]=ruleRest[i]+rule[r].interval;
        if (g_CvarDebug.BoolValue) LogMessage("[Brain] %N ability '%s' key %d",i,rule[r].key,rule[r].button);
        return true;
    }
    return false;
}
void RuleInput(int i, float t, int &mask, float angles[3])
{
    int r=activeRule[i];
    if (r<0 || r>=rules || t>=ruleRest[i]) return;
    mask&=~(IN_ATTACK|IN_ATTACK2|IN_ATTACK3|IN_RELOAD|IN_JUMP|IN_DUCK);
    if (t<ruleEnd[i]) mask|=Button(rule[r].button);
    else if (FloatAbs(rule[r].pitch)<=89.0) angles[0]=rule[r].pitch;
}


// Field of view follows the angle actually sent to the bot. When the
// command stream restarts, read its current eye angles instead.
bool InView(int i,const float z[3],float width=62.0)
{
    float facing[3];
    if ((!cvEye || !cvEye.BoolValue || !cvSync.BoolValue) && pilot[i].lastTurn>0.0 && now-pilot[i].lastTurn<0.29) facing=pilot[i].facing;
    else GetClientEyeAngles(i,facing);
    float yaw=Yaw(eye[i],z);
    float pitch=RadToDeg(ArcTangent2(eye[i][2]-z[2],MaxF(0.1,D2(eye[i],z))));
    return Cosine(yaw-DegToRad(facing[1]))>=Cosine(DegToRad(width)) &&
        AngleError(pitch,facing[0])<=58.0;
}
void ClearReflex(int i)
{
    CombatState clean;
    fight[i]=clean;
    buster[i]=robot[i]=primed[i]=false;
    nextModel[i]=0.0;
    stickyCursor[i]=0;
    for (int n;n<12;n++) stickyRef[i][n]=0;
    Reflex fresh;
    sense[i]=fresh;
    for (int j=1;j<=MaxClients;j++)
    {
        noticed[i][j]=noticed[j][i]=0.0;
        sampledAt[i][j]=sampledAt[j][i]=0.0;
        if (sense[j].lockTarget==i) sense[j].lockTarget=0;
    }
}
void Noise(int i,int j,float t,bool damage)
{
    if (!cvReaction || cvReaction.FloatValue<=0.0 || t<sense[i].nextCue) return;
    sense[i].nextCue=t+0.62;
    sense[i].cueAt=t+cvReaction.FloatValue*(damage ? 0.68 : 1.05);
    sense[i].cueBy=sense[i].cueAt+0.71;
    float a=Yaw(pos[i],pos[j])+b[i].stride*(damage ? 0.13 : 0.33);
    Offset(eye[i],a,340.0,sense[i].cue);
}
bool Perceive(int i,int j,float d,bool clear)
{
    if (!cvReaction || cvReaction.FloatValue<=0.0) return true;
    if (!clear || !InView(i,eye[j]))
    {
        if (clear && (d<149.0 || (d<315.0 && grounded[j] && D2(speed[j],NULL_VECTOR)>157.0)))
        {
            bool heard=now>=sense[i].nextCue;
            Noise(i,j,now,false);
            if (heard && d<149.0 && !invuln[j]) fight[i].checkNearBy=sense[i].cueBy;
        }
        if (now-sampledAt[i][j]>0.23) noticed[i][j]=0.0;
        return false;
    }
    if (now-sampledAt[i][j]>0.32 || !noticed[i][j]) noticed[i][j]=now;
    sampledAt[i][j]=now;
    if (!sense[i].facingTarget || d<D(pos[i],pos[sense[i].facingTarget])) sense[i].facingTarget=j;
    return now-noticed[i][j]>=cvReaction.FloatValue;
}
void SearchView(int i)
{
    // Move to the remembered spot, or scan while walking to a navigation
    // area. A sound is a rough bearing, never permission to attack.
    sense[i].searches++;
    b[i].keys&=~IN_ATTACK;
    act[i].focus=0;
    if (StalledHunt(i)) return;
    bool cue=now>=sense[i].cueAt && now<sense[i].cueBy;
    bool memory=sense[i].seenAt>0.0 && now-sense[i].seenAt<2.5;
    if (sense[i].facingTarget)
    {
        // Pause the scan during reaction time. Do not track the contact
        // precisely or fire until it has remained visible.
        float face[3],p[3];
        if (pilot[i].lastTurn>0.0) face=pilot[i].facing;
        else GetClientEyeAngles(i,face);
        Offset(eye[i],DegToRad(face[1]),242.0,p);
        p[2]-=242.0*Sine(DegToRad(Clamp(ShortAngle(face[0]),-82.0,82.0)))/MaxF(0.139,Cosine(DegToRad(face[0])));
        Aim(i,p);
    }
    else if (cue) Aim(i,sense[i].cue);
    else if (memory && D2(pos[i],sense[i].lastPos)>75.0)
    {
        float p[3];
        p=sense[i].lastPos;
        p[2]+=46.0;
        Aim(i,p);
    }
    else
    {
        if (sense[i].scanAt<=now)
        {
            float face[3],point[3];
            if (pilot[i].lastTurn>0.0) face=pilot[i].facing;
            else GetClientEyeAngles(i,face);
            sense[i].scanYaw=DegToRad(face[1])+1.39;
            sense[i].scanAt=now+0.68;
            Offset(eye[i],sense[i].scanYaw,200.0,point);
            point[2]+=GetRandomFloat(-37.0,43.0);
            sense[i].lookFor=point;
        }
        Aim(i,sense[i].lookFor);
    }
    if (memory && D2(pos[i],sense[i].lastPos)>59.0) Move(i,sense[i].lastPos,37.0);
    else
    {
        if (sense[i].huntBy<=now || D2(pos[i],b[i].roamGoal)<63.0)
        {
            float best=-NEVER,goal[3];
            for (int n;n<18 && nodes;n++)
            {
                int k=GetRandomInt(1,nodes);
                float dist=D(pos[i],centre[k]);
                if (!head[k] || dist<195.0 || dist>1460.0 || Harm(centre[k]) || avoidNode[k]>now ||
                    (team[i]==2 && tfFlags[k]&0x8000) || (team[i]==3 && tfFlags[k]&0x10000)) continue;
                float score=MinF(30.0,now-visited[k])-FloatAbs(dist-620.0)*0.011;
                if (score>best) { best=score; goal=centre[k]; }
            }
            if (best==-NEVER) Offset(pos[i],sense[i].scanYaw,239.0,goal);
            b[i].roamGoal=goal;
            sense[i].huntBy=now+2.35;
        }
        Move(i,b[i].roamGoal,41.0);
    }
    if (!cue && !sense[i].facingTarget && b[i].walk && D2(b[i].move,NULL_VECTOR)>45.0)
    {
        float run=Yaw(NULL_VECTOR,b[i].move);
        if (!memory || Cosine(run-DegToRad(b[i].look[1]))< -0.12)
        {
            float point[3];
            float turn=0.72*Sine(now*2.55+float(i));
            if (!memory && now-sense[i].seenAt>4.0 && Cosine(now*1.05)>0.75) turn*=2.3;
            Offset(eye[i],run+turn,250.0,point);
            point[2]+=Sine(now*1.6)*65.0;
            Aim(i,point);
        }
    }
    Label(i,cue ? "check-noise" : (memory ? "last-seen" : "look-around"));
}
bool RushStyle(int i)
{
    return job6[i].shield && (cap[i].wall || role[i]==TFClass_Scout);
}
void WatchBurst(int i,int w)
{
    if (!RushStyle(i) || !Entity(w) || ShieldMeter(i,w) || WeaponKind(w,-1)!=Pistol) return;
    int ref=EntIndexToEntRef(w),clip=Magazine(w,Pistol);
    if (sense[i].rapidRef!=ref)
    {
        sense[i].rapidRef=ref;
        sense[i].firstTrigger=0.0;
    }
    else if (clip>=0 && sense[i].rapidClip>clip)
    {
        sense[i].confirmed+=sense[i].rapidClip-clip;
        sense[i].lastBullet=now;
        sense[i].firstTrigger=0.0;
    }
    else if (clip>sense[i].rapidClip) sense[i].firstTrigger=0.0;
    sense[i].rapidClip=clip;
    if (sense[i].firstTrigger && now-sense[i].drySince>0.34) sense[i].firstTrigger=0.0;
    if (sense[i].firstTrigger && now-sense[i].firstTrigger>(clip ? 1.16 : 2.55))
    {
        Stall(i,ref);
        sense[i].misfires++;
        sense[i].forcedRush=now+3.6;
        sense[i].firstTrigger=0.0;
    }
}
void CombatGate(int i,int j,float t,int &mask,const float look[3])
{
    if (j<1 || j>MaxClients) return;
    if (cvReaction && cvReaction.FloatValue>0.0)
    {
        float from[3],target[3];
        GetClientEyePosition(i,from);
        GetClientEyePosition(j,target);
        if (Cosine(Yaw(from,target)-DegToRad(look[1]))<0.46 && D2(from,target)>12.0)
        {
            sense[i].lockTarget=0;
            if (mask&IN_ATTACK) sense[i].heldShots++;
            mask&=~IN_ATTACK;
            return;
        }
        if (sense[i].lockTarget!=j || t-sense[i].spinAt>0.32)
        {
            sense[i].lockTarget=j;
            sense[i].lockTime=t+cvReaction.FloatValue*(mainBoss[i] ? 0.42 : 0.84);
        }
        sense[i].spinAt=t;
        if (mask&IN_ATTACK)
        {

            if (t<sense[i].lockTime || hidden[j] || (mainBoss[i] && (t-sampledAt[i][j]>0.26 || !noticed[i][j])) ||
                (act[i].focusKind==view_as<int>(Melee) && Cosine(Yaw(from,target)-DegToRad(look[1]))<0.91))
            {
                mask&=~IN_ATTACK;
                sense[i].heldShots++;
            }
        }
    }
    if ((mask&IN_ATTACK) && mainBoss[i] && RushStyle(i) && act[i].focusKind==view_as<int>(Pistol)
        && gun[i]==act[i].trackingWeapon && Entity(gun[i]) && gun[i]==GetEntPropEnt(i,Prop_Send,"m_hActiveWeapon"))
    {
        if (!sense[i].firstTrigger) sense[i].firstTrigger=t;
        sense[i].drySince=t;
    }
}

// Keep view and world-space movement independent. A path node behind a
// shooter must not redirect an already requested melee swing or wrench hit.
float AngleError(float a,float bAngle)
{
    float delta=FloatAbs(a-bAngle);
    if (delta>180.0) delta=FloatAbs(360.0-delta);
    return delta;
}
void TrackFocus(int i,int j,Kind kind,int w)
{
    act[i].focus=j;
    act[i].trackingWeapon=w;
    act[i].focusKind=view_as<int>(kind);
}
void ViewCommand(int i,float t,int &mask,float angles[3])
{
    if (b[i].boss && ((cap[i].charging && t<cap[i].until) || (activeRule[i]>=0 && ruleRest[i]>t)))
    {
        pilot[i].lastTurn=0.0;
        return;
    }
    if (!b[i].aim)
    {
        // Native idle angles are also allowed to move, at the same cap.
        if (cvTurn && cvTurn.FloatValue>0.0) TurnView(i,t,mask,angles);
        return;
    }
    int j=act[i].focus;
    if (j>0 && j<=MaxClients)
    {
        if (!alive[j] || !IsClientInGame(j) || !IsPlayerAlive(j) || GetClientTeam(j)!=team[j] || team[i]==team[j])
        {
            mask&=~IN_ATTACK;
            TurnView(i,t,mask,angles);
            return;
        }
        Kind k=view_as<Kind>(act[i].focusKind);
        if (fight[i].faceSlot!=j)
        {
            act[i].checkAim=0.0;
            fight[i].faceSlot=j;
        }
        if (act[i].checkAim<=t)
        {
            act[i].checkAim=t+0.03;
            float from[3],to[3],vec[3],aim[3];
            GetClientEyePosition(i,from);
            GetClientEyePosition(j,to);
            float d=D(from,to);
            bool lob=(k==Grenade || k==Sticky) && cvBallistic && cvBallistic.BoolValue;
            if (k==Melee || !Projectile(k,0))
            {
                aim=to;
                if (k!=Rifle) aim[2]-=k==Melee ? 14.0 : 18.0;
                if (!Sight(from,aim))
                {
                    aim=to;
                    if (!Sight(from,aim)) aim[2]-=24.0;
                }
            }
            else
            {
                // Keep the lead or splash offset computed on the decision tick.
                float shift[3];
                SubtractVectors(to,eye[j],shift);
                Predict(i,j,k,act[i].trackingWeapon,aim);
                AddVectors(aim,shift,aim);
                if (!lob && !Sight(from,aim))
                {
                    aim=to;
                    if (!Sight(from,aim)) aim[2]-=24.0;
                }
            }
            if (cvReaction && cvReaction.FloatValue>0.0 && !lob && !Sight(from,aim))
            {
                b[i].keys&=~IN_ATTACK;
                mask&=~IN_ATTACK;
                angles=b[i].look;
                TurnView(i,t,mask,angles);
                return;
            }
            MakeVectorFromPoints(from,aim,vec);
            GetVectorAngles(vec,b[i].look);
            if (b[i].look[0]>180.0) b[i].look[0]-=360.0;
            if (b[i].look[1]>180.0) b[i].look[1]-=360.0;
            b[i].look[0]=Clamp(b[i].look[0],-89.0,89.0);
            b[i].look[2]=0.0;
            if ((k==Melee && d>122.0) || ((mask&IN_ATTACK) && !lob && !Sight(from,aim)))
                b[i].keys&=~IN_ATTACK;
        }
        if (!(b[i].keys&IN_ATTACK)) mask&=~IN_ATTACK;
        angles=b[i].look;
    }
    TurnView(i,t,mask,angles);
    CombatGate(i,j,t,mask,angles);
    if (cvEye && cvEye.BoolValue && cvTurn && cvTurn.FloatValue>0.0) return;
    if (!cvSync.BoolValue || t<act[i].syncAt || (!j && !(mask&IN_ATTACK) && !b[i].boss)) return;
    float current[3];
    GetClientEyeAngles(i,current);
    float error=MaxF(AngleError(angles[1],current[1]),AngleError(angles[0],current[0]));
    act[i].deviation=error;
    act[i].syncAt=t+0.085;
    // Never snap a smoothed command to the target. A persistent engine
    // override is corrected in small increments from the observed view.
    if (error<=27.0) { sense[i].drift=0; return; }
    if (cvTurn && cvTurn.FloatValue>0.0)
    {
        if (++sense[i].drift<3) return;
        float step[3];
        float amount=MinF(5.0,cvTurn.FloatValue*0.015)/error;
        step[0]=Clamp(ShortAngle(current[0])+ShortAngle(angles[0]-current[0])*amount,-89.0,89.0);
        step[1]=ShortAngle(current[1]+ShortAngle(angles[1]-current[1])*amount);
        TeleportEntity(i,NULL_VECTOR,step,NULL_VECTOR);
        act[i].corrections++;
        if (j) mask&=~IN_ATTACK;
    }
    else
    {
        // Only adjust view on the fake client. No change to origin or velocity.
        TeleportEntity(i,NULL_VECTOR,angles,NULL_VECTOR);
        act[i].corrections++;
        if (error>52.0 && j) mask&=~IN_ATTACK;
    }
}

// The command has already been rate-limited in TurnView. NextBot can write
// a different absolute eye angle between two commands. Replaying a delta
// from that moving baseline makes turning stall forever. Send the smoothed
// absolute angle instead, and sample the real eyes before allowing a swing.
void AlignEyes(int i,float t,int &mask,const float look[3])
{
    if (!cvSync.BoolValue || !cvTurn || cvTurn.FloatValue<=0.0 || !cvEye || !cvEye.BoolValue ||
        !pilot[i].lastTurn || (b[i].boss && (cap[i].charging || (activeRule[i]>=0 && ruleRest[i]>t)))) return;
    float observed[3];
    GetClientEyeAngles(i,observed);
    float error=MaxF(FloatAbs(ShortAngle(look[1]-observed[1])),FloatAbs(ShortAngle(look[0]-observed[0])));
    act[i].deviation=error;
    if (error>8.0 || (b[i].boss && error>1.8) || (error>2.3 && t>=act[i].syncAt))
    {
        TeleportEntity(i,NULL_VECTOR,look,NULL_VECTOR);
        act[i].syncAt=t+0.044;
        act[i].corrections++;
        if (error>32.0) fight[i].facingFix++;
        GetClientEyeAngles(i,observed);
    }
    if ((mask&(IN_ATTACK|IN_ATTACK2)) && (FloatAbs(ShortAngle(look[1]-observed[1]))>17.0 ||
        FloatAbs(ShortAngle(look[0]-observed[0]))>17.0))
    {
        mask&=~IN_ATTACK;
        if (!mainBoss[i] && (role[i]==TFClass_Pyro || (role[i]==TFClass_DemoMan && !fight[i].trackArc))) mask&=~IN_ATTACK2;
        fight[i].wrongSide++;
    }
}
void FaceRoute(int i)
{
    if (!b[i].walk || D2(b[i].move,NULL_VECTOR)<22.0) return;
    float p[3];
    Offset(eye[i],Yaw(NULL_VECTOR,b[i].move),300.0,p);
    Aim(i,p);
}
bool StalledHunt(int i)
{
    if (!mainBoss[i] || cap[i].charging || inFlight[i] || Harm(pos[i]) || sense[i].facingTarget) return false;
    if (GuideShelf(i))
    {
        FaceRoute(i);
        return true;
    }
    if (!grounded[i]) return false;
    if (fight[i].clearBy>now && D(pos[i],fight[i].clearGoal)>43.0 && !Harm(fight[i].clearGoal))
    {
        Move(i,fight[i].clearGoal,24.0);
        FaceRoute(i);
        Label(i,"clear-overhang");
        return true;
    }
    if (!fight[i].idleSince || D(pos[i],fight[i].idleFrom)>143.0)
    {
        fight[i].idleFrom=pos[i];
        fight[i].idleSince=now;
        return false;
    }
    if (now-fight[i].idleSince<1.55 || now<fight[i].nextFix) return false;
    fight[i].nextFix=now+1.32;
    fight[i].idleSince=now;
    fight[i].noContact++;
    act[i].stalls++;
    RememberBlock(i);
    nextPlan[i]=sense[i].huntBy=sense[i].passBy=b[i].jumpEnd=0.0;
    pathOK[i]=false;
    remain[i]=navEdge[i]=pathGoal[i]=0;
    tac[i].evadeUntil=b[i].edgeUntil=b[i].unstuck=0.0;
    if (ShelfExit(i,0))
    {
        act[i].stepAway=b[i].dropUntil;
        fight[i].shelfDrops++;
        FaceRoute(i);
        return true;
    }
    if (OpenRoute(i))
    {
        Move(i,fight[i].clearGoal,22.0);
        FaceRoute(i);
        Label(i,"clear-overhang");
        return true;
    }
    if (TakePass(i,false))
    {
        Steer(i,sense[i].pass,17.0);
        FaceRoute(i);
        Label(i,"hunt-detour");
        return true;
    }
    return false;
}
bool OpenRoute(int i)
{
    float best=-NEVER,base=pilot[i].lastTurn ? DegToRad(pilot[i].facing[1]) : b[i].avoidYaw;
    for (int k;k<16;k++)
    {
        if (k>4 && OutOfTime()) break;
        float yaw=base+float(k%8)*0.785398,p[3],q[3],v[3];
        Offset(pos[i],yaw,k<8 ? 216.0 : 118.0,p);
        if (!Floor(p,q,84.0) || !LineWalk(pos[i],q) || Clearance(q,q,4.0)<0.99 || LiftOnLine(pos[i],q)>=0) continue;
        float score=D2(pos[i],q)+(RoomAbove(q,195.0) ? 420.0 : 0.0);
        Offset(q,yaw,98.0,v);
        if (Clearance(q,v)>0.98) score+=65.0;
        if (sense[i].badBy>now && D(q,sense[i].bad)<113.0) score-=500.0;
        if (score>best) { best=score; fight[i].clearGoal=q; }
    }
    if (best<=-NEVER) return false;
    sense[i].bad=fight[i].clearGoal;
    sense[i].badBy=now+6.0;
    fight[i].clearBy=now+1.25;
    return true;
}
bool RunHeadroom(int i,float yaw,float dz)
{
    float p[3],q[3];
    Offset(pos[i],yaw,44.0,p);
    p[2]+=102.0;
    Offset(pos[i],yaw,114.0,q);
    q[2]+=Clamp(206.0+dz*0.38,162.0,347.0);
    return Clearance(pos[i],p,6.0,80.0)>0.987 && Clearance(p,q,6.0,80.0)>0.987;
}

float ShortAngle(float a)
{
    if (a>180.0) a-=360.0;
    if (a< -180.0) a+=360.0;
    return a;
}
// Separate commanded view from the next target and from the world-space
// velocity. Apply an angular speed cap to the combined pitch/yaw change.
void TurnView(int i,float t,int &mask,float angles[3])
{
    if (!cvTurn || cvTurn.FloatValue<=0.0) { pilot[i].lastTurn=0.0; return; }
    float dt=t-pilot[i].lastTurn;
    if (pilot[i].lastTurn<=0.0 || dt>0.28 || dt<0.0)
    {
        GetClientEyeAngles(i,pilot[i].facing);
        pilot[i].facing[0]=ShortAngle(pilot[i].facing[0]);
        pilot[i].facing[1]=ShortAngle(pilot[i].facing[1]);
        pilot[i].turnSpeed=0.0;
        dt=0.015;
    }
    dt=MinF(dt,0.05);
    pilot[i].lastTurn=t;
    float dy=ShortAngle(angles[1]-pilot[i].facing[1]);
    float dp=Clamp(ShortAngle(angles[0]),-89.0,89.0)-pilot[i].facing[0];
    float diff=SquareRoot(dy*dy+dp*dp);
    float rate=MaxF(cvTurn.FloatValue,30.0);
    float speedCap=MinF(rate,72.0+diff*11.0);
    pilot[i].turnSpeed=MinF(speedCap,pilot[i].turnSpeed+dt*rate*9.0);
    float step=MinF(diff,dt*pilot[i].turnSpeed);
    float k=diff>0.0001 ? step/diff : 1.0;
    angles[0]=Clamp(pilot[i].facing[0]+dp*k,-89.0,89.0);
    angles[1]=ShortAngle(pilot[i].facing[1]+dy*k);
    angles[2]=0.0;
    pilot[i].facing=angles;
    pilot[i].turnLeft=diff-step;
    float tolerance=shop[i].wrenchAim ? 12.0 : (act[i].focus && act[i].focusKind==view_as<int>(Melee) ? 19.0 : 6.0);
    if ((mask&IN_ATTACK) && diff-step>tolerance)
    {
        mask&=~IN_ATTACK;
        pilot[i].delayed++;
    }
}

// ---- Boss and mercenary roles --------------------------------------------
float ThreatScore(TFClassType job, float d, float dmg, bool visible, bool lock, bool nest)
{
    float s=1400.0-DivDistance(d);
    if (job==TFClass_Medic) s+=480.0;
    if (job==TFClass_Engineer) s+=nest ? 470.0 : 390.0;
    if (job==TFClass_Sniper) s+=MinF(680.0,dmg*0.86);
    if (job==TFClass_Heavy) s+=115.0;
    s+=MinF(1750.0,dmg*1.48);
    if (visible) s+=245.0;
    if (lock) s+=230.0;
    if (visible && d<160.0) s+=4650.0-d*12.0;
    else if (visible && d<320.0) s+=760.0;
    return s;
}
float DivDistance(float d) { return d<1150.0 ? d*0.69 : 793.5+(d-1150.0)*0.245; }
int OwnBuilding(int i, bool tower)
{
    int n=tower ? sentries : dispensers;
    for (int k; k<n; k++)
    {
        int e=EntRefToEntIndex(tower ? sentry[k] : disp[k]);
        if (Entity(e) && Owner(e,"m_hBuilder")==i && !Prop(e,"m_bCarried") && !Prop(e,"m_bPlacing")) return e;
    }
    return -1;
}
void Target(int i, int j)
{
    if (b[i].target!=j)
    {
        if (j>0 && (minion[j] || robot[j])) fight[i].intercepts++;
        fight[i].faceSlot=0;
        act[i].checkAim=0.0;
        b[i].target=j;
        b[i].targetSince=now;
        b[i].failures=0;
        nextPlan[i]=0.0;
    }
}
int Hunt(int i, int &danger)
{
    float best=-NEVER, dangerDist=795.0;
    sense[i].facingTarget=0;
    int target, backup;
    float closest=NEVER;
    for (int j=1; j<=MaxClients; j++)
    {
        if (!alive[j] || team[j]==team[i] || hidden[j]) continue;
        float d=D(pos[i],pos[j]);
        bool seenNow=Visible(i,j);
        if (!Perceive(i,j,d,seenNow)) continue;
        if (invuln[j])
        {
            if (seenNow && !Cond(j,TFCond_Bonked) && d<dangerDist && !invuln[i])
            {
                dangerDist=d;
                danger=j;
            }
            continue;
        }
        if (d<closest) { closest=d; backup=j; }
        if (d>g_CvarBossRange.FloatValue) continue;
        float recent=ThreatAt(i,j,now);
        bool nest=role[j]==TFClass_Engineer && OwnBuilding(j,true)>0;
        float s=ThreatScore(role[j],d,recent,seenNow,b[i].target==j,nest);
        if (!seenNow && FloatAbs(pos[i][2]-pos[j][2])>68.0 && D2(pos[i],pos[j])<350.0)
            s-=now-b[i].targetSince>2.5 && b[i].target==j ? 820.0 : 395.0;
        if (b[i].ignore==j && b[i].ignoreUntil>now && (!seenNow || d>160.0)) s-=3000.0;
        if (b[i].target==j && !seenNow && now-b[i].targetSince>7.0 && b[i].blocked>now) s-=1200.0;
        if (s>best) { best=s; target=j; }
    }
    return target ? target : backup;
}
bool AssaultSentry(int i, float playerDist)
{
    if (playerDist<235.0 || (playerDist<355.0 && b[i].target>0 && Visible(i,b[i].target))) return false;
    act[i].focus=0;
    int pick;
    float closest=MinF(playerDist+70.0,615.0);
    float point[3];
    for (int k; k<sentries; k++)
    {
        float p[3];
        int e=EntRefToEntIndex(sentry[k]);
        if (!ObjPos(sentry[k],p) || Prop(e,"m_iTeamNum")==team[i] || Prop(e,"m_bDisabled")) continue;
        float d=D(pos[i],p);
        p[2]+=32.0;
        if (d<closest && (!cvReaction || cvReaction.FloatValue<=0.0 || InView(i,p)) && Sight(eye[i],p,e)) { closest=d; pick=e; point=p; }
    }
    if (!pick) return false;
    int w;
    Kind kind=SelectWeapon(i,closest,true,w);
    Aim(i,point);
    point[2]-=32.0;
    if (closest<74.0) Stop(i);
    else Move(i,point,50.0);
    if (gun[i]==w && w>0 && closest<=Reach(kind)) b[i].keys|=IN_ATTACK;
    Label(i,"sentry");
    return true;
}
void BossTurn(int i, BossData boss)
{
    if (now>=cap[i].refresh) Analyse(i,boss);
    if (cap[i].charging && cap[i].until<=now) cap[i].charging=0;
    WatchBurst(i,gun[i]);
    int danger;
    int j=Hunt(i,danger);
    if (danger) j=danger;
    // A close sound behind the current fight interrupts a distant lock.
    // Turn toward the cue, never attack the unseen player by index.
    if (j && !danger && !cap[i].charging && fight[i].checkNearBy>now && now>=sense[i].cueAt &&
        D(pos[i],pos[j])>235.0 && Cosine(Yaw(eye[i],sense[i].cue)-Yaw(eye[i],eye[j]))<0.32)
    {
        act[i].focus=0;
        b[i].keys&=~IN_ATTACK;
        Aim(i,sense[i].cue);
        if (grounded[i]) Stop(i);
        Label(i,"near-sound");
        return;
    }
    Target(i,j);
    if (!j)
    {
        cap[i].allowRage=0.0;
        if (sentries && !sense[i].facingTarget && now>=sense[i].cueBy && !cap[i].charging &&
            !b[i].dropUntil && fight[i].clearBy<=now && AssaultSentry(i,650.0))
        {
            if (b[i].keys&IN_ATTACK) fight[i].idleSince=0.0;
            else if (StalledHunt(i)) b[i].keys&=~IN_ATTACK;
            return;
        }
        if (act[i].stepAway<=now) b[i].dropUntil=0.0;
        if (cvReaction && cvReaction.FloatValue>0.0) SearchView(i);
        else if (!StalledHunt(i)) Label(i,"search");
        return;
    }
    fight[i].idleSince=0.0;
    float d=D(pos[i],pos[j]);
    bool visible=Visible(i,j);
    if (visible)
    {
        sense[i].seenAt=now;
        sense[i].lastPos=pos[j];
        sense[i].scanAt=0.0;
    }
    bool retreat=danger!=0;
    if (!retreat && d>225.0 && fight[i].clearBy>now && D(pos[i],fight[i].clearGoal)>47.0 &&
        !Harm(fight[i].clearGoal) && !cap[i].charging)
    {
        Move(i,fight[i].clearGoal,20.0);
        FaceRoute(i);
        Label(i,"clear-overhang");
        return;
    }
    fight[i].clearBy=0.0;
    if (!retreat && Descent(i,j))
    {
        Attack(i,j,d,visible,true);
        Rage(i,boss,d,false);
        return;
    }
    b[i].dropUntil=0.0;
    if (retreat)
    {
        Aim(i,eye[j]);
        Retreat(i,j,0.34*b[i].stride);
        Label(i,"evade-uber");
    }
    else if (StrafeThreat(i,true))
    {
        Attack(i,j,d,visible,true);
        retreat=true;
    }
    else if (!AssaultSentry(i,d))
    {
        Kind kind=Attack(i,j,d,visible,true);
        float horizontal=D2(pos[i],pos[j]), h=pos[i][2]-pos[j][2];
        if (ClimbTurn(i,j,visible,d))
        {
            Rage(i,boss,d,false);
            return;
        }
        if (visible && !grounded[i] && h>81.0 && horizontal<455.0 && speed[i][2]<135.0)
        {
            float p[3];
            p=pos[j];
            float t=Clamp((speed[i][2]+SquareRoot(speed[i][2]*speed[i][2]+1600.0*(h-81.0)))/800.0,0.04,0.5);
            for (int k; k<2; k++) p[k]+=t*(speed[j][k]-speed[i][k]*0.55);
            Drive(i,Yaw(pos[i],p));
            Label(i,"stomp");
        }
        else if (visible && kind!=Melee && kind!=None && d<Reach(kind)*0.72 && d>195.0 &&
            (!RushStyle(i) || (d>529.0 && now-sense[i].lastBullet<0.4 && now-act[i].lastDamage<0.9)))
        {
            float side[3];
            Offset(pos[i],Yaw(pos[i],pos[j])+1.34*b[i].stride,148.0,side);
            Steer(i,side);
            Label(i,"ranged");
        }
        else
        {
            float p[3];
            p=pos[j];
            if (visible && d<320.0)
                for (int k; k<2; k++) p[k]+=speed[j][k]*MinF(0.115,d/1750.0);
            Move(i,p,0.0);
            Label(i,"chase");
            // Ordinary jumps are requested by the obstacle scanner only.

        }
    }
    if (!retreat) AirPlay(i,d,pos[j][2]-pos[i][2]>32.0);
    if (!RuleTurn(i,boss,d,visible,retreat)) Mobility(i,j,boss,d,visible,retreat);
    Rage(i,boss,d,retreat);
}

float PocketWeight(TFClassType job)
{
    switch (job)
    {
        case TFClass_Heavy: return 700.0;
        case TFClass_DemoMan: return 600.0;
        case TFClass_Pyro: return 500.0;
        case TFClass_Engineer: return 400.0;
        case TFClass_Sniper: return 300.0;
        case TFClass_Medic: return 200.0;
    }
    return 100.0;
}
int Pocket(int i)
{
    float best=-NEVER;
    int pick,eng;
    float home[3];
    int base;
    if (cvAnchor && cvAnchor.BoolValue) base=TeamBase(i,home,eng);
    for (int j=1; j<=MaxClients; j++)
    {
        if (j==i || !alive[j] || team[j]!=team[i] || hidden[j] || mainBoss[j] || minion[j] || (b[i].skipRef==j && b[i].skipUntil>now)) continue;
        float d=D(pos[i],pos[j]);
        float weight=PocketWeight(role[j])-d*0.045;
        if (base || eng)
        {
            if (role[j]==TFClass_Heavy && D(pos[j],home)<415.0) weight+=310.0;
            if (j==eng && D(pos[j],home)<390.0) weight+=345.0;
            if (j==eng && hp[j]<maxHP[j]*0.6) weight+=135.0;
        }
        if (preferred[i]==j) weight+=44.0;
        if (hp[j]<maxHP[j]*0.42 && d<400.0) weight+=165.0;
        if (d>1500.0) weight-=420.0;
        if (beamCount[j]>0 && b[i].lastHeal!=j) weight-=145.0;
        if (weight>best) { best=weight; pick=j; }
    }
    preferred[i]=pick;
    return pick;
}
bool JobFree(int i, int ref)
{
    if (ref==b[i].skipRef && now<b[i].skipUntil) return false;
    for (int j=1; j<=MaxClients; j++)
        if (j!=i && alive[j] && b[j].controlled && b[j].job==ref && b[j].valid>now) return false;
    return true;
}
bool Exposed(float distance,float radius,bool sight)
{
    return distance<radius*(sight ? 1.0 : 0.68);
}
bool SafePatient(int i,const float spot[3])
{
    if (Harm(spot)) return false;
    float view[3];
    view=spot;
    view[2]+=39.0;
    for (int j=1; j<=MaxClients; j++)
    {
        if (!alive[j] || team[j]==team[i] || (!mainBoss[j] && !minion[j])) continue;
        float r=g_CvarMedicDanger.FloatValue*(mainBoss[j] ? 1.0 : 0.55);
        float d=D(pos[j],spot);
        if (d<r && Exposed(d,r,Sight(eye[j],view))) return false;
    }
    return true;
}
void MarkerPoint(int e,float p[3],int aimMode=0)
{
    float lo[3],hi[3];
    if (Box(e,lo,hi) && hi[2]-lo[2]>1.0)
    {
        AddVectors(lo,hi,p);
        ScaleVector(p,0.5);
        if (aimMode) p[2]+=(hi[2]-lo[2])*(aimMode==1 ? 0.22 : -0.22);
    }
    else
    {
        GetEntPropVector(e,Prop_Send,"m_vecOrigin",p);
        p[2]+=aimMode==1 ? 6.0 : (aimMode==2 ? 29.0 : 16.0);
    }
}
bool BeamRange(int i,int ent,const float point[3],int linked)
{
    return D(eye[i],point)<(linked==ent ? 483.0 : 386.0) && Sight(eye[i],point,ent);
}
bool AnswerCall(int i,int enemy,int linked,int &job,float goal[3])
{
    int choice;
    float limit=g_CvarMedicCallRange.FloatValue;
    float best=NEVER;
    if (!SafePatient(i,pos[i])) return false;
    for (int j=1; j<=MaxClients; j++)
    {
        if (!alive[j] || team[j]!=team[i] || callUntil[j]<now || reserved[j] || IsFakeClient(j)) continue;
        if (float(hp[j])>=float(maxHP[j])*g_CvarMedicSurplus.FloatValue)
        {
            callUntil[j]=0.0;
            callRest[j]=now+4.0;
            continue;
        }
        if (!JobFree(i,j) || !SafePatient(i,pos[j])) continue;
        float d=D(pos[i],pos[j]);
        float score=d+(float(hp[j])/float(maxHP[j]))*280.0-(j==b[i].job ? 350.0 : 0.0);
        if (d<=limit && score<best) { best=score; choice=j; }
    }
    if (choice && (BeamRange(i,choice,eye[choice],linked) || Plan(i,pos[choice],enemy,limit*1.35)))
    {
        reserved[choice]=i;
        job=choice;
        goal=pos[choice];
        return true;
    }
    return false;
}
// Plan to the *beam position*. The marker can be hovering over a lip, a prop
// or a dangerous floor. Walking to the entity origin is rarely necessary.
void RescueProgress(int i,int ref,const float point[3])
{
    float distance=D(pos[i],point);
    if (act[i].rescueRef!=ref || now-act[i].rescueAt>cvLoopTime.FloatValue+2.0 || distance<act[i].rescueRange-72.0)
    {
        act[i].rescueAt=now;
        act[i].rescueRange=distance;
        if (act[i].rescueRef!=ref) act[i].oldStandUntil=0.0;
        act[i].rescueRef=ref;
    }
    if (now-act[i].rescueAt<cvLoopTime.FloatValue || tac[i].standRef!=ref || !grounded[i] || inFlight[i]) return;
    act[i].rescueAt=now;
    act[i].rescueRange=distance;
    act[i].oldStand=tac[i].rescueStand;
    act[i].oldStandUntil=now+3.5;
    act[i].standChanges++;
    tac[i].standRef=0;
    remain[i]=navEdge[i]=pathGoal[i]=0;
    nextPlan[i]=0.0;
    pathOK[i]=false;
}
bool RescueStand(int i,int enemy,int ref,int ent,const float point[3],float goal[3],float limit)
{
    RescueProgress(i,ref,point);
    float base=Yaw(point,pos[i]);
    for (int k; k<9; k++)
    {
        float ground[3],view[3],probe[3];
        if (!k)
        {
            if (tac[i].standRef!=ref || now>tac[i].nextStand) continue;
            probe=tac[i].rescueStand;
        }
        else
        {
            float yaw=base;
            if (k==2) yaw=Yaw(pos[enemy],point);
            if (k>=3) yaw+=(k%2 ? 1.0 : -1.0)*float((k-1)/2)*0.94;
            Offset(point,yaw,k==8 ? 32.0 : (k>4 ? 165.0 : 281.0),probe);
        }
        if (act[i].oldStandUntil>now && D2(probe,act[i].oldStand)<122.0) continue;
        if (!Floor(probe,ground,265.0) || !SafePatient(i,ground) || Clearance(ground,ground,2.0)<0.99) continue;
        view=ground;
        view[2]+=62.0;
        if (D(view,point)>361.0 || !Sight(view,point,ent)) continue;
        if (!Plan(i,ground,enemy,limit*1.55)) continue;
        fight[i].rescueUntil=now+0.68;
        goal=ground;
        tac[i].standRef=ref;
        tac[i].rescueStand=ground;
        tac[i].nextStand=now+1.65;
        return true;
    }
    return false;
}
bool Rescue(int i,int enemy,int linked,int &job,float goal[3])
{
    tac[i].rescueBlock=1;
    if (!revives) return false;
    if (!SafePatient(i,pos[i]) && (!invuln[i] || Harm(pos[i])))
    {
        tac[i].rescueBlock=2;
        return false;
    }
    int options[6],count;
    float weights[6],limit=g_CvarMedicReviveRange.FloatValue;
    tac[i].rescueBlock=3;
    for (int k; k<revives; k++)
    {
        b[i].resChecks++;
        int ref=markers[k],e=EntRefToEntIndex(ref);
        float p[3],point[3];
        if (!ObjPos(ref,p,team[i])) continue;
        int owner=Owner(e,"m_hOwner");
        if (owner<1) owner=Owner(e,"m_hOwnerEntity");
        if (owner<1 || owner>MaxClients || !IsClientInGame(owner) || IsPlayerAlive(owner) || GetClientTeam(owner)!=team[i]) continue;
        if (!JobFree(i,ref)) { tac[i].rescueBlock=4; continue; }
        float age=markerHandle[owner]==ref ? now-markerTime[owner] : 0.2;
        if (age<0.11) { tac[i].rescueBlock=5; continue; }
        float d=D(pos[i],p);
        if (d>limit) { tac[i].rescueBlock=6; continue; }
        MarkerPoint(e,point);
        float score=d-MinF(310.0,age*13.0)-MinF(195.0,float(Prop(e,"m_iHealth"))*1.6);
        if (ref==b[i].job) score-=520.0;
        if (BeamRange(i,e,point,linked)) score-=2100.0;
        if (linked==e) score-=4000.0;
        if (ref==b[i].job && now-b[i].markerChange<1.2) score-=580.0;
        if (role[owner]==TFClass_Medic) score-=270.0;
        score-=MinF(580.0,MaxF(0.0,age-15.0)*42.0);
        int place=count;
        while (place>0 && weights[place-1]>score)
        {
            if (place<sizeof(options)) { options[place]=options[place-1]; weights[place]=weights[place-1]; }
            place--;
        }
        if (place<sizeof(options))
        {
            options[place]=ref;
            weights[place]=score;
            if (count<sizeof(options)) count++;
        }
    }
    if (!count) return false;
    for (int k;k<count;k++)
    {
        if (k>=2 && OutOfTime()) break;
        int ref=options[k];
        int e=EntRefToEntIndex(ref);
        float point[3];
        MarkerPoint(e,point);
        if (BeamRange(i,e,point,linked))
        {
            goal=pos[i];
            act[i].rescueRef=0;
            navEdge[i]=remain[i]=0;
        }
        else if (!RescueStand(i,enemy,ref,e,point,goal,limit))
        {
            if (ref!=b[i].job || ref!=tac[i].standRef || now>=fight[i].rescueUntil ||
                !SafePatient(i,tac[i].rescueStand) || !remain[i] || !pathOK[i] || pathDanger[i]!=enemy) continue;
            goal=tac[i].rescueStand;
        }
        tac[i].rescueBlock=0;
        job=ref;
        return true;
    }
    tac[i].rescueBlock=7;
    return false;
}
void Medic(int i, int enemy)
{
    int med=GetPlayerWeaponSlot(i,1);
    float d=D(pos[i],pos[enemy]);
    bool los=Visible(i,enemy);
    if (WeaponKind(med,1)!=Medigun)
    {
        tac[i].rescueBlock=8;
        b[i].job=0;
        if (Restock(i,enemy,d,los,true)) return;
        Attack(i,enemy,d,los,false);
        if (d<400.0) Retreat(i,enemy); else Move(i,pos[enemy],330.0);
        Label(i,"medic-no-beam");
        return;
    }
    Want(i,med);
    int linked=Owner(med,"m_hHealingTarget");
    bool release=Prop(med,"m_bChargeRelease")!=0;
    bool uber=HasEntProp(med,Prop_Send,"m_flChargeLevel") && GetEntPropFloat(med,Prop_Send,"m_flChargeLevel")>=0.998;
    int job, pocket=Pocket(i);
    float goal[3];
    bool baseRisk=!release && !invuln[i] && (BaseThreat(i,enemy) || (sense[i].medicFallBack>now && d<720.0));
    bool emergency=baseRisk || (!release && !invuln[i] && los && d<MinF(285.0,g_CvarMedicDanger.FloatValue));
    bool task=!emergency && Rescue(i,enemy,linked,job,goal);
    if (task)
    {
        if (b[i].supply) ReleaseSupply(i,false);
        act[i].escapeUntil=act[i].stepAway=0.0;
        b[i].roamUntil=0.0;
        if (b[i].job!=job) fight[i].rescues++;
    }
    if (emergency) tac[i].rescueBlock=2;
    bool urgent=!invuln[i] && !release && !task && (emergency || (los && d<430.0) || tac[i].rescueBlock==2);
    if (!task && !urgent && !release && !invuln[i] && hp[i]<maxHP[i]*0.44 && Restock(i,enemy,d,los,true)) return;
    if (!task && !urgent && !release && SafePatient(i,pos[i]) && DistantHeal(i,linked)) return;
    if (task || urgent || release) act[i].boltUntil=0.0;
    if (!task && !urgent && !release) task=AnswerCall(i,enemy,linked,job,goal);
    if (!task && !urgent && !release && (!pocket || (hp[pocket]>=maxHP[pocket]*0.90 && d>680.0))
        && Restock(i,enemy,d,los,true)) return;
    if (!task)
    {
        if (release && linked>0 && linked<=MaxClients && alive[linked]) pocket=linked;
        if (pocket) { job=pocket; goal=pos[pocket]; }
    }
    if (job!=b[i].job)
    {
        b[i].job=job;
        b[i].jobSince=now;
        b[i].markerChange=now;
        b[i].markerHP=0;
        if (job<0 || job>MaxClients)
        {
            b[i].resAttempts++;
            Record("revive-start uid=%d marker=%d",GetClientUserId(i),EntRefToEntIndex(job));
        }
        b[i].retry=now;
    }
    if (!job)
    {
        b[i].lastHeal=0;
        if (urgent && uber && med==gun[i]) b[i].keys|=IN_ATTACK2;
        else Attack(i,enemy,d,los,false);
        if (urgent && !uber) { MedCover(i,enemy); return; }
        if (d<550.0 && !invuln[i]) Retreat(i,enemy);
        else Move(i,pos[enemy],375.0);
        Label(i,"medic-alone");
        return;
    }
    bool marker=job<0 || job>MaxClients;
    int ent=marker ? EntRefToEntIndex(job) : job;
    float point[3];
    if (marker)
    {
        if (!Entity(ent)) { b[i].job=0; return; }
        int health=Prop(ent,"m_iHealth");
        if (health>b[i].markerHP && b[i].markerHP>0 && linked==ent) fight[i].rescueSuccess++;
        if (health>b[i].markerHP)
        {
            b[i].markerHP=health;
            b[i].markerChange=now;
        }
        if (linked==ent)
        {
            if (!b[i].beamTicks || tac[i].lastTap+0.6<now) tac[i].rescues++;
            tac[i].lastTap=now;
            b[i].beamTicks++;
        }
        if (now-b[i].markerChange>2.8 && now-b[i].jobSince>2.8 && linked!=ent &&
            D(pos[i],goal)<68.0 && D(eye[i],pos[enemy])>365.0 && revives>1)
        {
            b[i].skipRef=job;
            b[i].skipUntil=now+1.2;
            tac[i].standRef=0;
        }
        MarkerPoint(ent,point,linked==ent ? 0 : RoundToFloor((now-b[i].jobSince)*1.65)%3);
    }
    else
    {
        point=eye[job];
        point[2]-=15.0;
    }
    bool clear=Sight(eye[i],point,ent);
    float dist=D(eye[i],point);
    bool wantBeam=true;
    if (!marker && !release && !urgent)
        wantBeam=(!task && callRest[job]<now) || hp[job]<maxHP[job]*g_CvarMedicSurplus.FloatValue;
    if (!wantBeam && linked==ent && med==gun[i])
    {
        // Detach even when auto-heal remains latched on button release.
        int primary=GetPlayerWeaponSlot(i,0);
        if (Entity(primary)) Want(i,primary);
    }
    if (clear && dist<=(linked==ent ? 483.0 : 386.0) && wantBeam)
    {
        Aim(i,point);
        if (med==gun[i])
        {
            if (b[i].lastHeal==job || linked<1 || linked==ent) b[i].keys|=IN_ATTACK;
            if (marker && linked>0 && linked!=ent && now-b[i].retry>0.45)
            {
                b[i].keys&=~IN_ATTACK;
                b[i].retry=now;
            }
            b[i].lastHeal=job;
            if (linked==ent) b[i].retry=now;
            else if (now-b[i].retry>0.85)
            {
                b[i].keys&=~IN_ATTACK;
                b[i].retry=now;
            }
        }
    }
    else b[i].lastHeal=0;
    if (med==gun[i] && uber && !release && !marker && (urgent || (linked==ent && (d<725.0 || D(pos[job],pos[enemy])<510.0) && los)))
        b[i].keys|=IN_ATTACK2;
    if (urgent && (!uber || med!=gun[i]))
    {
        MedCover(i,enemy);
    }
    else if (task)
    {
        if (clear && dist<=(linked==ent ? 483.0 : 386.0))
        {
            if (marker && linked!=ent && now-b[i].jobSince>1.4 && now-b[i].retry<0.3)
            {
                float side[3];
                Offset(pos[i],Yaw(pos[i],point)+b[i].stride*1.57,72.0,side);
                if (SafePatient(i,side)) Steer(i,side,0.0,false,true);
                else Stop(i);
            }
            else Stop(i);
        }
        else Follow(i,goal,marker ? 8.0 : (clear ? 185.0 : 0.0),true);
        Label(i,marker ? "revive" : "human-call");
    }
    else
    {
        if (!release && !invuln[i] && !uber && los && d<660.0 && SegmentDist(pos[enemy],pos[i],goal)<330.0)
        {
            Retreat(i,enemy,0.64*b[i].stride);
            Label(i,"protect-beam");
            return;
        }
        if (dist>295.0 || !clear) Move(i,goal,clear ? 185.0 : 0.0);
        else if (d<610.0 && !release && !invuln[i]) Retreat(i,enemy,0.35*b[i].stride);
        else if (dist<105.0 && !release) Retreat(i,job);
        else Stop(i);
        Label(i,release ? "uber-push" : "pocket");
    }
    if ((now-b[i].retry>3.2 && now-b[i].jobSince>4.0 && b[i].blocked>now)
        || (now-b[i].jobSince>(marker ? 18.0 : 7.0) && linked!=ent && wantBeam)
        || (marker && linked==ent && now-b[i].markerChange>6.5))
    {
        b[i].skipRef=job;
        b[i].skipUntil=now+(marker ? 1.4 : 5.0);
        if (marker)
        {
            tac[i].standRef=0;
            tac[i].rescueBlock=9;
            if (g_CvarDebug.BoolValue) Record("revive-retry uid=%d ent=%d linked=%d hp=%d",GetClientUserId(i),ent,linked,b[i].markerHP);
        }
        b[i].job=0;
    }
}


// Heal the wounded at range, but never give up an active rescue or an uber.
// A short weapon commitment lets the crossbow deploy before primary attack.
float BoltRank(float distance,float lost,bool call,bool busy,bool current)
{
    return lost*900.0-distance*0.16+(call ? 355.0 : 0.0)-(busy ? 165.0 : 0.0)+(current ? 250.0 : 0.0);
}
bool DistantHeal(int i,int linked)
{
    if (!cvCrossbow.BoolValue || now<act[i].boltRest) return false;
    int w=GetPlayerWeaponSlot(i,0);
    if (!Crossbow(w)) return false;
    if (linked>0 && linked<=MaxClients && alive[linked] && hp[linked]<maxHP[linked]*0.67) return false;
    int clip=Magazine(w,Bolt);
    if (clip<1 && Reserve(i,w,0)<=0) return false;
    int pick;
    float best=-NEVER,aim[3];
    for (int j=1;j<=MaxClients;j++)
    {
        if (i==j || !alive[j] || team[j]!=team[i] || hidden[j] || minion[j] || mainBoss[j] || maxHP[j]<=0) continue;
        float d=D(eye[i],eye[j]);
        int missing=maxHP[j]-hp[j];
        if (d<392.0 || d>2220.0 || missing<22 || !Visible(i,j)) continue;
        float score=BoltRank(d,float(missing)/float(maxHP[j]),callUntil[j]>now,beamCount[j]>0,act[i].boltTarget==j);
        if (score<=best) continue;
        float end[3],half[3],lead=Clamp(d/2400.0,0.02,0.9);
        end=pos[j];
        end[2]+=Clamp((eye[j][2]-pos[j][2])*0.63,22.0,57.0);
        for (int x; x<2; x++) end[x]+=speed[j][x]*lead;
        if (!grounded[j]) end[2]+=Clamp(speed[j][2]*lead-400.0*lead*lead,-45.0,115.0);
        end[2]+=78.0*lead*lead;
        AddVectors(eye[i],end,half);
        ScaleVector(half,0.5);
        half[2]+=19.5*lead*lead;
        if (!Sight(eye[i],half) || !Sight(half,end)) continue;
        best=score;
        pick=j;
        aim=end;
    }
    if (!pick) { act[i].boltTarget=0; return false; }
    if (act[i].boltTarget!=pick || act[i].boltUntil==0.0)
    {
        act[i].boltTarget=pick;
        act[i].boltUntil=now+1.42;
    }
    if (now>=act[i].boltUntil)
    {
        act[i].boltUntil=0.0;
        act[i].boltRest=now+1.4;
        return false;
    }
    Want(i,w);
    Aim(i,aim);
    b[i].lastHeal=b[i].job=0;
    b[i].keys&=~(IN_ATTACK|IN_ATTACK2);
    if (gun[i]==w)
    {
        if (clip==0) b[i].keys|=IN_RELOAD;
        else if (FireReady(i,w))
        {
            b[i].keys|=IN_ATTACK;
            act[i].boltShots++;
            act[i].boltRest=now+1.65;
            act[i].boltUntil=0.0;
        }
    }
    Stop(i);
    Label(i,"heal-bolt");
    return true;
}

// ---- Supplies ------------------------------------------------------------
bool Operational(int e)
{
    return Entity(e) && !Prop(e,"m_bBuilding") && !Prop(e,"m_bDisabled") && !Prop(e,"m_bHasSapper")
        && !Prop(e,"m_bCarried") && !Prop(e,"m_bPlacing") && Prop(e,"m_iHealth",1)>0;
}
bool Pack(int ref,int ownerTeam,float p[3])
{
    if (!ObjPos(ref,p)) return false;
    int e=EntRefToEntIndex(ref);
    int flagsNow=Prop(e,"m_fEffects");
    if (HasEntProp(e,Prop_Data,"m_fEffects")) flagsNow=GetEntProp(e,Prop_Data,"m_fEffects");
    if ((flagsNow&32) || (HasEntProp(e,Prop_Data,"m_bDisabled") && GetEntProp(e,Prop_Data,"m_bDisabled"))) return false;
    int side=Prop(e,"m_iTeamNum");
    // A death pack may come from the opposite team.
    if (side>=2 && side!=ownerTeam)
    {
        char cls[32];
        GetEntityClassname(e,cls,sizeof(cls));
        if (!StrEqual(cls,"tf_ammo_pack")) return false;
    }
    return !Harm(p);
}
int LowCount(Kind kind)
{
    switch (kind)
    {
        case Flame,Rotary: return 66;
        case Shot: return 10;
        case Pistol,Bullets,Syringe: return 16;
        case Rocket,Sticky,Grenade: return 7;
        case Rifle,Bow,Flare,Bolt: return 7;
    }
    return 0;
}
int GunSupply(int i,bool &low)
{
    int total;
    bool ranged;
    low=false;
    for (int slot; slot<2; slot++)
    {
        int w=GetPlayerWeaponSlot(i,slot);
        Kind kind=WeaponKind(w,slot);
        int threshold=LowCount(kind);
        if (!threshold) continue;
        int reserveNow=Reserve(i,w,slot);
        if (reserveNow<0) continue;
        int clip=Magazine(w,kind);
        int amount=reserveNow+(clip>0 ? clip : 0);
        if (amount<=threshold && (!ranged || slot==0 || amount<=threshold/2)) low=true;
        ranged=true;
        total+=amount;
    }
    return total;
}
bool MetalBlocked(int i,int ref)
{
    for (int k; k<4; k++)
        if (tac[i].metalAvoidRef[k]==ref && tac[i].metalAvoidUntil[k]>now) return true;
    return false;
}
bool ClosestPack(int i,int what,float point[3],float range,int &ref,bool &station,bool allowDisp=true)
{
    int count=what==GET_HEALTH ? kits : boxes;
    bool known=ConnectedSet(i);
    float best=NEVER;
    ref=0;
    station=false;
    for (int k; k<count+(allowDisp ? dispensers : 0); k++)
    {
        bool building=k>=count;
        int r=building ? disp[k-count] : (what==GET_HEALTH ? meds[k] : ammo[k]);
        if (IgnorePickup(i,r) || (b[i].supplyRest>now && b[i].supplySkip==r)) continue;
        if (what==GET_METAL && (MetalBlocked(i,r) || (act[i].previousBox==r && act[i].sameBoxUntil>now))) continue;
        float p[3];
        if (building)
        {
            if (!ObjPos(r,p,team[i]) || !Operational(EntRefToEntIndex(r))) continue;
        }
        else if (!Pack(r,team[i],p)) continue;
        float d=D(pos[i],p);
        if (d>range) continue;
        float score=d+FloatAbs(p[2]-pos[i][2])*1.28;
        if (what==GET_METAL && !building && WorkshopBot(i))
        {
            if (LiftOnLine(p,p)>=0) continue;
            if (LiftOnLine(pos[i],p)>=0) score+=646.0;
            if (shop[i].source)
            {
                float home[3];
                if (ObjPos(shop[i].source,home))
                {
                    if (D(p,home)>cvScrap.FloatValue) continue;
                    if (FloatAbs(p[2]-home[2])>80.0) score+=985.0;
                    score+=D(home,p)*0.42;
                }
            }
        }
        if (FloatAbs(p[2]-pos[i][2])>90.0 && D2(pos[i],p)<170.0) score+=575.0;
        if (building)
        {
            int metalStock=Prop(EntRefToEntIndex(r),"m_iAmmoMetal",-1);
            if (what==GET_METAL && metalStock==0) score+=4200.0;
            else if (what==GET_METAL && metalStock>0 && metalStock+tac[i].metalLast<tac[i].metalGoal) score+=115.0;
            else score-=55.0;
        }
        else if (what==GET_METAL)
        {
            char item[36];
            GetEntityClassname(EntRefToEntIndex(r),item,sizeof(item));
            if (StrContains(item,"_full")>=0) score-=170.0;
            else if (StrContains(item,"_medium")>=0 || StrEqual(item,"tf_ammo_pack")) score-=87.0;
        }
        if (what!=GET_METAL && !building)
        {
            for (int c=1;c<=MaxClients;c++)
                if (i!=c && alive[c] && team[c]==team[i] && b[c].supply==r && D(pos[c],p)<d) score+=290.0;
        }
        if (!Safe(i,p,p,what==GET_METAL ? 235.0 : 260.0)) continue;
        if (!building && d<536.0 && score<best+158.0)
        {
            float base[3];
            if (Floor(p,base,88.0) && LineWalk(pos[i],base)) score-=125.0;
        }
        if (score>=best) continue;
        if (known && !CanVisit(i,p) && !(what==GET_METAL && d<545.0 &&
            (LineWalk(pos[i],p) || (d<312.0 && FloatAbs(pos[i][2]-p[2])<40.0 && WorkshopBot(i))))) continue;
        point=p;
        ref=r;
        station=building;
        best=score;
    }
    return ref!=0;
}
void ReleaseSupply(int i,bool failed)
{
    if (failed && b[i].supply)
    {
        if (b[i].supplyType==GET_METAL)
        {
            int k=tac[i].metalSkip;
            tac[i].metalSkip=(k+1)%4;
            tac[i].metalAvoidRef[k]=b[i].supply;
            tac[i].metalAvoidUntil[k]=now+10.0;
        }
        SkipPickup(i,b[i].supply,b[i].supplyType==GET_METAL ? 10.0 : 7.5,job6[i].lastReason ? job6[i].lastReason : 4);
        act[i].supplyFailures++;
        b[i].supplySkip=b[i].supply;
        b[i].supplyRest=now+6.0;
    }
    b[i].supply=b[i].supplyType=0;
    b[i].nextSupply=now+(failed ? 0.25 : 0.12);
}
bool Refill(int i,int what,int amount,float range)
{
    if (what!=b[i].supplyType && b[i].supply) ReleaseSupply(i,false);
    if (b[i].supply && (b[i].supplyUntil<now || amount>b[i].supplyInitial))
    {
        if (amount<=b[i].supplyInitial) job6[i].lastReason=5;
        ReleaseSupply(i,amount<=b[i].supplyInitial);
        return false;
    }
    float p[3];
    bool station;
    if (!b[i].supply)
    {
        if (b[i].nextSupply>now) return false;
        int ref;
        if (!ClosestPack(i,what,p,range,ref,station))
        {
            job6[i].noItem++;
            job6[i].lastReason=1;
            b[i].nextSupply=now+0.36;
            return false;
        }
        StartSupply(i,ref,what,amount,p,station);
    }
    job6[i].shopping=now+0.29;
    int e=EntRefToEntIndex(b[i].supply);
    if (!Entity(e)) { ReleaseSupply(i,false); return false; }
    char cls[40];
    GetEntityClassname(e,cls,sizeof(cls));
    station=StrEqual(cls,"obj_dispenser");
    if (station ? (!ObjPos(b[i].supply,p,team[i]) || !Operational(e)) : !Pack(b[i].supply,team[i],p))
    {
        ReleaseSupply(i,false);
        return false;
    }
    if ((!station || D(pos[i],p)>65.0) && SupplyStalled(i,p))
    {
        job6[i].lastReason=2;
        ReleaseSupply(i,true);
        return false;
    }
    if (!Safe(i,p,p,what==GET_METAL ? 217.0 : 245.0))
    {
        job6[i].lastReason=3;
        ReleaseSupply(i,true);
        return false;
    }
    float dest[3];
    dest=p;
    if (station)
    {
        if (what==GET_METAL && Prop(e,"m_iAmmoMetal",-1)==0 && boxes && now-b[i].supplyStart>1.75)
        {
            float alt[3];
            int ref;
            bool other;
            if (ClosestPack(i,what,alt,range,ref,other,false)) { ReleaseSupply(i,true); return false; }
        }
        float middle[3];
        middle=p;
        middle[2]+=34.0;
        if (D2(pos[i],p)<=66.0 && FloatAbs(pos[i][2]-p[2])<40.0 && Sight(eye[i],middle,e))
        {
            if (job6[i].wait==0.0) job6[i].wait=now;
            if (now-job6[i].wait>(what==GET_METAL ? 4.3 : 3.3) && amount<=b[i].supplyInitial && (what!=GET_METAL || boxes))
            {
                job6[i].lastReason=2;
                ReleaseSupply(i,true);
                return false;
            }
            Stop(i);
            Label(i,"wait-dispenser");
            return true;
        }
        // Meet the near face, not the centre. A diagonal has to clear
        // both axes of the player and dispenser bounding boxes.
        float a=Yaw(p,pos[i]);
        Offset(p,a,MaxF(53.0,45.1/MaxF(FloatAbs(Cosine(a)),FloatAbs(Sine(a)))),dest);
    }
    float floorPos[3];
    if (Floor(dest,floorPos,130.0)) dest=floorPos;
    if (what==GET_METAL && LocalStep(i,dest))
    {
        Label(i,"get-metal");
        return true;
    }
    if (!station && D2(pos[i],dest)>12.0 && D2(pos[i],dest)<113.0 && FloatAbs(dest[2]-pos[i][2])<36.0
        && LineWalk(pos[i],dest) && Safe(i,pos[i],dest,220.0))
    {
        Drive(i,Yaw(pos[i],dest),D2(pos[i],dest)<55.0 ? 0.6 : 1.0);
    }
    else if (!station && D2(pos[i],dest)<12.0 && FloatAbs(dest[2]-pos[i][2])<52.0)
    {
        Stop(i);
        b[i].supplyUntil=MinF(now+0.65,b[i].supplyUntil);
    }
    else if (Plan(i,dest,0,range*1.65))
    {
        float first[3];
        first=dest;
        if (remain[i]) first=centre[linkTo[path[i][remain[i]-1]]];
        if (!Safe(i,pos[i],first,235.0)) { job6[i].lastReason=3; ReleaseSupply(i,true); return false; }
        Follow(i,dest,station ? 2.0 : 6.0);
    }
    else if (!station && now-b[i].supplyStart>0.52 && !OutOfTime() && NearbyPath(i,dest,range))
    {
        Label(i,"supply-approach");
        return true;
    }
    else if ((now-b[i].supplyStart<1.85 || !fileNodes) && Safe(i,pos[i],dest,205.0) && !Harm(dest))
        Steer(i,dest,8.0);
    else if ((OutOfTime() || plans>=cvBudget.IntValue) && now-b[i].supplyStart<2.5)
    {
        Stop(i);
        Label(i,"supply-plan");
        return true;
    }
    else { job6[i].lastReason=4; ReleaseSupply(i,true); return false; }
    if (what==GET_HEALTH) Label(i,"get-health");
    else if (what==GET_AMMO) Label(i,"get-ammo");
    else Label(i,"get-metal");
    return true;
}
int Need(int hpNow,int maxNow,float threshold,bool low,bool empty,bool medic)
{
    if (float(hpNow)<maxNow*(medic ? MinF(0.44,threshold) : threshold) && (!empty || hpNow<maxNow*0.36)) return GET_HEALTH;
    return low ? GET_AMMO : 0;
}
bool Restock(int i,int j,float d,bool visible,bool medic=false)
{
    if (minionType[i]!=0 || invuln[i] || (visible && d<265.0) || (d<178.0 && FloatAbs(pos[i][2]-pos[j][2])<96.0)) return false;
    bool low;
    int amount=GunSupply(i,low);
    if (medic && (revives>0 || (preferred[i] && hp[preferred[i]]<maxHP[preferred[i]]*0.90))) low=false;
    if (role[i]==TFClass_Engineer && b[i].supplyType==GET_METAL && hp[i]<maxHP[i]*cvHealth.FloatValue) low=false;
    int what=Need(hp[i],maxHP[i],cvHealth.FloatValue,low,low && amount==0,medic);
    if (job6[i].retry<=now) job6[i].retry=0.0;
    if (what==GET_HEALTH && low && hp[i]>=maxHP[i]*0.26 && b[i].supplyType==GET_AMMO && job6[i].retry>now)
        what=GET_AMMO;
    if (!what)
    {
        job6[i].reserveUntil=0.0;
        if (b[i].supply && b[i].supplyType!=GET_METAL) ReleaseSupply(i,false);
        return false;
    }
    if (what==GET_AMMO && visible && role[i]==TFClass_Soldier && pos[i][2]>pos[j][2]+65.0
        && d<Reach(Rocket)*0.92 && d>260.0 && !invuln[j])
    {
        int weapon=GetPlayerWeaponSlot(i,0);
        if (WeaponKind(weapon,0)==Rocket && Magazine(weapon,Rocket)>1 && !Jammed(i,weapon) && !b[i].supply)
        {
            if (!job6[i].reserveUntil) job6[i].reserveUntil=now+0.65;
            if (now<job6[i].reserveUntil) return false;
        }
    }
    if (medic && what==GET_AMMO && d<530.0) return false;
    if (!VisitSupply(i,j,what,what==GET_HEALTH ? hp[i] : amount,d,visible))
    {
        // If the preferred kind has no valid destination, try the other
        // urgent resource. Keep the selection sticky between decisions.
        if (what==GET_HEALTH && low && hp[i]>=maxHP[i]*0.26 && !b[i].supply && !medic && !job6[i].retry)
        {
            b[i].nextSupply=0.0;
            job6[i].retry=now+1.2;
            if (!VisitSupply(i,j,GET_AMMO,amount,d,visible)) return false;
        }
        else return false;
    }
    if (medic) b[i].job=0;
    return true;
}
bool NearestDisp(int i, float goal[3], float limit)
{
    bool ok;
    for (int x; x<dispensers; x++)
    {
        float p[3];
        if (!ObjPos(disp[x],p,team[i])) continue;
        int e=EntRefToEntIndex(disp[x]);
        if (Prop(e,"m_bBuilding") || Prop(e,"m_bDisabled") || Prop(e,"m_bHasSapper")) continue;
        float d=D(pos[i],p);
        if (d<limit) { limit=d; goal=p; ok=true; }
    }
    return ok;
}
bool BuildForbidden(const float p[3])
{
    for (int x; x<noBuild; x++)
        if (p[0]>=forbidLo[x][0]-24.0 && p[0]<=forbidHi[x][0]+24.0 && p[1]>=forbidLo[x][1]-24.0 && p[1]<=forbidHi[x][1]+24.0
            && p[2]+60.0>=forbidLo[x][2] && p[2]<=forbidHi[x][2]) return true;
    return false;
}

// Rank a bounded shortlist before doing full traces or running a path search.
float NestScore(float rise,float distance,bool jump,bool designated,float ammoDist)
{
    return Clamp(rise,0.0,475.0)*3.35-distance*0.19+(jump ? 215.0 : 0.0)
        +(designated ? 155.0 : 0.0)-MinF(ammoDist,950.0)*0.19;
}
bool SiteHeight(int i,int j,const float box[3],bool hasAmmo)
{
    if (!cvHigh.BoolValue || now<tac[i].noHigh || OutOfTime()) return false;
    int list[12],count;
    float weights[12];
    bool known=nodes<=690 && ConnectedSet(i,true);
    int start=nodes ? GetRandomInt(1,nodes) : 1;
    int step=nodes>560 ? (nodes+479)/480 : 1;
    for (int k; k<nodes; k+=step)
    {
        int n=1+(start-1+k)%nodes;
        if (!(k%32) && OutOfTime()) break;
        float rise=centre[n][2]-pos[i][2];
        if (rise<30.0 || rise>655.0 || !head[n] || avoidNode[n]>now || (known && floodMark[n]!=floodID)) continue;
        float d=D(pos[i],centre[n]);
        if (d>3230.0 || BadPlot(i,centre[n]) || (team[i]==2 && tfFlags[n]&0x8000) || (team[i]==3 && tfFlags[n]&0x10000)) continue;
        if (BuildForbidden(centre[n]) || !Safe(i,centre[n],centre[n],445.0)) continue;
        bool jump=(flags[n]&2)!=0;
        for (int e=head[n]; e && !jump; e=linkNext[e])
        {
            float h=centre[n][2]-centre[linkTo[e]][2];
            if (h>=24.0 && h<=62.0 && D2(centre[n],centre[linkTo[e]])<160.0) jump=true;
        }
        float score=NestScore(rise,d,jump,(tfFlags[n]&0x00400000)!=0,hasAmmo ? D(box,centre[n]) : 0.0);
        if (hadNest[i] && D(centre[n],lastNest[i])<385.0) score-=380.0;
        if (cvExplore && cvExplore.BoolValue)
        {
            score+=MinF(D(centre[n],trek[i].spawn),640.0)*0.21;
            score+=GetRandomFloat(0.0,92.0);
        }
        int at=count;
        while (at>0 && weights[at-1]<score)
        {
            if (at<sizeof(list)) { list[at]=list[at-1]; weights[at]=weights[at-1]; }
            at--;
        }
        if (at<sizeof(list))
        {
            list[at]=n;
            weights[at]=score;
            if (count<sizeof(list)) count++;
        }
    }
    float top[3][3],rating[3],angles[3];
    int picks;
    for (int x; x<count+10; x++)
    {
        if ((x>1 && OutOfTime()) || (picks>=2 && x>=3)) break;
        float probe[3],p[3],view[3],q[3],place[3],score;
        if (x<count)
        {
            probe=centre[list[x]];
            score=weights[x];
        }
        else
        {
            Offset(pos[i],float(x-count)*0.62832,119.0,probe);
            probe[2]+=44.0;
            score=NestScore(48.0,119.0,true,false,hasAmmo ? D(box,probe) : 0.0);
        }
        if (!Floor(probe,p,65.0) || BadPlot(i,p) || p[2]-pos[i][2]<29.0 || BuildForbidden(p)
            || !Safe(i,p,p,415.0) || Clearance(p,p,2.0)<0.99 || (x>=count && !VaultLane(pos[i],p))) continue;
        float facing=Yaw(p,pos[j]),aim;
        bool room;
        view=p;
        view[2]+=53.0;
        if (Sight(view,eye[j])) score+=190.0;
        int open;
        for (int k; k<6; k++)
        {
            float a=facing+float(k)*1.047198;
            Offset(view,a,485.0,q);
            if (Sight(view,q)) open++;
            if (room) continue;
            Offset(p,a,78.0,q);
            if (!Floor(q,place,24.0) || FloatAbs(place[2]-p[2])>15.0 || AvoidSite(i,place,2)
                || Clearance(p,place,4.0,72.0)<0.99) continue;
            aim=a;
            room=true;
        }
        if (!room || open<2) continue;
        score+=float(open)*43.0;
        int rank=picks;
        while (rank>0 && rating[rank-1]<score)
        {
            if (rank<3) { rating[rank]=rating[rank-1]; top[rank]=top[rank-1]; angles[rank]=angles[rank-1]; }
            rank--;
        }
        if (rank<3)
        {
            top[rank]=p;
            angles[rank]=aim;
            rating[rank]=score;
            if (picks<3) picks++;
        }
    }
    for (int r; r<picks; r++)
    {
        if (cvExplore && cvExplore.BoolValue && !SpreadNests(i,top[r],285.0)) continue;
        if (!VaultLane(pos[i],top[r]) && !Plan(i,top[r],0,4070.0)) continue;
        trek[i].goalCount++;
        b[i].buildGoal=top[r];
        b[i].placeYaw=angles[r];
        tac[i].highGoal=top[r];
        return true;
    }
    return false;
}

// An exit which cannot be walked back from can strand its builder.
bool ReturnToNest(int i,const float spot[3],const float nest[3])
{
    float approach[3],q[3];
    Offset(nest,Yaw(nest,spot),67.0,approach);
    if (Floor(approach,q,75.0) && LineWalk(spot,q,660.0)) return true;
    int first=Nearest(spot,150.0),last=Nearest(nest,180.0);
    if (!first || !last || plans>=cvBudget.IntValue || expanded>=2100 || OutOfTime()) return false;
    if (first==last) return true;
    int saved=team[0];
    team[0]=team[i];
    bool reachable=Search(0,first,last,0,0.0) && routeCost[0]<2375.0;
    team[0]=saved;
    return reachable;
}
bool BuildExit(int i,int j,const float anchor[3])
{
    float best=-NEVER,spot[3],backup[3],second=-NEVER,nestView[3];
    nestView=anchor;
    nestView[2]+=58.0;
    bool known=ConnectedSet(i);
    int start=nodes ? GetRandomInt(1,nodes) : 1;
    int probed;
    for (int k; k<120; k++)
    {
        float probe[3];
        if (nodes && k<105)
        {
            int n=1+(start-1+k*(nodes>105 ? nodes/105 : 1))%nodes;
            if (!head[n] || (known && floodMark[n]!=floodID) || avoidNode[n]>now) continue;
            probe=centre[n];
        }
        else Offset(anchor,float(k)*2.4,k%2 ? 521.0 : 623.0,probe);
        float d=D(probe,anchor);
        if (d<465.0 || d>1810.0 || BuildForbidden(probe) || !Safe(i,probe,probe,645.0)) continue;
        if (++probed>20 || OutOfTime()) break;
        float p[3],view[3],q[3];
        if (!Floor(probe,p,74.0) || Clearance(p,p,2.0)<0.98 || AvoidSite(i,p,1)) continue;
        view=p;
        view[2]+=53.0;
        float score=MinF(1600.0,D(p,pos[j]))*0.31-FloatAbs(d-885.0)*0.39;
        if (!Sight(view,eye[j])) score+=540.0;
        if (!Sight(view,nestView)) score+=320.0;
        int cover;
        for (int m; m<6; m++)
        {
            Offset(view,float(m)*1.0472,169.0,q);
            if (!Sight(view,q)) cover++;
        }
        if (cover>4) continue;
        score+=float(cover)*81.0;
        if (score>best) { second=best; backup=spot; best=score; spot=p; }
        else if (score>second) { second=score; backup=p; }
    }
    for (int k; k<2; k++)
    {
        if (k) { if (second==-NEVER) break; spot=backup; }
        if (best==-NEVER || !ReturnToNest(i,spot,anchor) || !Plan(i,spot,0,2350.0)) continue;
        b[i].buildGoal=spot;
        return true;
    }
    return false;
}

// Supply searches remember serial numbers, not entity indices. Multiple
// inaccessible items should not cause ping-pong between two destinations.
bool IgnorePickup(int i,int ref)
{
    for (int k;k<4;k++)
        if (job6[i].skipped[k]==ref && job6[i].missed[k]>now) return true;
    return false;
}
void SkipPickup(int i,int ref,float duration,int reason)
{
    int k=job6[i].cursor;
    job6[i].cursor=(k+1)%4;
    job6[i].skipped[k]=ref;
    job6[i].missed[k]=now+duration;
    job6[i].lastReason=reason;
}
void WatchStock(int i)
{
    if (!b[i].supply) return;
    int type=b[i].supplyType;
    if (type!=GET_HEALTH && type!=GET_AMMO) return;
    bool low;
    int amount=type==GET_HEALTH ? hp[i] : GunSupply(i,low);
    if (amount<=job6[i].stored) { job6[i].stored=amount; return; }
    int delta=amount-job6[i].stored;
    job6[i].stored=amount;
    if (D(pos[i],job6[i].oldSupply)>142.0) return;
    if (type==GET_HEALTH) job6[i].healGain+=delta;
    else job6[i].ammoGain+=delta;
    act[i].lastGain=now;

    // The old entity may disappear on the same frame as the pickup.
    int e=EntRefToEntIndex(b[i].supply);
    if (Entity(e))
    {
        char name[32];
        GetEntityClassname(e,name,sizeof(name));
        if (StrContains(name,"obj_dispenser")!=0) SkipPickup(i,b[i].supply,2.0,0);
    }
}
bool VisitSupply(int i,int j,int what,int amount,float d,bool visible)
{
    float distance=what==GET_HEALTH ? 2575.0 : 2850.0;
    if (role[i]==TFClass_Medic && preferred[i] && what==GET_AMMO && !act[i].summon) distance=885.0;
    if (WorkshopBot(i) && shop[i].source) distance=what==GET_HEALTH ? 1000.0 : 530.0;
    if (!Refill(i,what,amount,distance)) return false;
    if (WorkshopBot(i)) { ReadyTool(i); return true; }
    Attack(i,j,d,visible,act[i].summon);
    return true;
}
bool NearbyPath(int i,const float goal[3],float range)
{
    // Select a reachable approach on the same floor around a blocked
    // pickup. The last few units must be walkable in both directions.
    float a=Yaw(goal,pos[i]);
    for (int k;k<8;k++)
    {
        if (k>1 && OutOfTime()) break;
        float spot[3],floorPos[3];
        Offset(goal,a+float(k+1)*0.7854,k%2 ? 95.0 : 157.0,spot);
        if (!Floor(spot,floorPos,57.0) || !LineWalk(floorPos,goal,182.0) || !Safe(i,floorPos,goal,205.0)) continue;
        if (D(pos[i],floorPos)<46.0 || !Plan(i,floorPos,0,range*1.75)) continue;
        float first[3];
        first=floorPos;
        if (remain[i]) first=centre[linkTo[path[i][remain[i]-1]]];
        if (!Safe(i,pos[i],first,196.0)) continue;
        Follow(i,floorPos,15.0);
        job6[i].routeNode++;
        return true;
    }
    return false;
}

// A reachable box during the build saves a second idle wait after placement.
// Do not cache a pack past its entref, visibility or a failed approach.
bool NearMetal(int i,float radius,int &ref,float p[3])
{
    bool station;
    return radius>0.0 && boxes>0 && ClosestPack(i,GET_METAL,p,radius,ref,station,false);
}
bool FuelStation(int i,int station,int amount,int goal)
{
    if (!Operational(station) || MetalBlocked(i,EntIndexToEntRef(station))) return false;
    float p[3];
    GetEntPropVector(station,Prop_Send,"m_vecOrigin",p);
    int availableMetal=Prop(station,"m_iAmmoMetal",-1);
    return availableMetal>0 && D(pos[i],p)<148.0 && amount+availableMetal>=goal && Sight(eye[i],p,station);
}
void RouteMetal(int i,int station,int amount,int goal)
{
    if (cvScrap.FloatValue<1.0 || act[i].nextRescan>now || !boxes) return;
    act[i].nextRescan=now+0.42;
    if (b[i].supplyType==GET_METAL && b[i].supply)
    {
        int e=EntRefToEntIndex(b[i].supply);
        if (Entity(e))
        {
            char name[36];
            GetEntityClassname(e,name,sizeof(name));
            if (!StrEqual(name,"obj_dispenser")) return;
        }
    }
    if (FuelStation(i,station,amount,goal)) return;
    int ref;
    float p[3];
    if (!NearMetal(i,cvScrap.FloatValue,ref,p)) return;
    if (b[i].supply) ReleaseSupply(i,false);
    b[i].nextSupply=0.0;
    StartSupply(i,ref,GET_METAL,amount,p,false);
}
void StartSupply(int i,int ref,int what,int amount,const float p[3],bool station)
{
    job6[i].seeks++;
    job6[i].wait=0.0;
    job6[i].routeTime=now;
    job6[i].routeStart=pos[i];
    job6[i].oldSupply=p;
    job6[i].lastReason=0;
    job6[i].stored=amount;
    if (what==GET_HEALTH) job6[i].medTrips++;
    if (what==GET_AMMO) job6[i].gunTrips++;
    b[i].supply=ref;
    b[i].supplyType=what;
    b[i].supplyStart=now;
    b[i].supplyInitial=amount;
    b[i].supplyUntil=now+Clamp(3.3+D(pos[i],p)/165.0,4.5,15.5);
    if (what==GET_METAL && station) b[i].supplyUntil+=5.0;
    act[i].closest=D(pos[i],p);
    act[i].lastReach=now;
    if (what==GET_METAL && !station)
    {
        act[i].boxTrips++;
        if (g_CvarDebug.BoolValue) Record("box uid=%d ent=%d dist=%.0f metal=%d",GetClientUserId(i),EntRefToEntIndex(ref),act[i].closest,amount);
    }
}
bool SupplyStalled(int i,const float p[3])
{
    float d=D(pos[i],p);
    if (d+43.0<act[i].closest)
    {
        act[i].closest=d;
        act[i].lastReach=now;
        act[i].workGrace=now+1.1;
    }
    if (now-job6[i].routeTime>=1.1 && d>102.0)
    {
        if (remain[i] && D(pos[i],job6[i].routeStart)>152.0 && now-b[i].supplyStart<6.0) act[i].lastReach=now;
        job6[i].routeTime=now;
        job6[i].routeStart=pos[i];
    }
    if (d<40.0 && now-act[i].lastReach<1.3) return false;
    return now-act[i].lastReach>2.7 && now-b[i].supplyStart>2.7;
}
bool ToolAngle(int i,int e,const float p[3],const float point[3],float dest[3])
{
    if (act[i].approachAt>now && D(p,act[i].approach)<79.0 && !Harm(act[i].approach))
    {
        dest=act[i].approach;
        return true;
    }
    float base=Yaw(p,pos[i]),best=-NEVER;
    bool isTower=Prop(e,"m_iObjectType",-1)==2;
    float stationAt[3];
    int station=isTower ? OwnBuilding(i,false) : -1;
    bool nearby=station>0 && Operational(station) && ObjPos(EntIndexToEntRef(station),stationAt) && D(stationAt,p)<159.0;
    if (isTower && shop[i].savedAt>0.0 && D(pos[i],p)>180.0 && D(shop[i].stand,p)<106.0)
        base=Yaw(p,shop[i].stand);
    else if (nearby && D(stationAt,p)>94.0 && D(pos[i],p)>99.0)
        base=Yaw(p,stationAt);
    int miss=tac[i].wrenchMiss;
    bool changeSide=job6[i].toolRest>now && job6[i].toolMiss==EntIndexToEntRef(e);
    for (int k;k<10;k++)
    {
        float a=base+(k%2 ? -1.0 : 1.0)*float((k+1)/2)*0.62832;
        float test[3],q[3],view[3];
        Offset(p,a,miss ? 47.0 : 53.0,test);
        if (!Floor(test,q,52.0) || FloatAbs(q[2]-p[2])>45.0 || Clearance(q,q,2.0)<0.98) continue;
        view=q;
        view[2]+=62.0;
        if (!Sight(view,point,e)) continue;
        if (LiftOnLine(q,q)>=0) continue;
        float score=-D(pos[i],q);
        if (nearby && D(stationAt,q)<91.0) score+=62.0;
        if (isTower && shop[i].savedAt && D(q,shop[i].stand)<40.0) score+=39.0;
        if (changeSide && D2(q,job6[i].toolPoint)<67.0) score-=203.0;
        if (D(pos[i],q)<207.0 && Clearance(pos[i],q)<0.98) score-=135.0;
        if (miss && now<tac[i].phaseUntil) score+=Cosine(a-tac[i].toolAngle)*138.0;
        if (score>best) { best=score; dest=q; }
        if (!miss && !changeSide && !k && score>-130.0 && !nearby) break;
    }
    if (best==-NEVER) return false;
    act[i].approach=dest;
    act[i].approachAt=now+0.65;
    act[i].approaches++;
    return true;
}
bool EscapeProject(int i,int tower,int station,int entrance,int exitPad)
{
    if (!cvTeleport.BoolValue || (entrance>0 && exitPad>0) || tac[i].hideRest>now ||
        !Operational(tower) || !Operational(station)) return false;
    if (exitPad>0 || entrance>0) return true;
    // A route timeout does not mean that a standard sentry is complete.
    return !CanImprove(tower);
}

// Evaluate the actual preview in Place. Here we choose where to stand and
// which side to face. When there is room, build without walking around the
// sentry to a hypothetical high-score location first.
bool AtNest(int i,int tower,int type,float &face)
{
    if (!grounded[i] || !Entity(tower) || Harm(pos[i]) || !Safe(i,pos[i],pos[i],330.0)) return false;
    float p[3],spot[3],foot[3],view[3];
    GetEntPropVector(tower,Prop_Send,"m_vecOrigin",p);
    if (D(pos[i],p)>(type==0 ? (job6[i].rejected>=2 ? 406.0 : 285.0) : 226.0) || FloatAbs(pos[i][2]-p[2])>47.0) return false;
    float base=Yaw(p,pos[i])+float(job6[i].rejected%7)*0.82;
    float best=-NEVER;
    for (int k;k<12;k++)
    {
        float angle=base+float(k)*0.523599;
        Offset(pos[i],angle,73.0,spot);
        float spacing=D2(spot,p);
        if (spacing<83.0 || spacing>(type==0 ? (job6[i].rejected>=2 ? 392.0 : 263.0) : 228.0)) continue;
        if (!Floor(spot,foot,38.0) || FloatAbs(foot[2]-pos[i][2])>18.0 || AvoidSite(i,foot,type)
            || !Safe(i,foot,foot,300.0) || Clearance(foot,foot,2.0,72.0)<0.99) continue;
        view=foot;
        view[2]+=31.0;
        if (!Sight(eye[i],view)) continue;
        float score=-FloatAbs(spacing-(type==0 ? 121.0 : 168.0))-float(k)*0.3;
        if (job6[i].rejectUntil>now && D(foot,job6[i].rejectedAt)<76.0) score-=190.0;
        if (score>best) { best=score; face=angle; }
    }
    return best>-NEVER;
}
float SiteLimit(int type,int mode)
{
    return MaxF(cvWaitSite.FloatValue,1.2)+(mode ? 2.3 : (type==2 ? 0.8 : 0.0));
}
void ForgetSite(int i)
{
    if (b[i].buildUntil<=0.0) return;
    int type=b[i].buildType,mode=b[i].mode;
    job6[i].rejected++;
    job6[i].deniedTotal++;
    job6[i].rejectUntil=now+9.0;
    job6[i].rejectedAt=b[i].buildGoal;
    if (b[i].settle) Offset(pos[i],b[i].placeYaw,73.0,job6[i].rejectedAt);
    if (type==0) job6[i].defer=now+(job6[i].rejected%2==1 ? 1.7 : 5.2);
    if (type==2) { ClosePlot(i); tac[i].noHigh=now+0.5; }
    if (type==1) tac[i].hideRest=now+(mode ? 5.4 : 1.7);
    if (g_CvarDebug.BoolValue) Record("site-reject uid=%d plan=%d/%d dist=%.0f",GetClientUserId(i),type,mode,D(pos[i],b[i].buildGoal));
    CancelBuild(i,0.21);
    if (type==2) tac[i].noHigh=now+0.5;
    b[i].abandon=now+0.22;
    job6[i].project=0;
    job6[i].busy=0.0;
    nextPlan[i]=0.0;
    remain[i]=navEdge[i]=pathGoal[i]=0;
    pathOK[i]=false;
}
bool WatchSite(int i,int type,int mode)
{
    float left=D(pos[i],b[i].buildGoal);
    int project=1+type*2+mode;
    if (job6[i].project!=project || left<job6[i].nearest-38.0)
    {
        job6[i].project=project;
        job6[i].nearest=left;
        job6[i].deadline=now+SiteLimit(type,mode);
    }
    if (left>(tac[i].topSite ? 36.0 : 52.0) && now>job6[i].deadline)
    {
        ForgetSite(i);
        return false;
    }
    job6[i].busy=now+0.27;
    return true;
}
int TowerShells(int e)
{
    return Entity(e) ? Prop(e,"m_iAmmoShells",-1) : -1;
}
int TowerRockets(int e)
{
    return Entity(e) ? Prop(e,"m_iAmmoRockets",-1) : -1;
}
bool NeedsRounds(int i,int tower,bool critical)
{
    if (!Operational(tower)) return false;
    int level=Prop(tower,"m_iUpgradeLevel",1);
    int shells=TowerShells(tower), rockets=TowerRockets(tower);
    if (critical) return shells>=0 && shells<=24;
    bool refill=job6[i].refresh>now;
    int threshold=level>1 ? (refill ? 174 : 108) : (refill ? 125 : 78);
    return (shells>=0 && shells<threshold) || (level==3 && rockets>=0 && rockets<(refill ? 16 : 8));
}
void ToolFeedback(int i,int e)
{
    if (Prop(e,"m_iObjectType",-1)!=2) return;
    int shells=TowerShells(e), rockets=TowerRockets(e);
    int ref=EntIndexToEntRef(e);
    if (ref==job6[i].tool)
    {
        if ((shells>job6[i].shells && job6[i].shells>=0) || (rockets>job6[i].rockets && job6[i].rockets>=0))
        {
            job6[i].fills++;
            b[i].serviceSince=now;
            tac[i].serviceAt=0.0;
            tac[i].wrenchMiss=0;
            act[i].workGrace=now+1.3;
        }
        if (Prop(e,"m_iUpgradeMetal")>job6[i].invest) job6[i].resupplies++;
    }
    job6[i].tool=ref;
    job6[i].invest=Prop(e,"m_iUpgradeMetal");
    job6[i].shells=shells;
    job6[i].rockets=rockets;
}
bool KeepHammering(int i,int tower,int metal)
{
    if (!Operational(tower) || metal<1 || (b[i].repairRest>now && b[i].service==EntIndexToEntRef(tower))) return false;
    return NeedsRepair(tower) || NeedsRounds(i,tower,false) || (CanImprove(tower) && metal>=25);
}

// ---- Engineer ------------------------------------------------------------
int OwnedPad(int i,int mode)
{
    for (int n; n<teleporters; n++)
    {
        int e=EntRefToEntIndex(teleRefs[n]);
        if (Entity(e) && Owner(e,"m_hBuilder")==i && !Prop(e,"m_bPlacing") && !Prop(e,"m_bCarried")
            && Prop(e,"m_iObjectMode",-1)==mode) return e;
    }
    return -1;
}
bool EscapePad(int i,int j,int entrance,int exitPad)
{
    if (!Operational(entrance) || !Operational(exitPad) || tac[i].padRest>now) return false;
    int padState=Prop(entrance,"m_iState");
    float p[3],z[3];
    GetEntPropVector(entrance,Prop_Send,"m_vecOrigin",p);
    GetEntPropVector(exitPad,Prop_Send,"m_vecOrigin",z);
    float dist=D2(p,pos[i]);
    bool onPad=dist<31.0 && FloatAbs(p[2]-pos[i][2])<33.0;
    if (D(pos[i],p)>395.0 || D(pos[j],z)<D(pos[i],pos[j])+185.0 || !Safe(i,z,z,545.0) || Harm(p)) return false;
    if (padState!=2 && !(padState==3 && onPad && tac[i].padHold>now)) return false;
    if (onPad)
    {
        // The teleporter requires speed below 5 HU/s. Stay through the send
        // phase but abandon a blocked/reserved entrance after a short wait.
        if (tac[i].padHold==0.0) tac[i].padHold=now+1.12;
        if (tac[i].padHold<now)
        {
            tac[i].padRest=now+2.5;
            tac[i].padHold=0.0;
            return false;
        }
        b[i].jumpEnd=0.0;
        Stop(i);
    }
    else
    {
        tac[i].padHold=0.0;
        if (!pilot[i].atPadBy) pilot[i].atPadBy=now+1.45;
        if (now>pilot[i].atPadBy)
        {
            pilot[i].atPadBy=0.0;
            tac[i].padRest=now+3.0;
            return false;
        }
        if (SegmentDist(pos[j],pos[i],p)<120.0 || !Sight(eye[i],p,entrance)) return false;
        if (dist<74.0 && Footing(pos[i],p,46.0)) Drive(i,Yaw(pos[i],p),0.42);
        else Steer(i,p,12.0);
    }
    Label(i,"tele-escape");
    return true;
}
bool ChooseSite(int i,int j,int tower,int type,int mode)
{
    float anchor[3],box[3];
    int ref;
    bool station;
    bool high=type==2 && cvHigh.BoolValue && now>=tac[i].noHigh &&
        (!mind[i].started || (now-mind[i].started<8.0 && fight[i].builds<2));
    if (high) fight[i].heightChecks++;
    bool nearAmmo=high && ClosestPack(i,GET_METAL,box,1550.0,ref,station,false);
    tac[i].topSite=high && SiteHeight(i,j,box,nearAmmo);
    bool relocated=!tac[i].topSite && type==2 && fight[i].builds && RelocatePlot(i,j);
    bool hasAmmo=!tac[i].topSite && !relocated && ClosestPack(i,GET_METAL,box,1250.0,ref,station,false);
    anchor=pos[i];
    if (tower>0) GetEntPropVector(tower,Prop_Send,"m_vecOrigin",anchor);
    else if (hasAmmo && D(pos[i],box)<780.0) anchor=box;

    bool here=type!=2 && !mode && AtNest(i,tower,type,b[i].placeYaw);
    if (here)
    {
        b[i].buildGoal=pos[i];
        job6[i].quick++;
    }
    else if (type==1 && mode==1)
    {
        if (!BuildExit(i,j,anchor)) return false;
    }
    else if (!tac[i].topSite && !relocated)
    {
        float best=-NEVER;
        for (int x; x<14; x++)
        {
            float c[3],p[3],q[3];
            if (!x && !(type==2 && fight[i].builds)) c=pos[i];
            else if (type==2 && fight[i].builds) Offset(pos[i],float(x)*2.40+float(fight[i].builds),x<7 ? 242.0 : 400.0,c);
            else Offset(anchor,float(x)*2.4+float(b[i].attempts%7)*0.53,tower>0 ? (x<6 ? 164.0 : (x<10 ? 114.0 : 209.0)) : GetRandomFloat(95.0,290.0),c);
            if (x>4 && best>-NEVER && OutOfTime()) break;
            if (!Floor(c,p,82.0) || (type==2 && BadPlot(i,p)) || AvoidSite(i,p,type) || !Safe(i,p,p,355.0) || Clearance(p,p,3.0)<0.99) continue;
            if (tower>0 && (D(p,anchor)<92.0 || D(p,anchor)>225.0 || FloatAbs(p[2]-anchor[2])>56.0)) continue;
            if (type==1 && tower>0)
            {
                float view[3],nestView[3];
                view=p;
                nestView=anchor;
                view[2]+=51.0;
                nestView[2]+=77.0;
                if (!Sight(view,nestView,tower)) continue;
            }
            if (job6[i].rejectUntil>now && D(p,job6[i].rejectedAt)<86.0) continue;
            float distance=D(pos[i],p);
            if (tower>0 && distance>53.0 && distance<420.0 && !LineWalk(pos[i],p,425.0)) continue;
            float score=-distance*(tower>0 ? 0.76 : 0.28);
            if (type==2 && hadNest[i] && D(p,lastNest[i])<275.0) score-=175.0;
            if (hasAmmo) score-=MinF(500.0,D(box,p))*0.18;
            if (b[i].rotations>=5 && D(p,pos[i])<105.0) score-=550.0;
            if (D(pos[i],p)<400.0 && !LineWalk(pos[i],p)) score-=185.0;
            int n=Nearest(p,140.0);
            if (n && (tfFlags[n]&0x00400000)) score+=110.0;
            score+=Clamp(p[2]-pos[i][2],-80.0,125.0);
            p[2]+=52.0;
            for (int k; k<6; k++)
            {
                Offset(p,float(k)*1.0472,480.0,q);
                if (Sight(p,q)) score+=33.0;
            }
            if (Sight(p,eye[j])) score+=tower>0 ? -70.0 : 95.0;
            p[2]-=52.0;
            for (int k; k<sentries; k++)
                if (tower<1 && ObjPos(sentry[k],q,team[i]) && D(p,q)<320.0) score-=190.0;
            if (score>best) { best=score; b[i].buildGoal=p; }
        }
        if (best==-NEVER) return false;
    }
    job6[i].project=0;
    job6[i].local=here ? 1 : 0;
    b[i].siteStarted=now;
    b[i].buildUntil=now+(mode ? 13.5 : (tac[i].topSite ? 14.5 : 8.4));
    b[i].rotations=b[i].opens=0;
    b[i].buildType=type;
    b[i].mode=mode;
    b[i].opened=b[i].settle=0.0;
    return true;
}
bool NeedsRepair(int e)
{
    return Entity(e) && (Prop(e,"m_bHasSapper") || Prop(e,"m_iHealth")<Prop(e,"m_iMaxHealth") || Prop(e,"m_bBuilding"));
}
// Time the wrench from contact. Travel and construction time are not misses.
// A missed swing is followed by a closer attempt, then a different angle.
bool Service(int i,int e)
{
    int wrench=GetPlayerWeaponSlot(i,2);
    if (!Entity(wrench) || !Entity(e) || (b[i].repairRest>now && b[i].service==EntIndexToEntRef(e))) return false;
    ToolFeedback(i,e);
    int health=Prop(e,"m_iHealth"),level=Prop(e,"m_iUpgradeLevel"),invested=Prop(e,"m_iUpgradeMetal");
    if (b[i].service!=EntIndexToEntRef(e) || tac[i].workUntil<now)
    {
        act[i].approachAt=0.0;
        act[i].toolStart=now;
        b[i].service=EntIndexToEntRef(e);
        job6[i].distanceToTool=NEVER;
        job6[i].reachBy=now+3.5;
        b[i].serviceSince=now;
        tac[i].serviceAt=tac[i].toolAngle=0.0;
        tac[i].wrenchMiss=0;
    }
    else if (health>tac[i].workHP || level>tac[i].workLevel || invested>tac[i].workInvested)
    {
        if (job6[i].toolMiss==EntIndexToEntRef(e)) job6[i].toolRest=0.0;
        tac[i].wrenchProgress++;
        if (level>tac[i].workLevel || invested>tac[i].workInvested) shop[i].progressCount++;
        act[i].workGrace=now+1.4;
        tac[i].wrenchMiss=0;
        tac[i].serviceAt=tac[i].toolAngle=0.0;
        b[i].serviceSince=now;
    }
    tac[i].workUntil=now+0.55;
    tac[i].workHP=health;
    tac[i].workLevel=level;
    tac[i].workInvested=invested;
    float p[3],point[3],approach[3];
    GetEntPropVector(e,Prop_Send,"m_vecOrigin",p);
    point=p;
    point[2]+=Prop(e,"m_iObjectType")==1 ? 8.0 : 31.0;
    bool clear=Sight(eye[i],point,e);
    if (tac[i].serviceAt>0.0 && now-tac[i].serviceAt>1.68)
    {
        tac[i].serviceAt=0.0;
        act[i].approachAt=0.0;
        tac[i].wrenchMiss++;
        tac[i].toolAngle=Yaw(p,pos[i])+b[i].stride*(tac[i].wrenchMiss%2 ? 0.94 : -1.35);
        tac[i].phaseUntil=now+0.69;
    }
    float toTool=D(pos[i],p);
    if (BackToWork(i,e,p,toTool,clear))
    {
        ReadyTool(i);
        return true;
    }
    if (toTool+50.0<job6[i].distanceToTool)
    {
        job6[i].distanceToTool=toTool;
        job6[i].reachBy=now+3.5;
    }
    if (tac[i].wrenchMiss>=3 || (toTool>88.0 && now>job6[i].reachBy) || now-b[i].serviceSince>8.5)
    {
        job6[i].toolMiss=EntIndexToEntRef(e);
        job6[i].toolRest=now+9.5;
        job6[i].toolPoint=act[i].approach;
        act[i].approachAt=0.0;
        remain[i]=navEdge[i]=pathGoal[i]=0;
        nextPlan[i]=0.0;
        job6[i].noService++;
        b[i].repairRest=now+1.6;
        tac[i].workUntil=0.0;
        return false;
    }
    job6[i].busy=now+0.27;
    float dist=D2(pos[i],p);
    if (dist>235.0) ReadyTool(i);
    else
    {
        Aim(i,point);
        Want(i,wrench);
        if (clear && dist<=103.0 && FloatAbs(pos[i][2]-p[2])<42.0)
        {
            shop[i].approachTime=now+0.29;
            shop[i].wrenchAim=1;
            act[i].focus=0;
            tac[i].evadeUntil=0.0;
            b[i].unstuck=0.0;
        }
        if (gun[i]!=wrench && now-act[i].toolStart>0.88 && dist<106.0)
        {
            act[i].toolStart=now;
            FakeClientCommand(i,"slot3");
        }
    }
    bool shift=(tac[i].wrenchMiss>0 && now<tac[i].phaseUntil) ||
        (job6[i].toolMiss==EntIndexToEntRef(e) && now<job6[i].toolRest && now-b[i].serviceSince<0.68);
    bool inReach=dist<=(tac[i].wrenchMiss>0 ? 50.0 : 61.0) && FloatAbs(pos[i][2]-p[2])<42.0;
    if (!inReach || !clear || shift)
    {
        if (!ToolAngle(i,e,p,point,approach)) Offset(p,Yaw(p,pos[i]),49.0,approach);
        if (dist<104.0 && FloatAbs(pos[i][2]-p[2])<37.0 && !shift && clear && Footing(pos[i],approach,45.0))
            Drive(i,Yaw(pos[i],p),Clamp((dist-42.0)/80.0,0.24,0.55));
        else if (!LocalStep(i,approach)) Move(i,approach,6.0);
    }
    else Stop(i);
    if (clear && dist<86.0 && gun[i]==wrench && FloatAbs(pos[i][2]-p[2])<46.0)
    {
        if (!tac[i].serviceAt) tac[i].serviceAt=now;
        shop[i].lastService=now;
        b[i].keys|=IN_ATTACK;
        tac[i].wrenchTicks++;
    }
    Label(i,Prop(e,"m_bBuilding") ? "speed-build" : (job6[i].refresh>now && Prop(e,"m_iObjectType",-1)==2 ? "sentry-refill" : "repair-upgrade"));
    return true;
}
bool CanPlace(int state,bool preview,bool readyNow,bool stable)
{
    return state==2 && preview && readyNow && stable;
}
void CancelBuild(int i,float delay)
{
    if (tac[i].topSite && b[i].buildUntil>0.0) tac[i].noHigh=now+13.0;
    if (b[i].buildType==1 && b[i].mode==1 && b[i].buildUntil>0.0) tac[i].hideRest=now+6.0;
    tac[i].topSite=false;
    b[i].buildUntil=b[i].opened=b[i].settle=0.0;
    b[i].tryBuild=now+delay;
    b[i].locked=0;
    b[i].keys&=~IN_ATTACK;
}
bool Place(int i,int j,int tower,int type,int mode)
{
    if (tac[i].topSite && b[i].buildUntil>0.0 && now>=b[i].buildUntil) tac[i].noHigh=now+14.0;
    if (b[i].buildUntil>0.0 && b[i].buildUntil<=now && b[i].buildType==type && b[i].mode==mode)
    {
        ForgetSite(i);
        return false;
    }
    if (now>=b[i].buildUntil || b[i].buildType!=type || b[i].mode!=mode)
    {
        if (!ChooseSite(i,j,tower,type,mode))
        {
            if (type==0)
            {
                job6[i].defer=now+3.3;
                job6[i].deniedTotal++;
                job6[i].rejected++;
            }
            b[i].abandon=now+(mode ? 3.5 : 0.5);
            return false;
        }
    }
    if (!WatchSite(i,type,mode)) return false;
    int w=gun[i];
    bool builder=Entity(w) && HasEntProp(w,Prop_Send,"m_iBuildState");
    bool match=builder && Prop(w,"m_iObjectType",-1)==type && Prop(w,"m_iObjectMode")==mode;
    b[i].lastBuildState=builder ? Prop(w,"m_iBuildState") : -1;
    if (!grounded[i] || D(pos[i],b[i].buildGoal)>(tac[i].topSite ? 36.0 : 52.0) || FloatAbs(pos[i][2]-b[i].buildGoal[2])>26.0)
    {
        if ((now-b[i].siteStarted>(mode ? 5.6 : (tac[i].topSite ? 8.0 : 2.9)) && b[i].blocked>now) ||
            (type==2 && now-b[i].siteStarted>(tac[i].topSite ? 11.5 : 6.4)))
        {
            ForgetSite(i);
            return false;
        }
        if (!builder) ReadyTool(i);
        Move(i,b[i].buildGoal,tac[i].topSite ? 18.0 : 25.0);
        Label(i,tac[i].topSite ? "sentry-climb" : (mode ? "hide-exit" : "build-site"));
        return true;
    }
    Stop(i);
    b[i].jumpEnd=0.0;
    Label(i,type==2 ? "build-sentry" : (type==0 ? "build-dispenser" : (mode ? "build-exit" : "build-entrance")));
    if (!b[i].settle)
    {
        if (!tac[i].topSite && !job6[i].local)
        {
            b[i].placeYaw=Yaw(pos[i],pos[j])+(type==2 ? 0.0 : 2.22);
            if (tower>0 && !mode)
            {
                float nest[3];
                GetEntPropVector(tower,Prop_Send,"m_vecOrigin",nest);
                b[i].placeYaw=Yaw(pos[i],nest)+0.42;
            }
        }
        b[i].settle=now+0.14;
    }
    float aim[3];
    Offset(pos[i],b[i].placeYaw,128.0,aim);
    Aim(i,aim);
    if (b[i].rotations>=(type==2 && !job6[i].local ? 4 : 7) || b[i].opens>=4 || (b[i].opened && now-b[i].opened>4.0))
    {
        b[i].rotations=7;
        ForgetSite(i);
        return false;
    }
    if (builder && !match)
    {
        if (now-b[i].siteStarted>3.5)
        {
            ForgetSite(i);
            return false;
        }
        int wrench=GetPlayerWeaponSlot(i,2);
        Want(i,wrench);
        b[i].tryBuild=now+0.27;
        Label(i,"cancel-wrong-tool");
        return true;
    }
    if (match) Want(i,w);
    if (now<b[i].tryBuild || now<b[i].settle || GetVectorLength(speed[i])>48.0) return true;
    // Evaluate the hologram only after the actual command has reached
    // the selected angle. Intermediate preview positions are irrelevant.
    if (cvTurn && cvTurn.FloatValue>0.0 && pilot[i].lastTurn>now-0.24 &&
        AngleError(pilot[i].facing[1],b[i].look[1])>6.0) return true;
    if (cvEye && cvEye.BoolValue && cvSync.BoolValue && pilot[i].lastTurn>now-0.25)
    {
        float actualView[3];
        GetClientEyeAngles(i,actualView);
        if (AngleError(actualView[1],b[i].look[1])>12.0) return true;
    }
    if (!match || b[i].lastBuildState<2)
    {
        b[i].locked=b[i].weapon=0;
        b[i].tryBuild=now+0.78;
        b[i].opened=now;
        b[i].attempts++;
        b[i].opens++;
        int life=lifeId[i];
        FakeClientCommand(i,"build %d %d",type,mode);
        if (life!=lifeId[i] || !IsClientInGame(i) || !IsPlayerAlive(i)) return true;
        int active=GetEntPropEnt(i,Prop_Send,"m_hActiveWeapon");
        if (Entity(active) && HasEntProp(active,Prop_Send,"m_iBuildState"))
        {
            Want(i,active);
            b[i].tryBuild=now+0.29;
        }
        return true;
    }
    if (!b[i].opened) b[i].opened=now;
    int preview=Owner(w,"m_hObjectBeingBuilt");
    bool valid=Entity(preview);
    if (valid)
    {
        float actual[3];
        GetEntPropVector(preview,Prop_Send,"m_vecOrigin",actual);
        // Remember the hologram, not the bot's feet. An open floor can
        // still be prohibited by a brush, a surface or an FF2 subplugin.
        if (Harm(actual) || BuildForbidden(actual) || LiftOnLine(actual,actual)>=0 || b[i].lastBuildState==3)
        {
            if (D(pos[i],actual)<171.0) RejectPreview(i,actual,type);
            valid=false;
        }
        if (type==1 && !mode && tower>0)
        {
            float anchor[3];
            GetEntPropVector(tower,Prop_Send,"m_vecOrigin",anchor);
            if (D(actual,anchor)>255.0 || FloatAbs(actual[2]-anchor[2])>55.0) valid=false;
        }
        if (tac[i].topSite && FloatAbs(actual[2]-pos[i][2])>24.0) valid=false;
    }
    if (CanPlace(b[i].lastBuildState,valid,FireReady(i,w),grounded[i] && now>=b[i].settle))
    {
        b[i].keys|=IN_ATTACK;
        b[i].tryBuild=now+0.24;
        nextEntities=now+0.08;
        Label(i,"place-confirm");
    }
    else if (!valid || b[i].lastBuildState==3)
    {
        b[i].rotations++;
        b[i].placeYaw+=0.91;
        b[i].settle=now+0.21;
    }
    return true;
}
bool CanImprove(int e)
{
    return Entity(e) && !Prop(e,"m_bMiniBuilding") && !Prop(e,"m_bBuilding") && Prop(e,"m_iUpgradeLevel",1)<3;
}
void WatchMetal(int i,int amount)
{
    if (tac[i].metalStart && amount>tac[i].metalLast)
    {
        pilot[i].gainEvents++;
        pilot[i].supplyEntity=b[i].supply ? EntRefToEntIndex(b[i].supply) : -1;
        tac[i].metalGained+=amount-tac[i].metalLast;
        act[i].workGrace=now+1.3;
        if (b[i].supplyType==GET_METAL && b[i].supply)
        {
            float p[3];
            int e=EntRefToEntIndex(b[i].supply);
            if (!Entity(e) && D(pos[i],job6[i].oldSupply)<91.0)
            {
                // A death pack can be removed on the same tick as pickup.
                shop[i].collected+=amount-tac[i].metalLast;
                act[i].previousBox=b[i].supply;
                act[i].sameBoxUntil=now+3.3;
            }
            else if (Entity(e) && ObjPos(b[i].supply,p) && D(pos[i],p)<91.0)
            {
                char cls[36];
                GetEntityClassname(e,cls,sizeof(cls));
                if (StrEqual(cls,"obj_dispenser")) shop[i].provided+=amount-tac[i].metalLast;
                else
                {
                    shop[i].collected+=amount-tac[i].metalLast;
                    act[i].previousBox=b[i].supply;
                    act[i].sameBoxUntil=now+3.3;
                }
            }
        }
        else
        {
            int station=OwnBuilding(i,false);
            float p[3];
            if (Operational(station) && ObjPos(EntIndexToEntRef(station),p) && D(pos[i],p)<101.0)
                shop[i].provided+=amount-tac[i].metalLast;
        }
    }
    tac[i].metalStart=now;
    tac[i].metalLast=amount;
}
// Preserve the engineering job through item respawns, empty stations and
// the short backoff between pickups. A gap must not become a chase order.
bool GetMetal(int i,int amount,int goal,int station,int tower)
{
    if (!tac[i].metalGoal)
    {
        tac[i].metalTrips++;
        tac[i].collectUntil=now+8.0;
    }
    tac[i].metalGoal=goal;
    if (b[i].supplyType==GET_METAL && amount>b[i].supplyInitial && goal>=cvStock.IntValue && amount>=25)
    {
        // Account for the previous box before trying to chain the next one.
        ReleaseSupply(i,false);
        b[i].nextSupply=act[i].nextRescan=0.0;
    }
    if (!PreferStock(i,station,amount,goal)) RouteMetal(i,station,amount,goal);
    ReadyTool(i);
    if (Refill(i,GET_METAL,amount,tower>0 ? cvScrap.FloatValue : MaxF(2310.0,cvScrap.FloatValue))) return true;
    float p[3];
    // The next pickup could not be secured. Use available metal instead.
    if (amount>=25 && tower>0 && goal>=100 && station>0 && CanImprove(tower))
    {
        tac[i].collectUntil=0.0;
        if (Service(i,tower)) return true;
    }
    if (Operational(station) && !MetalBlocked(i,EntIndexToEntRef(station)) && !(b[i].supplyRest>now && b[i].supplySkip==EntIndexToEntRef(station)))
    {
        GetEntPropVector(station,Prop_Send,"m_vecOrigin",p);
        if (Safe(i,p,p,310.0))
        {
            if (D(pos[i],p)>63.0)
            {
                float near[3];
                Offset(p,Yaw(p,pos[i]),55.0,near);
                if (!LocalStep(i,near)) Move(i,near,3.0);
            }
            else Stop(i);
            Label(i,"guard-dispenser");
            return true;
        }
    }
    if (tower>0)
    {
        GetEntPropVector(tower,Prop_Send,"m_vecOrigin",p);
        if (D(pos[i],p)>235.0 && Safe(i,p,p,330.0)) Move(i,p,125.0);
        else Stop(i);
    }
    else Stop(i);
    Label(i,"metal-recheck");
    return true;
}
bool DefendNest(int i,int j,int tower,float d,bool visible)
{
    if (tower>0)
    {
        float p[3];
        GetEntPropVector(tower,Prop_Send,"m_vecOrigin",p);
        if (D(pos[i],p)>156.0 && Safe(i,p,p,320.0))
        {
            ReadyTool(i);
            Move(i,p,98.0);
        }
        else
        {
            if (NeedsRepair(tower) || CanImprove(tower) || NeedsRounds(i,tower,false)) ReadyTool(i);
            else if (visible && d<1120.0) Attack(i,j,d,visible,false);
            Stop(i);
        }
    }
    else
    {
        if (cvExplore && cvExplore.BoolValue && !b[i].buildUntil) ReadyTool(i);
        Stop(i);
    }
    Label(i,"cover-nest");
    return true;
}
bool Engineer(int i,int j,float d,bool visible)
{
    if (!cvBuild.BoolValue) { b[i].controlled=false; return true; }
    int tower=OwnBuilding(i,true),station=OwnBuilding(i,false);
    int entrance=OwnedPad(i,0),exitPad=OwnedPad(i,1);
    shop[i].wrenchAim=0;
    shop[i].approachTime=0.0;
    TrackInvestment(i,tower);
    if (shop[i].source && tower<1 && cvTactics && cvTactics.BoolValue)
    {
        mind[i].started=mind[i].relocate=0.0;
        mind[i].localPlans=mind[i].shifts=0;
        fight[i].brokenUntil=now+3.65;
        b[i].buildUntil=0.0;
        act[i].planSince=0.0;
        tac[i].noHigh=0.0;
        fight[i].retreatBy=0.0;
    }
    shop[i].source=tower>0 ? EntIndexToEntRef(tower) : 0;
    // A committed descent may still be interrupted on the upper floor.
    if (shop[i].exitBy && !grounded[i] && ContinueExit(i)) return true;
    if (EngineerDanger(i,j,d,visible) || (fight[i].brokenUntil>now && d<850.0 && !invuln[i]))
    {
        if (b[i].defend<=now)
        {
            shop[i].evasions++;
            pilot[i].atPadBy=0.0;
            shop[i].fleeing=0.0;
            shop[i].detourUntil=shop[i].padUntil=0.0;
            act[i].escapeUntil=act[i].stepAway=0.0;
            if (shop[i].exitBy) EndExit(i,false);
            ClearWorkshopRoute(i);
            if (b[i].supply) ReleaseSupply(i,false);
            if (g_CvarDebug.BoolValue) Record("evade uid=%d dist=%.0f seen=%d",GetClientUserId(i),d,visible);
        }
        b[i].defend=now+1.2;
    }
    if (b[i].defend>now && !invuln[i])
    {
        if (shop[i].exitBy) EndExit(i,false);
        shop[i].lastCall=0.0;
        b[i].service=0;
        tac[i].workUntil=0.0;
        b[i].jumpEnd=0.0;
        CancelBuild(i,0.65);
        Attack(i,j,d,visible,false);
        if (tac[i].padHold<=now && TowerCover(i,j,tower,d)) return true;
        if (!EscapePad(i,j,entrance,exitPad))
        {
            RunFromHale(i,j);
            Label(i,"eng-escape");
        }
        return true;
    }
    if (shop[i].exitBy && ContinueExit(i)) return true;
    if (mind[i].by && mind[i].down>now && WalkTurn(i)) return true;
    tac[i].padHold=0.0;
    if (Prop(i,"m_bCarryingObject")) { b[i].controlled=false; return true; }
    int metal=Ammo(i,3);
    if (metal<0) return DefendNest(i,j,tower,d,visible);
    WatchMetal(i,metal);
    if (tower<1 || station<1) act[i].nestSince=0.0;
    else if (!act[i].nestSince) act[i].nestSince=now;
    if (!act[i].planSince) act[i].planSince=now;
    // If we were launched while collecting, do not request another pad
    // or start a teleporter trip above a base with ready stock.
    if (tower>0 && station>0 && Operational(station) && !Prop(tower,"m_bHasSapper") &&
        (CanImprove(tower) || NeedsRepair(tower) || NeedsRounds(i,tower,false)) &&
        hp[i]>=maxHP[i]*cvHealth.FloatValue && (metal>=25 || Prop(station,"m_iAmmoMetal",0)>0))
    {
        float nest[3];
        GetEntPropVector(tower,Prop_Send,"m_vecOrigin",nest);
        if (pos[i][2]-nest[2]>66.0 && TryExit(i,nest))
        {
            if (b[i].supply) ReleaseSupply(i,false);
            return true;
        }
    }
    if ((hp[i]<maxHP[i]*cvHealth.FloatValue || b[i].supplyType==GET_HEALTH) && Restock(i,j,d,visible)) return true;
    int melee=GetPlayerWeaponSlot(i,2);
    bool mini=(Entity(melee) && Prop(melee,"m_iItemDefinitionIndex")==142) || (tower>0 && Prop(tower,"m_bMiniBuilding")!=0);
    int fix=-1,plan=-1,mode,required;
    int objects[4];
    objects[0]=tower;
    objects[1]=station;
    objects[2]=entrance;
    objects[3]=exitPad;
    for (int x; x<4; x++)
    {
        int e=objects[x];
        if (!NeedsRepair(e)) continue;
        if (Prop(e,"m_bHasSapper")) { fix=e; break; }
        if (fix<1 && (x<2 || (tower>0 && station>0))) fix=e;
    }
    bool shortage=NeedsRounds(i,tower,false);
    bool empty=NeedsRounds(i,tower,true);
    if (!shortage) job6[i].refresh=0.0;
    // Keep a dry sentry higher than a trip to place a new building.
    if (empty && (fix<1 || !Prop(fix,"m_bHasSapper")))
    {
        if (metal<1) return GetMetal(i,metal,35,station,tower);
        job6[i].refresh=now+2.1;
        if (b[i].supply) ReleaseSupply(i,false);
        tac[i].metalGoal=0;
        if (Service(i,tower)) return true;
    }
    // The sentry keeps assembling while we fetch metal for a dispenser.
    if (tower>0 && station<1 && fix==tower && !Prop(tower,"m_bHasSapper") && Prop(tower,"m_bBuilding")
        && metal<100 && cvScrap.FloatValue>0.0)
    {
        int ref;
        float p[3];
        if (b[i].supplyType==GET_METAL || NearMetal(i,MinF(865.0,cvScrap.FloatValue),ref,p))
            return GetMetal(i,metal,100,station,tower);
    }
    // Spend available metal on a dispenser as soon as the sentry is down.
    if (fix==tower && tower>0 && station<1 && metal>=100 && Prop(tower,"m_bBuilding")
        && !Prop(tower,"m_bHasSapper") && job6[i].defer<=now) fix=-1;
    if (fix>0 && (Prop(fix,"m_bHasSapper") || Prop(fix,"m_bBuilding")))
    {
        if (Service(i,fix)) return true;
        fix=-1;
    }
    if (fix>0 && metal>0 && Service(i,fix))
    {
        if (b[i].supplyType==GET_METAL) ReleaseSupply(i,false);
        tac[i].metalGoal=0;
        return true;
    }
    if (tower<1) { plan=2; required=mini ? 100 : 130; }
    else if (station<1 && job6[i].defer<=now) { plan=0; required=100; }
    else if (fix>0) required=25;
    else if (shortage)
    {
        job6[i].refresh=now+2.1;
        fix=tower;
        required=metal>0 ? 1 : 35;
    }
    else if (station<1 && !CanImprove(tower)) required=100;
    else if (EscapeProject(i,tower,station,entrance,exitPad))
    {
        plan=1;
        mode=exitPad<1 ? 1 : 0;
        required=50;
        // Carry both halves on a long trip where possible.
        if (mode && entrance<1 && metal<100 && b[i].buildUntil<=now && (boxes>0 || Operational(station)))
        {
            if (!tac[i].nextMetal) tac[i].nextMetal=now+4.7;
            if (now<tac[i].nextMetal) required=100;
        }
    }
    else if (!mini && CanImprove(tower))
    {
        fix=tower;
        int left=Prop(tower,"m_iUpgradeMetalRequired",200)-Prop(tower,"m_iUpgradeMetal");
        required=(left>0 && left<25) ? left : 25;
        // Standard wrench hits can invest a partial amount. Give one
        // attempt at contact before going to a supply farther away.
        if (metal>0 && metal<required && !b[i].supply && station>0 &&
            (pilot[i].partialUntil<=now || pilot[i].partialEnd>now))
        {
            float p[3],q[3];
            GetEntPropVector(tower,Prop_Send,"m_vecOrigin",p);
            GetEntPropVector(station,Prop_Send,"m_vecOrigin",q);
            if (D(pos[i],p)<63.0 && D(pos[i],q)>95.0)
            {
                if (pilot[i].partialUntil<=now)
                {
                    pilot[i].partialUntil=now+3.6;
                    pilot[i].partialEnd=now+1.18;
                }
                required=metal;
            }
        }
    }
    else if (CanImprove(station)) { fix=station; required=25; }
    // A long trip to get a single small pack barely pays for one swing.
    // Chain a nearby second box, but never wait here for it to respawn.
    if (plan<0 && fix==tower && tower>0 && required==25 && metal>=25 && metal<cvStock.IntValue &&
        !(Operational(station) && Prop(station,"m_iAmmoMetal",0)>=100) &&
        tac[i].metalGoal>0 && tac[i].collectUntil>now && !NeedsRepair(tower))
    {
        float nest[3],extra[3];
        GetEntPropVector(tower,Prop_Send,"m_vecOrigin",nest);
        if (D(pos[i],nest)>160.0)
        {
            int ref;
            bool stationPick;
            if (ClosestPack(i,GET_METAL,extra,460.0,ref,stationPick,false) && D(extra,nest)<D(pos[i],nest)+210.0 && FloatAbs(extra[2]-nest[2])<60.0 && LiftOnLine(pos[i],extra)<0)
                required=cvStock.IntValue;
        }
    }
    if (metal<required)
        return GetMetal(i,metal,required,station,tower);
    if (b[i].supplyType==GET_METAL) ReleaseSupply(i,false);
    tac[i].metalGoal=0;
    if (fix>0 && plan<0 && Service(i,fix)) return true;
    if (plan>=0 && now>=b[i].abandon)
    {
        if (plan==2 && cvExplore && cvExplore.BoolValue && LaunchWorkshop(i,j,d,visible)) return true;
        if (Place(i,j,tower,plan,mode)) return true;
        if (mode) tac[i].hideRest=now+7.0;
        if (plan==1 && !mode) b[i].abandon=now+0.68;
    }
    if (KeepHammering(i,tower,metal) && Service(i,tower)) return true;
    if (station>0 && plan==1 && !mode && exitPad>0 && tower>0)
    {
        float anchor[3];
        GetEntPropVector(tower,Prop_Send,"m_vecOrigin",anchor);
        if (D(pos[i],anchor)>195.0)
        {
            ReadyTool(i);
            Move(i,anchor,119.0);
            Label(i,"return-nest");
            return true;
        }
    }
    if (tower>0 && metal<70 && (station<1 || CanImprove(tower) || shortage || CanImprove(station)))
        return GetMetal(i,metal,100,station,tower);
    if (Restock(i,j,d,visible)) return true;
    return DefendNest(i,j,tower,d,visible);
}

// ---- Workshop return, local steering and escape -------------------------
bool WorkshopBot(int i)
{
    return role[i]==TFClass_Engineer && !mainBoss[i] && !act[i].summon && cvBuild.BoolValue;
}
void RejectPreview(int i,const float p[3],int type)
{
    int k=shop[i].deniedIndex;
    shop[i].deniedIndex=(k+1)%8;
    shop[i].deniedUntil[k]=now+13.5;
    shop[i].deniedType[k]=type;
    deniedBuild[i][k]=p;
    shop[i].invalid++;
}
bool AvoidSite(int i,const float p[3],int type)
{
    if (BuildForbidden(p) || LiftOnLine(p,p)>=0) return true;
    for (int k;k<8;k++)
        if (shop[i].deniedType[k]==type && now<shop[i].deniedUntil[k] && D(p,deniedBuild[i][k])<64.0) return true;
    return false;
}
void ClearWorkshopRoute(int i)
{
    pathGoal[i]=navEdge[i]=remain[i]=0;
    nextPlan[i]=toPad[i]=padEnd[i]=0.0;
    b[i].unstuck=b[i].edgeUntil=tac[i].evadeUntil=tac[i].vaultUntil=0.0;
    tac[i].bounces=tac[i].reversals=0;
    pathOK[i]=false;
}
// The radius includes the player hull. Do not treat an unrelated floor
// as part of the launch volume. If already inside, allow movement out.
int LiftOnLine(const float from[3], const float goal[3])
{
    for (int k;k<nPads;k++)
    {
        if (!wantsLift[k] || FloatAbs(pad[k][2]-from[2])>68.0) continue;
        float r=liftRadius[k];
        if (r<=0.0 || SegmentDist(pad[k],from,goal)>r) continue;
        if (D2(from,pad[k])<r && D2(goal,pad[k])>D2(from,pad[k])+1.0) continue;
        return k;
    }
    return -1;
}
void BypassLift(int i)
{
    if (!nPads || !grounded[i] || !b[i].walk || inFlight[i] || !WorkshopBot(i) ||
        shop[i].exitBy>now || b[i].defend>now || D2(b[i].move,NULL_VECTOR)<20.0 ||
        (!shop[i].source && !b[i].supply && b[i].buildUntil<=now)) return;
    float facing=Yaw(NULL_VECTOR,b[i].move);
    float p[3],q[3],walk[3];
    Offset(pos[i],facing,154.0,walk);
    if (shop[i].padUntil>now && D2(pos[i],shop[i].padGoal)>23.0 && LineWalk(pos[i],shop[i].padGoal,310.0)
        && Safe(i,pos[i],shop[i].padGoal,274.0) && LiftOnLine(pos[i],shop[i].padGoal)<0)
    {
        Drive(i,Yaw(pos[i],shop[i].padGoal),0.79);
        Label(i,"avoid-lift");
        return;
    }
    shop[i].padUntil=0.0;
    int padIndex=LiftOnLine(pos[i],walk);
    if (padIndex<0) return;
    float sign=b[i].stride ? b[i].stride : 1.0;
    float best=-NEVER;
    for (int k;k<12;k++)
    {
        float turn=(k%2 ? sign : -sign)*(0.51+0.34*float(k/2));
        Offset(pos[i],facing+turn,174.0,p);
        if (LiftOnLine(pos[i],p)>=0 || !Floor(p,q,58.0) || !LineWalk(pos[i],q) || !Safe(i,pos[i],q,252.0)) continue;
        float score=Cosine(turn)*151.0+MinF(D2(q,pad[padIndex]),220.0);
        if (score>best) { best=score; shop[i].padGoal=q; }
    }
    b[i].jumpEnd=0.0;
    shop[i].padSkips++;
    if (best>-NEVER)
    {
        shop[i].padUntil=now+0.95;
        Drive(i,Yaw(pos[i],shop[i].padGoal),0.79);
    }
    else
    {
        if (navEdge[i]) { shop[i].rejectEdge=navEdge[i]; shop[i].rejectUntil=now+3.3; }
        ClearWorkshopRoute(i);
        Stop(i);
    }
    Label(i,"avoid-lift");
}
bool EngineerDanger(int i,int j,float d,bool visible)
{
    if (invuln[i]) return false;
    float diff=FloatAbs(pos[i][2]-pos[j][2]);
    if (d<296.0 && diff<89.0) return true;
    if (b[i].lastHurt>0.0 && now-b[i].lastHurt<1.1 && d<685.0 && (visible || diff<112.0)) return true;
    if (!visible) return false;
    float radius=cvAvoidHale ? cvAvoidHale.FloatValue : 520.0;
    if (d<radius) return true;
    if (d>radius+360.0 || GetVectorLength(speed[j])<105.0) return false;
    float projected[3];
    projected=pos[j];
    for (int k;k<3;k++) projected[k]+=speed[j][k]*0.62;
    return SegmentDist(pos[i],pos[j],projected)<radius-38.0;
}
void RunFromHale(int i,int j)
{
    float p[3],q[3];
    float start=D(pos[i],pos[j]);
    Offset(pos[i],Yaw(pos[j],pos[i]),170.0,p);
    if (ExitLane(i,j,0.0)) return;
    if (LocalStep(i,p,j)) return;
    if (shop[i].fleeing>now && D2(pos[i],shop[i].escape)>39.0 && D(shop[i].escape,pos[j])>start+14.0 &&
        LineWalk(pos[i],shop[i].escape) && LiftOnLine(pos[i],shop[i].escape)<0)
    {
        Drive(i,Yaw(pos[i],shop[i].escape));
        return;
    }
    float best=-NEVER, angle=Yaw(pos[j],pos[i]);
    float predicted[3];
    predicted=pos[j];
    for (int axis;axis<2;axis++) predicted[axis]+=speed[j][axis]*0.38;
    for (int k;k<22;k++)
    {
        if (k==11 && best>-NEVER) break;
        int r=k%11;
        float turn=float((r+1)/2)*(r%2 ? -0.41 : 0.41);
        Offset(pos[i],angle+turn,k<11 ? 217.0 : 92.0,p);
        if (LiftOnLine(pos[i],p)>=0 || !Floor(p,q,62.0) || !LineWalk(pos[i],q)) continue;
        if (SegmentDist(pos[j],pos[i],q)<start-29.0) continue;
        float score=D(q,pos[j])+D(q,predicted)*0.62;
        float targetEye[3];
        targetEye=q;
        targetEye[2]+=60.0;
        if (!Sight(eye[j],targetEye)) score+=105.0;
        if (score>best) { best=score; shop[i].escape=q; }
    }
    if (best>-NEVER)
    {
        shop[i].fleeing=now+0.78;
        Drive(i,Yaw(pos[i],shop[i].escape));
    }
    else Retreat(i,j,0.48*b[i].stride);
}
// Test the descent using world coordinates and the current gravity.
// The general brake remains enabled everywhere outside this short manoeuvre.
float WorkDepth(int i)
{
    if (!cvWorkDrop || cvWorkDrop.FloatValue<68.0 || hp[i]<60) return 0.0;
    float g=VerticalPull(i);
    if (g<530.0 || g>1450.0) return 0.0;
    return MinF(cvWorkDrop.FloatValue,644.0*644.0/(2.0*g));
}
bool ValidBottom(int i,const float q[3])
{
    return !Harm(q) && LiftOnLine(q,q)<0 && Safe(i,q,q,339.0) && Clearance(q,q,3.0,84.0)>0.99;
}
// Both a strip across the lip and a broad runway below are mandatory.
// Do not assume that the centre of an adjacent NAV area is safe.
bool TestExit(int i,const float dest[3],float a,float depth)
{
    float p[3],q[3],top[3],first[3],lip[3];
    float upper=pos[i][2],edge;
    for (int k=1;k<=23;k++)
    {
        Offset(pos[i],a,35.0*float(k),p);
        if (!Floor(p,q,depth+1.0)) return false;
        float drop=upper-q[2];
        if (drop<19.0 && drop>-17.0) continue;
        if (drop<66.0 || drop>depth || FloatAbs(q[2]-dest[2])>54.0) return false;
        edge=float(k)*35.0;
        lip=p;
        first=q;
        break;
    }
    if (!edge || LiftOnLine(pos[i],lip)>=0 || !Safe(i,pos[i],lip,273.0)) return false;
    Offset(lip,a,72.0,top);
    if (Clearance(pos[i],top,15.0,84.0)<0.997) return false;
    // Check both sides of long approaches. A centre ray alone could
    // follow a tight rail or skim a second ledge.
    for (float run=34.0;run<edge-29.0;run+=63.0)
    {
        Offset(pos[i],a,run,p);
        for (int side=-1;side<=1;side+=2)
        {
            float shoulder[3];
            shoulder=p;
            shoulder[0]-=Sine(a)*float(side)*20.0;
            shoulder[1]+=Cosine(a)*float(side)*20.0;
            if (!Floor(shoulder,q,27.0) || FloatAbs(q[2]-upper)>18.0) return false;
        }
    }
    // The body must clear the overhang. Validate the landing in front,
    // to either side and past the intended stopping point.
    for (int k;k<12;k++)
    {
        float along=42.0+float(k%4)*64.0;
        float side=k<4 ? 0.0 : (k<8 ? 39.0 : -39.0);
        Offset(first,a,along,p);
        p[0]-=Sine(a)*side;
        p[1]+=Cosine(a)*side;
        if (!Floor(p,q,29.0) || FloatAbs(q[2]-first[2])>19.0 || upper-q[2]>depth || !ValidBottom(i,q)) return false;
        top=q;
        top[2]=upper;
        if (k<4 && Clearance(top,q,4.0,83.0)<0.995) return false;
        if (k==2) shop[i].landing=q;
    }
    if (LiftOnLine(first,shop[i].landing)>=0) return false;
    shop[i].lip=lip;
    shop[i].origin=pos[i];
    return true;
}
void EndExit(int i,bool landed)
{
    if (landed)
    {
        shop[i].landings++;
        shop[i].retries=0;
        shop[i].progressRef=0;
    }
    else shop[i].cancelled++;
    shop[i].exitBy=b[i].dropUntil=0.0;
    shop[i].airborne=false;
    shop[i].seekDrop=now+(landed ? 2.2 : 0.68);
    ClearWorkshopRoute(i);
}
bool ContinueExit(int i)
{
    if (shop[i].exitBy<=0.0) return false;
    if (grounded[i] && FloatAbs(pos[i][2]-shop[i].landing[2])<35.0)
    {
        EndExit(i,true);
        return false;
    }
    float q[3],aim[3];
    bool cancel=now>=shop[i].exitBy || Harm(pos[i]) || !ValidBottom(i,shop[i].landing)
        || !Floor(shop[i].landing,q,26.0) || FloatAbs(q[2]-shop[i].landing[2])>18.0;
    if (grounded[i] && (shop[i].airborne ||
        D2(speed[i],NULL_VECTOR)>365.0 || speed[i][2]>49.0 || pos[i][2]-shop[i].landing[2]>WorkDepth(i))) cancel=true;
    if (cancel)
    {
        EndExit(i,false);
        return false;
    }
    aim=shop[i].landing;
    if (grounded[i])
    {
        float route[3];
        route=shop[i].lip;
        if (D2(pos[i],route)>128.0)
        {
            float future[3];
            Offset(pos[i],Yaw(pos[i],route),89.0,future);
            if (!Footing(pos[i],future,29.0) || !Safe(i,pos[i],future,250.0))
            {
                EndExit(i,false);
                return false;
            }
        }
        if (now>shop[i].velocityCheck)
        {
            float remaining=D2(pos[i],route);
            if (remaining>shop[i].startExit-40.0 && remaining>26.0)
            {
                EndExit(i,false);
                return false;
            }
            shop[i].startExit=remaining;
            shop[i].velocityCheck=now+0.80;
        }
        if (SegmentDist(pos[i],shop[i].origin,route)>32.0 || LiftOnLine(pos[i],route)>=0
            || Clearance(pos[i],route,16.0,82.0)<0.99)
        {
            EndExit(i,false);
            return false;
        }
    }
    else
    {
        shop[i].airborne=true;
        for (int axis;axis<2;axis++) aim[axis]-=speed[i][axis]*0.25;
    }
    b[i].jumpEnd=0.0;
    if (!grounded[i] && D2(pos[i],aim)<22.0) Stop(i);
    else Drive(i,Yaw(pos[i],aim),grounded[i] ? Clamp(208.0/MaxF(1.0,g_CvarMoveSpeed.FloatValue),0.38,1.0) : 0.60);
    Label(i,"nest-descent");
    job6[i].busy=now+0.29;
    return true;
}
bool TryExit(int i,const float goal[3])
{
    if (shop[i].seekDrop>now || shop[i].detourUntil>now || !grounded[i] || inFlight[i] || Harm(pos[i]) ||
        D2(speed[i],NULL_VECTOR)>332.0 || speed[i][2]>45.0) return false;
    float depth=WorkDepth(i), gap=pos[i][2]-goal[2];
    if (gap<67.0 || gap>depth+29.0) return false;
    shop[i].seekDrop=now+0.24;
    float angle=Yaw(pos[i],goal);
    for (int k;k<4;k++)
    {
        if (k && (OutOfTime() || nTraces>610)) break;
        int index=shop[i].sector;
        shop[i].sector=(index+1)%16;
        float offset;
        if (index>=8) offset=float(index-8)*0.785398-angle;
        else offset=(index%2 ? 0.785398 : -0.785398)*float((index+1)/2);
        if (!TestExit(i,goal,angle+offset,depth)) continue;
        ClearWorkshopRoute(i);
        shop[i].padUntil=shop[i].detourUntil=0.0;
        shop[i].airborne=false;
        shop[i].startExit=D2(pos[i],shop[i].lip);
        shop[i].velocityCheck=now+0.80;
        shop[i].drops++;
        shop[i].exitBy=now+2.1+D2(pos[i],shop[i].lip)/160.0;
        b[i].dropUntil=shop[i].exitBy;
        return ContinueExit(i);
    }
    return false;
}
// Look for a real route around an object. Both endpoints are traced.
// Include short candidates so this also works when squeezed between props.
bool WorkAround(int i,const float goal[3])
{
    float base=Yaw(pos[i],goal), best=-NEVER;
    float sign=shop[i].retries%2 ? 1.0 : -1.0;
    float gap=D(pos[i],goal);
    for (int k;k<24;k++)
    {
        if (k>=6 && OutOfTime()) break;
        float p[3],q[3];
        float side=k%2 ? -sign : sign;
        float a=base+side*(0.59+float(k/2%6)*0.43);
        Offset(pos[i],a,k<12 ? Clamp(gap*0.6,105.0,235.0) : 79.0,p);
        if (!Floor(p,q,56.0) || FloatAbs(q[2]-pos[i][2])>38.0 || LiftOnLine(pos[i],q)>=0 ||
            !LineWalk(pos[i],q) || !Safe(i,pos[i],q,252.0) || Clearance(q,q,3.0)<0.99) continue;
        bool leads=LineWalk(q,goal,480.0) && LiftOnLine(q,goal)<0;
        float merit=(leads ? 510.0 : 0.0)+(gap-D(q,goal))*0.67+(side==sign ? 38.0 : 0.0);
        if (shop[i].turnAt>now && D(q,shop[i].lastAvoid)<96.0) merit-=364.0;
        if (k<12 && !leads) merit+=105.0;
        if (merit>best) { best=merit; shop[i].detour=q; }
    }
    if (best==-NEVER) return false;
    shop[i].lastAvoid=shop[i].detour;
    shop[i].turnAt=now+6.0;
    shop[i].detourUntil=now+0.5+D(pos[i],shop[i].detour)/185.0;
    shop[i].alternate++;
    return true;
}
void RenewWork(int i,float gap)
{
    shop[i].nearest=gap;
    shop[i].progressAt=now;
    shop[i].bumps=b[i].edgeStops+b[i].pulseStops+tac[i].reroutes;
}
void ReplanWork(int i,const float goal[3])
{
    if (navEdge[i])
    {
        shop[i].rejectEdge=navEdge[i];
        shop[i].rejectUntil=now+5.8;
    }
    ClearWorkshopRoute(i);
    shop[i].stuck++;
    job6[i].reachBy=now+3.5;
    shop[i].retries++;
    act[i].stalls++;
    act[i].approachAt=0.0;
    shop[i].padUntil=0.0;
    shop[i].seekDrop=0.0;
    RenewWork(i,D(pos[i],goal));
    if (WorkAround(i,goal))
    {
        act[i].recoveries++;
        shop[i].seekDrop=shop[i].detourUntil;
    }
    if (g_CvarDebug.BoolValue) Record("work-route uid=%d dz=%.0f gap=%.0f tries=%d",GetClientUserId(i),goal[2]-pos[i][2],D(pos[i],goal),shop[i].retries);
}
// Keep a building-centric progress window. Do not reset it on a new
// steering angle, a shot at Hale, a supply decision or a wrench request.
bool BackToWork(int i,int e,const float p[3],float gap,bool clear)
{
    int ref=EntIndexToEntRef(e);
    if (ref!=shop[i].progressRef || now-shop[i].lastCall>6.0 || D(p,shop[i].goal)>89.0)
    {
        shop[i].progressRef=ref;
        shop[i].goal=p;
        shop[i].retries=0;
        shop[i].detourUntil=0.0;
        RenewWork(i,gap);
    }
    shop[i].lastCall=now;
    if (clear && gap<72.0 && FloatAbs(pos[i][2]-p[2])<43.0)
    {
        shop[i].detourUntil=shop[i].padUntil=0.0;
        RenewWork(i,gap);
        return false;
    }
    if (gap+39.0<shop[i].nearest) RenewWork(i,gap);
    float elapsed=now-shop[i].progressAt;
    int edgesSeen=b[i].edgeStops+b[i].pulseStops+tac[i].reroutes-shop[i].bumps;
    bool down=pos[i][2]-p[2]>66.0;
    if (down && TryExit(i,p))
    {
        RenewWork(i,gap);
        return true;
    }
    if (down && !shop[i].sector && grounded[i] && shop[i].shiftAt<=now && shop[i].detourUntil<=now &&
        elapsed>0.65 && shop[i].seekDrop>now && WorkDepth(i)>=pos[i][2]-p[2]-20.0)
    {
        // A covered side of the building may have no direct exit. Traverse
        // the current floor to change the sample origin before scanning again.
        shop[i].shiftAt=now+1.82;
        ReplanWork(i,p);
    }
    if (shop[i].detourUntil<=now && (elapsed>2.45 || (edgesSeen>=2 && elapsed>0.6)) && grounded[i])
        ReplanWork(i,p);
    if (shop[i].detourUntil>now)
    {
        if (D(pos[i],shop[i].detour)>25.0 && LineWalk(pos[i],shop[i].detour) && Safe(i,pos[i],shop[i].detour,245.0))
        {
            Drive(i,Yaw(pos[i],shop[i].detour),0.81);
            Label(i,"work-around");
            return true;
        }
        shop[i].detourUntil=0.0;
        ClearWorkshopRoute(i);
    }
    return false;
}
// Clamp a nearby approach to a safe point at which a wrench can connect.
// A short move next to the target must not brake on the *building* behind it.
bool FinalApproach(int i)
{
    if (!WorkshopBot(i) || !grounded[i] || shop[i].approachTime<=now || b[i].defend>now ||
        !b[i].service || job6[i].busy<=now || Harm(pos[i]) || D2(speed[i],NULL_VECTOR)>240.0) return false;
    float p[3],q[3];
    if (!ObjPos(b[i].service,p) || D(pos[i],p)>103.0 || FloatAbs(pos[i][2]-p[2])>25.0) return false;
    if (D2(b[i].move,NULL_VECTOR)<5.0) return D2(speed[i],NULL_VECTOR)<75.0;
    float a=Yaw(NULL_VECTOR,b[i].move);
    if (Cosine(a-Yaw(pos[i],p))<0.83) return false;
    Offset(pos[i],a,Clamp(D2(pos[i],p)-46.0,4.0,34.0),q);
    return LiftOnLine(pos[i],q)<0 && Footing(pos[i],q,30.0) && Clearance(pos[i],q,6.0,81.0)>0.98;
}
void TrackWrench(int i,float time,float angles[3])
{
    if (!shop[i].wrenchAim || shop[i].approachTime<time || !b[i].service || b[i].defend>time || b[i].boss || act[i].summon || act[i].focus) return;
    int e=EntRefToEntIndex(b[i].service);
    if (!Entity(e) || Owner(e,"m_hBuilder")!=i || !b[i].weapon || gun[i]!=EntRefToEntIndex(b[i].weapon)
        || gun[i]!=GetPlayerWeaponSlot(i,2)) return;
    float target[3],origin[3],vec[3];
    GetClientEyePosition(i,origin);
    GetEntPropVector(e,Prop_Send,"m_vecOrigin",target);
    target[2]+=Prop(e,"m_iObjectType",-1)==1 ? 9.0 : 30.0;
    if (D(origin,target)>112.0) return;
    MakeVectorFromPoints(origin,target,vec);
    GetVectorAngles(vec,angles);
    if (angles[0]>180.0) angles[0]-=360.0;
    if (angles[1]>180.0) angles[1]-=360.0;
    angles[0]=Clamp(angles[0],-89.0,89.0);
    angles[2]=0.0;
    b[i].look=angles;
}
// A reserve at our feet is often enough for several wrench swings. Walk
// to the near face instead of projecting a waypoint into the dispenser.
bool PreferStock(int i,int station,int amount,int goal)
{
    if (amount>=goal || !Operational(station) || Prop(station,"m_iAmmoMetal",-1)<1) return false;
    if (amount>=25 && goal>=100 && Prop(station,"m_iAmmoMetal",0)<goal-amount) return false;
    int ref=EntIndexToEntRef(station);
    if (IgnorePickup(i,ref) || MetalBlocked(i,ref)) return false;
    float p[3];
    if (!ObjPos(ref,p,team[i]) || D(pos[i],p)>368.0 || FloatAbs(pos[i][2]-p[2])>54.0 || !Safe(i,pos[i],p,259.0)) return false;
    if (LiftOnLine(pos[i],p)>=0) return false;
    // A nearly empty dispenser across the base can cost a full round
    // trip for a fraction of a hit. Prefer a closer, safe pickup instead.
    float dist=D(pos[i],p);
    if (dist>106.0 && !b[i].supply && boxes && act[i].nextRescan<=now)
    {
        int pack;
        float box[3];
        float radius=Prop(station,"m_iAmmoMetal",0)+amount<goal ? dist+90.0 : dist*0.64;
        if (NearMetal(i,MinF(radius,cvScrap.FloatValue),pack,box) &&
            FloatAbs(box[2]-pos[i][2])<53.0 && LiftOnLine(pos[i],box)<0 && Safe(i,pos[i],box,269.0))
        {
            StartSupply(i,pack,GET_METAL,amount,box,false);
            act[i].nextRescan=now+0.42;
            return true;
        }
    }
    // Finish an already committed box trip unless the dispenser is
    // right here. Avoid restarting the timeout every time it refills.
    if (b[i].supply && b[i].supply!=ref && b[i].supplyType==GET_METAL && D(pos[i],p)>96.0) return false;
    if (b[i].supply!=ref || b[i].supplyType!=GET_METAL)
    {
        if (b[i].supply) ReleaseSupply(i,false);
        StartSupply(i,ref,GET_METAL,amount,p,true);
    }
    return true;
}

// Engineer micro-navigation. Keep the player hull out of the expanded
// footprint of each object. A trace starting inside the owner's building
// may never clear. Only an outward or tangential move can ignore that one
// collider. The other building, terrain and other props remain solid.
bool Footprint(const float a[3],const float z[3],const float p[3],bool &overlap)
{
    overlap=false;
    if (FloatAbs(p[2]-a[2])>61.0) return true;
    float x=a[0]-p[0],y=a[1]-p[1],dx=z[0]-a[0],dy=z[1]-a[1];
    if (FloatAbs(x)<45.0 && FloatAbs(y)<45.0)
    {
        overlap=true;
        return x*dx+y*dy>=-0.05 && (FloatAbs(x)>=FloatAbs(y) ? x*dx : y*dy)>=-0.05 &&
            MaxF(FloatAbs(x+dx),FloatAbs(y+dy))>=44.9;
    }
    float lo=0.0,hi=1.0;
    for (int k;k<2;k++)
    {
        float delta=z[k]-a[k],offset=p[k]-a[k];
        if (FloatAbs(delta)<0.001)
        {
            if (FloatAbs(offset)>=44.9) return true;
            continue;
        }
        float l=(offset-44.9)/delta,h=(offset+44.9)/delta;
        lo=MaxF(lo,MinF(l,h));
        hi=MinF(hi,MaxF(l,h));
        if (lo>=hi) return true;
    }
    return false;
}
bool PassBase(const float a[3],const float z[3],int tower,int station,const float s[3],const float d[3],int &ignore)
{
    bool inside;
    ignore=-1;
    if (tower>0)
    {
        if (!Footprint(a,z,s,inside)) return false;
        if (inside) ignore=tower;
    }
    if (station>0)
    {
        if (!Footprint(a,z,d,inside)) return false;
        if (inside) ignore=station;
    }
    return true;
}
bool ClearStep(int i,const float p[3],float q[3],int ignore,bool fleeing)
{
    if (LiftOnLine(pos[i],p)>=0 || (!fleeing && !Safe(i,pos[i],p,239.0))) return false;
    if (!Floor(p,q,43.0) || FloatAbs(q[2]-pos[i][2])>20.0) return false;
    float mid[3],at[3];
    AddVectors(pos[i],q,mid);
    ScaleVector(mid,0.5);
    if (!Floor(mid,at,32.0) || FloatAbs(at[2]-mid[2])>16.0) return false;
    return Clearance(pos[i],q,17.0,82.0,ignore)>0.992;
}
void CommitStep(int i,float a,float dist,bool escape)
{
    b[i].jumpEnd=tac[i].vaultUntil=b[i].unstuck=b[i].edgeUntil=0.0;
    tac[i].evadeUntil=0.0;
    pilot[i].guided=now+0.18;
    Drive(i,a,escape ? 1.0 : Clamp(dist/61.0,0.22,1.0));
}
// Test a short step first. If blocked, pick a side whose next leg can
// reach the goal, then hold the side through the turn around the corner.
bool LocalStep(int i,const float goal[3],int flee=0)
{
    if (!WorkshopBot(i) || !grounded[i] || inFlight[i] || shop[i].exitBy>now || Harm(pos[i])) return false;
    float len=D2(pos[i],goal);
    if (len<2.0 || FloatAbs(goal[2]-pos[i][2])>55.0) return false;
    if (!flee && pilot[i].pathRetry>now) return false;
    int tower=OwnBuilding(i,true),station=OwnBuilding(i,false);
    float s[3],d[3];
    if (tower>0) GetEntPropVector(tower,Prop_Send,"m_vecOrigin",s);
    if (station>0) GetEntPropVector(station,Prop_Send,"m_vecOrigin",d);
    if ((tower<1 || D(pos[i],s)>172.0) && (station<1 || D(pos[i],d)>172.0)) return false;
    float a=Yaw(pos[i],goal),end[3],q[3],step=MinF(len,103.0);
    Offset(pos[i],a,step,end);
    int ignore;
    bool clear=PassBase(pos[i],end,tower,station,s,d,ignore);
    if (clear && ClearStep(i,end,q,ignore,flee>0))
    {
        // For distant objectives leave the global route alone unless we
        // have to get clear of a collider before path following can start.
        if (len>340.0 && ignore<0 && !flee) return false;
        if (ignore>0) pilot[i].overlap++;
        CommitStep(i,a,step,flee>0);
        return true;
    }
    // A wall unrelated to our buildings belongs to the NAV planner.
    if (clear && ignore<0 && !flee && len>135.0) return false;
    float best=-NEVER,choice,span;
    float prefer=pilot[i].sideBy>now ? pilot[i].side : b[i].stride;
    if (!prefer) prefer=1.0;
    bool leaving;
    for (int k=1;k<=16;k++)
    {
        float turn=(k%2 ? prefer : -prefer)*float((k+1)/2)*0.392699;
        float angle=a+turn;
        float travel=flee ? 100.0 : 79.0;
        Offset(pos[i],angle,travel,end);
        if (!PassBase(pos[i],end,tower,station,s,d,ignore)) continue;
        if (flee && SegmentDist(pos[flee],pos[i],end)<D(pos[i],pos[flee])-15.0) continue;
        int unused;
        float score=len-D2(end,goal);
        if (PassBase(end,goal,tower,station,s,d,unused)) score+=96.0;
        if (turn*prefer>0.0) score+=pilot[i].sideBy>now ? 44.0 : 6.0;
        if (flee) score+=1.35*(D(end,pos[flee])-D(pos[i],pos[flee]));
        if (score<=best || !ClearStep(i,end,q,ignore,flee>0)) continue;
        best=score;
        choice=turn;
        span=travel;
        leaving=ignore>0;
    }
    if (best<=-NEVER)
    {
        pilot[i].deadEnds++;
        pilot[i].pathRetry=now+0.32;
        pilot[i].sideBy=0.0;
        return false;
    }
    if (leaving) pilot[i].overlap++;
    pilot[i].around++;
    pilot[i].side=choice>0.0 ? 1.0 : -1.0;
    pilot[i].sideBy=now+0.7;
    CommitStep(i,a+choice,span,flee>0);
    return true;
}
// When the overshoot probe lands inside our building, test the floor
// underneath that object. Never ignore a pit or a hazard behind the hull.
bool BaseFloor(int i,const float a[3],const float z[3],float depth,float time)
{
    if (pilot[i].guided<=time || !WorkshopBot(i)) return false;
    for (int k;k<2;k++)
    {
        int e=OwnBuilding(i,k==0);
        if (e<1) continue;
        float p[3],q[3],mid[3];
        GetEntPropVector(e,Prop_Send,"m_vecOrigin",p);
        if (FloatAbs(p[2]-a[2])>29.0 || SegmentDist(p,a,z)>38.0) continue;
        AddVectors(a,z,mid);
        ScaleVector(mid,0.5);
        if (RawGround(mid,q,depth,e) && !Harm(q) && RawGround(z,q,depth,e) && !Harm(q)) return true;
    }
    return false;
}
void ReadyTool(int i)
{
    act[i].focus=0;
    b[i].keys&=~(IN_ATTACK|IN_ATTACK2|IN_RELOAD);
    Want(i,GetPlayerWeaponSlot(i,2));
}
void TrackInvestment(int i,int tower)
{
    if (tower<1) { pilot[i].seenTower=0; return; }
    int ref=EntIndexToEntRef(tower);
    int current=(Prop(tower,"m_iUpgradeLevel",1)-1)*200+Prop(tower,"m_iUpgradeMetal");
    if (pilot[i].seenTower==ref && current>pilot[i].seenInvestment)
        pilot[i].deposits+=current-pilot[i].seenInvestment;
    pilot[i].seenTower=ref;
    pilot[i].seenInvestment=current;
}

// A usable retreat needs floor both at the stop and beyond it. Reuse the
// winning direction briefly instead of alternating sides on each decision.
bool ExitLane(int i,int j,float offset)
{
    if (!cvTactics || !cvTactics.BoolValue || !grounded[i] || inFlight[i] || Harm(pos[i])) return false;
    float d=D(pos[i],pos[j]),goal[3];
    if (fight[i].retreatBy>now && D(pos[i],fight[i].retreatGoal)>42.0 &&
        D(pos[j],fight[i].retreatGoal)>d+27.0 && LineWalk(pos[i],fight[i].retreatGoal) && !Harm(fight[i].retreatGoal))
    {
        Drive(i,Yaw(pos[i],fight[i].retreatGoal));
        return true;
    }
    float a=Yaw(pos[j],pos[i]),best=-NEVER;
    for (int k;k<11;k++)
    {
        if (k>3 && OutOfTime()) break;
        float angle=a+offset*0.45+float((k+1)/2)*(k%2 ? -0.38 : 0.38);
        float p[3],q[3],extra[3],floor[3];
        Offset(pos[i],angle,183.0,p);
        if (!Floor(p,q,65.0) || !LineWalk(pos[i],q) || LiftOnLine(pos[i],q)>=0 ||
            SegmentDist(pos[j],pos[i],q)<d-24.0 || D(q,pos[j])<d-2.0) continue;
        int open;
        for (int n;n<3;n++)
        {
            Offset(q,angle+(n==0 ? 0.0 : (n==1 ? 0.87 : -0.87)),148.0,extra);
            if (!Floor(extra,floor,65.0) || !LineWalk(q,floor) || LiftOnLine(q,floor)>=0) continue;
            open+=n==0 ? 2 : 1;
        }
        float score=D(q,pos[j])+float(open)*60.0-(open==0 ? 270.0 : 0.0);
        if (Safe(i,q,q,210.0)) score+=70.0;
        if (score>best) { best=score; goal=q; }
    }
    if (best<=-NEVER) return false;
    fight[i].retreatBy=now+0.53;
    fight[i].retreatGoal=goal;
    Drive(i,Yaw(pos[i],goal));
    return true;
}
bool TowerCover(int i,int j,int tower,float dist)
{
    if (!cvTactics || !cvTactics.BoolValue || !Operational(tower) || !grounded[i] || dist<120.0 ||
        hp[i]<43 || Prop(tower,"m_iHealth")<54 || TowerShells(tower)==0 || primed[j]) return false;
    float anchor[3],predicted[3];
    GetEntPropVector(tower,Prop_Send,"m_vecOrigin",anchor);
    float r=D2(pos[i],anchor);
    if (r>255.0 || D(pos[j],anchor)>470.0 || FloatAbs(anchor[2]-pos[i][2])>46.0 ||
        FloatAbs(anchor[2]-pos[j][2])>114.0) return false;
    predicted=pos[j];
    for (int a;a<2;a++) predicted[a]+=Clamp(speed[j][a]*0.25,-69.0,69.0);
    float behind=Yaw(predicted,anchor);
    float delta=ShortAngle(RadToDeg(behind-Yaw(anchor,pos[i])));
    float rad=Clamp(r,76.0,112.0);
    if (r>=68.0 && r<=128.0 && FloatAbs(delta)<14.0 && dist>170.0)
    {
        Stop(i);
        Label(i,"eng-cover");
        return true;
    }
    int dir=delta>0.0 ? 1 : -1;
    if (FloatAbs(delta)>144.0 && fight[i].pivotUntil>now && fight[i].orbit) dir=fight[i].orbit;
    for (int s;s<2;s++)
    {
        float step=MinF(43.0,FloatAbs(delta));
        if (s==1 && step<27.0) break;
        float yaw=Yaw(anchor,pos[i])+DegToRad(step)*float(dir);
        float test[3],q[3];
        Offset(anchor,yaw,rad,test);
        if (Floor(test,q,44.0) && FloatAbs(q[2]-anchor[2])<22.0 && Clearance(q,q,5.0)>0.99 &&
            D(q,pos[j])>116.0 && SegmentDist(pos[j],pos[i],q)>=MinF(dist-17.0,121.0) &&
            LiftOnLine(pos[i],q)<0 && LocalStep(i,q))
        {
            fight[i].orbit=dir;
            fight[i].pivotUntil=now+0.73;
            fight[i].pivots++;
            Label(i,"eng-orbit");
            return true;
        }
        dir=-dir;
    }
    return false;
}
void ClosePlot(int i)
{
    int k=fight[i].rejectCursor;
    closedSites[i][k]=b[i].buildGoal;
    fight[i].rejectBy[k]=now+32.0;
    fight[i].rejectCursor=(k+1)%5;
    fight[i].builds++;
}
bool BadPlot(int i,const float p[3])
{
    for (int k;k<5;k++)
        if (fight[i].rejectBy[k]>now && D(p,closedSites[i][k])<165.0) return true;
    return false;
}
bool RelocatePlot(int i,int j)
{
    float best=-NEVER,goal[3],a;
    if (nodes<2 || OutOfTime()) return false;
    int start=GetRandomInt(1,nodes);
    for (int k;k<38 && k<nodes;k++)
    {
        if (k>4 && OutOfTime()) break;
        int n=1+(start-1+k*(nodes/39+1))%nodes;
        float d=D(pos[i],centre[n]);
        if (!head[n] || d<224.0 || d>1350.0 || avoidNode[n]>now || BadPlot(i,centre[n]) ||
            (team[i]==2 && tfFlags[n]&0x8000) || (team[i]==3 && tfFlags[n]&0x10000)) continue;
        float p[3],q[3],v[3],floor[3];
        if (!Floor(centre[n],p) || AvoidSite(i,p,2) || !Safe(i,p,p,404.0) || Clearance(p,p,4.0)<0.99) continue;
        float angle=Yaw(p,pos[j]);
        for (int x;x<4;x++)
        {
            float yaw=angle+1.5708*float(x);
            Offset(p,yaw,77.0,q);
            if (!Floor(q,floor,28.0) || FloatAbs(p[2]-floor[2])>14.0 || AvoidSite(i,floor,2) ||
                Clearance(p,floor,4.0,68.0)<0.99 || BadPlot(i,floor)) continue;
            v=p;v[2]+=51.0;
            float score=Clamp(p[2]-pos[i][2],-180.0,360.0)*1.35-d*0.17+(Sight(v,eye[j]) ? 108.0 : 0.0);
            if (score>best) { best=score; goal=p; a=yaw; }
            break;
        }
    }
    if (best<=-NEVER || !Plan(i,goal,0,2350.0)) return false;
    b[i].buildGoal=goal;
    b[i].placeYaw=a;
    tac[i].topSite=goal[2]>pos[i][2]+35.0;
    return true;
}
// Select a reachable firing position above the current floor before the
// ordinary line-holding rule can pin a Sniper at spawn.
bool Ridge(int i,int j,bool sniper,bool guard=false,const float home[3]=NULL_VECTOR)
{
    if (!cvTactics || !cvTactics.BoolValue || !nodes || invuln[i] || hp[i]<maxHP[i]*0.5 ||
        !grounded[i] || b[i].supply || D(pos[i],pos[j])<(sniper ? 823.0 : 531.0)) return false;
    if (guard && (!Entity(GetPlayerWeaponSlot(i,0)) || Reserve(i,GetPlayerWeaponSlot(i,0),0)<85 ||
        hp[i]<maxHP[i]*0.82 || (D(pos[i],home)>478.0 && fight[i].highUntil<=now))) return false;
    if (fight[i].highUntil>now && fight[i].highGuard!=guard) fight[i].highUntil=0.0;
    if (fight[i].highUntil>now)
    {
        if (guard && D(fight[i].ridge,home)>433.0) { fight[i].highUntil=0.0; return false; }
        if (guard && D(pos[i],fight[i].ridge)<56.0 && Visible(i,j) && Safe(i,pos[i],pos[i],385.0))
        {
            if (!fight[i].heightHold) fight[i].heightHold=now+4.0;
            if (now<fight[i].heightHold)
            {
                Stop(i);
                Label(i,"guard-high");
                return true;
            }
        }
        if (D(pos[i],fight[i].ridge)<56.0 || !Safe(i,fight[i].ridge,fight[i].ridge,365.0))
        {
            fight[i].highUntil=0.0;
            return false;
        }
        if (sniper && Cond(i,TFCond_Zoomed))
        {
            if (fight[i].unzoomAt<now) { b[i].keys|=IN_ATTACK2; fight[i].unzoomAt=now+0.64; }
        }
        else if (sniper) b[i].keys&=~IN_ATTACK2;
        Move(i,fight[i].ridge,30.0);
        Label(i,sniper ? "sniper-high" : "heavy-high");
        return true;
    }
    if (fight[i].highCheck>now || OutOfTime()) return false;
    fight[i].highCheck=now+4.5;
    float rating[18],goal[3];
    int orderHigh[18],picks;
    bool known=nodes<=550 && ConnectedSet(i);
    int start=GetRandomInt(1,nodes);
    for (int k;k<nodes && k<280;k++)
    {
        if (k%16==0 && OutOfTime()) break;
        int n=1+(start-1+k)%nodes;
        float rise=centre[n][2]-pos[i][2],dist=D(pos[i],centre[n]),gap=D(centre[n],pos[j]);
        if (known && floodMark[n]!=floodID) continue;
        if (guard && (D(centre[n],home)>421.0 || dist>655.0 || rise>284.0)) continue;
        if (rise<50.0 || rise>520.0 || dist>1610.0 || !head[n] || gap<(sniper ? 770.0 : 390.0) ||
            (!sniper && gap>1260.0) || avoidNode[n]>now || (team[i]==2 && tfFlags[n]&0x8000) ||
            (team[i]==3 && tfFlags[n]&0x10000)) continue;
        float score=rise*1.65-dist*0.22-FloatAbs(gap-(sniper ? 1470.0 : 840.0))*0.27;
        int at=picks;
        while (at>0 && rating[at-1]<score)
        {
            if (at<sizeof(orderHigh)) { rating[at]=rating[at-1]; orderHigh[at]=orderHigh[at-1]; }
            at--;
        }
        if (at<sizeof(orderHigh))
        {
            rating[at]=score;
            orderHigh[at]=n;
            if (picks<sizeof(orderHigh)) picks++;
        }
    }
    bool found;
    for (int k;k<picks && !OutOfTime();k++)
    {
        int n=orderHigh[k];
        float p[3],v[3];
        if (!Floor(centre[n],p) || Clearance(p,p,4.0)<0.99 || !Safe(i,p,p,400.0)) continue;
        v=p;v[2]+=60.0;
        if (guard)
        {
            float above[3];
            above=home;
            above[2]+=77.0;
            if (!Sight(v,above)) continue;
        }
        if (!Sight(v,eye[j]) || !Plan(i,p,0,2480.0)) continue;
        found=true;
        goal=p;
        break;
    }
    if (!found)
    {
        if (OutOfTime() || plans>=cvBudget.IntValue) fight[i].highCheck=now+0.65;
        return false;
    }
    fight[i].ridge=goal;
    fight[i].highGuard=guard;
    fight[i].heightHold=0.0;
    fight[i].highUntil=now+Clamp(D(pos[i],goal)/167.0+1.2,2.0,9.3);
    fight[i].highCheck=fight[i].highUntil+5.0;
    if (guard) fight[i].highUntil+=4.0;
    return Ridge(i,j,sniper,guard,home);
}

bool Duel(int i,int j,float d,bool visible)
{
    if (!cvShield || !cvShield.BoolValue || !visible || mainBoss[i] || act[i].summon || invuln[j] ||
        FloatAbs(pos[j][2]-pos[i][2])>85.0) return false;
    int sword=GetPlayerWeaponSlot(i,2);
    if (!EquippedBy(i,sword)) return false;
    char name[40];
    GetEntityClassname(sword,name,sizeof(name));
    if (!StrEqual(name,"tf_weapon_sword")) return false;
    bool charging=Cond(i,TFCond_Charging);
    int shield=EntRefToEntIndex(fight[i].shield);
    bool full=Entity(shield) && Owner(shield,"m_hOwnerEntity")==i && HasEntProp(i,Prop_Send,"m_flChargeMeter") &&
        GetEntPropFloat(i,Prop_Send,"m_flChargeMeter")>=99.0;
    bool engage=full && d>259.0 && d<502.0 && now>=fight[i].shieldWait && hp[i]>100 && grounded[i] &&
        !primed[j] && !buster[j] && LineWalk(pos[i],pos[j]) && LiftOnLine(pos[i],pos[j])<0;
    if (!engage && !charging && d>215.0 && fight[i].slashBack<now) return false;
    ClearTrap(i);
    Want(i,sword);
    Aim(i,eye[j]);
    TrackFocus(i,j,Melee,sword);
    if (engage && gun[i]==sword && InView(i,eye[j],13.0) && FireReady(i,sword))
    {
        b[i].keys|=IN_ATTACK2;
        fight[i].shieldWait=now+2.0;
        fight[i].shieldRush++;
    }
    // A normal sword has a 72 HU trace, or 128 while charging. Keep the
    // victim in range during the swing delay before backing off.
    float distNext=d+Clamp((Along(speed[j],Yaw(pos[i],pos[j]))-Along(speed[i],Yaw(pos[i],pos[j])))*0.16,-34.0,34.0);
    float reach=charging ? 143.0 : 92.0;
    if (d<=reach+19.0 && distNext<=reach && gun[i]==sword && FireReady(i,sword) && InView(i,eye[j],18.0))
    {
        b[i].keys|=IN_ATTACK;
        if (fight[i].slashBack<=now)
        {
            fight[i].slashBack=now+0.67;
            fight[i].cuts++;
        }
    }
    if (!charging && fight[i].slashBack>now+0.47 && d>66.0)
    {
        if (d>89.0) Move(i,pos[j],77.0);
        else Stop(i);
        Label(i,"sword-strike");
    }
    else if (!charging && (fight[i].slashBack>now || d<77.0 || !FireReady(i,sword)))
    {
        Retreat(i,j,0.39*b[i].stride);
        Label(i,"sword-withdraw");
    }
    else
    {
        if (charging) Drive(i,Yaw(pos[i],pos[j]));
        else Move(i,pos[j],79.0);
        Label(i,engage || charging ? "shield-run" : "sword-reach");
    }
    return true;
}

// ---- Patrol, firing lanes and flanking -----------------------------------
float Vantage(float height,bool line,bool longRange,float distance,float toTarget)
{
    float elevation=Clamp(height,-165.0,270.0)*(longRange ? 2.0 : 1.24);
    return elevation+(line ? 240.0 : 0.0)-distance*0.17-FloatAbs(toTarget-(longRange ? 975.0 : 450.0))*0.29;
}
bool Roam(int i,int j)
{
    float best=-NEVER,spot[3];
    bool known=ConnectedSet(i);
    bool ranged=role[i]==TFClass_Sniper || role[i]==TFClass_Soldier || role[i]==TFClass_DemoMan;
    for (int k; k<68 && nodes; k++)
    {
        int n=GetRandomInt(1,nodes);
        if (known && floodMark[n]!=floodID) continue;
        float d=D(centre[n],pos[i]);
        if (d<212.0 || d>1620.0 || !head[n] || avoidNode[n]>now || Harm(centre[n])) continue;
        if ((team[i]==2 && tfFlags[n]&0x8000) || (team[i]==3 && tfFlags[n]&0x10000)) continue;
        float toTarget=D(centre[n],pos[j]);
        if (toTarget<275.0 || toTarget>MaxF(1150.0,D(pos[i],pos[j])+210.0)) continue;
        float p[3],view[3];
        float score=MinF(now-visited[n],35.0)*4.3+GetRandomFloat(0.0,125.0);
        score+=Vantage(centre[n][2]-pos[i][2],false,ranged,d,toTarget);
        if (ranged && (tfFlags[n]&0x00200000)) score+=225.0;
        if (score+240.0<=best || !Floor(centre[n],p,73.0) || Clearance(p,p,3.0)<0.99) continue;
        view=p;
        view[2]+=62.0;
        if (Sight(view,eye[j])) score+=240.0;
        for (int c=1; c<=MaxClients; c++)
            if (c!=i && alive[c] && team[c]==team[i] && (D(pos[c],p)<165.0 || (b[c].roamUntil>now && D(b[c].roamGoal,p)<175.0))) score-=145.0;
        if (score>best) { spot=p; best=score; }
    }
    if (best==-NEVER || !Plan(i,spot,0,2420.0))
    {
        bool found;
        for (int k; k<5; k++)
        {
            float p[3];
            Offset(pos[i],Yaw(pos[i],pos[j])+b[i].stride*(0.62+float(k)*0.43),330.0,p);
            if (Floor(p,spot) && LineWalk(pos[i],spot)) { found=true; break; }
        }
        if (!found) return false;
    }
    b[i].roamGoal=spot;
    b[i].highAt=spot[2]-pos[i][2];
    b[i].roamUntil=now+Clamp(D(pos[i],spot)/220.0+1.3,2.6,7.4);
    return true;
}
bool Patrol(int i,int j,bool visible,float d)
{
    if (invuln[i] || d<(visible ? 525.0 : 335.0) || cvRoam.FloatValue<=0.0)
    {
        b[i].roamUntil=0.0;
        return false;
    }
    if (b[i].roamUntil<=now && b[i].patrolAt<=now)
    {
        b[i].patrolAt=now+GetRandomFloat(3.9,7.3);
        if (GetRandomFloat(0.0,1.0)<cvRoam.FloatValue && Roam(i,j))
            b[i].patrolAt=MaxF(b[i].patrolAt,b[i].roamUntil+2.0);
    }
    if (b[i].roamUntil<=now) return false;
    if (D(pos[i],b[i].roamGoal)<72.0 || Harm(b[i].roamGoal))
    {
        b[i].roamUntil=0.0;
        return false;
    }
    Move(i,b[i].roamGoal,38.0);
    Label(i,b[i].highAt>58.0 ? "high-ground" : "flank");
    return true;
}
void Merc(int i, int j)
{
    Target(i,j);
    int explosive=BlastEscape(i);
    if (explosive && !invuln[i])
    {
        if (role[i]==TFClass_Engineer) CancelBuild(i,0.55);
        if (role[i]==TFClass_Medic) b[i].job=0;
        fight[i].blastUntil=now+0.25;
        Retreat(i,explosive);
        Label(i,"evade-buster");
        return;
    }
    if (role[i]==TFClass_Medic)
    {
        int primary=EnemyBoss(i,true);
        bool immediate=(minion[j] || robot[j]) && D(pos[i],pos[j])<350.0 && Visible(i,j);
        Medic(i,primary && !immediate ? primary : j);
        return;
    }
    float d=D(pos[i],pos[j]);
    bool visible=Visible(i,j);
    if (role[i]==TFClass_Engineer && Engineer(i,j,d,visible)) return;
    if (role[i]==TFClass_Pyro && fight[i].blastUntil>now && !invuln[i])
    {
        Attack(i,j,d,visible,false);
        b[i].keys&=~IN_ATTACK2;
        Retreat(i,j,0.22*b[i].stride);
        Label(i,"blast-back");
        return;
    }
    if (role[i]==TFClass_DemoMan && Duel(i,j,d,visible)) return;
    if (role[i]==TFClass_DemoMan && !fight[i].trackArc && hp[i]<maxHP[i]*0.34 && Restock(i,j,d,visible,true)) return;
    if (role[i]==TFClass_DemoMan && Traps(i,j,d,visible)) return;
    if (role[i]==TFClass_Soldier && SoldierMove(i,j,d,visible)) return;
    if (role[i]==TFClass_Heavy && AnchorHeavy(i,j,d,visible)) return;
    bool urgentSniper=role[i]==TFClass_Sniper && PressingSniper(i,d,visible);
    if (!urgentSniper && Restock(i,j,d,visible)) return;
    Kind kind=Attack(i,j,d,visible,false);
    if (!urgentSniper && (role[i]==TFClass_Sniper || role[i]==TFClass_Heavy) && Ridge(i,j,role[i]==TFClass_Sniper)) return;
    if (role[i]==TFClass_Pyro && kind==Flame && (b[i].keys&IN_ATTACK2) && !invuln[i])
    {
        fight[i].blastUntil=now+1.16;
        Retreat(i,j);
        Label(i,"blast-back");
        return;
    }
    if (urgentSniper && SniperTurn(i,j,d,visible,kind)) return;
    if (StrafeThreat(i,false)) return;
    float point[3];
    if (visible && invuln[j] && !invuln[i] && d<695.0)
    {
        Retreat(i,j);
        Label(i,"evade-uber");
        return;
    }
    if (role[i]==TFClass_Sniper && SniperTurn(i,j,d,visible,kind)) return;
    if (role[i]==TFClass_Heavy && (!cvAnchor || !cvAnchor.BoolValue) && !invuln[i] && d>420.0 && NearestDisp(i,point,g_CvarHeavyDispenserRange.FloatValue+730.0)
        && ((visible && kind!=Melee && d<1100.0 && (now-act[i].lastDamage<3.2 || !act[i].began)) || hp[i]<maxHP[i]*0.65))
    {
        float tether=112.0;
        if (D(pos[i],point)>tether) Move(i,point,85.0);
        else Stop(i);
        Label(i,"dispenser");
        return;
    }
    bool advantage=pos[i][2]-pos[j][2]>63.0 || (tac[i].lastBounce>0.0 && now-tac[i].lastBounce<1.85);
    if (visible && advantage && grounded[i] && d>285.0 && d<Reach(kind)*0.94 && !invuln[j]
        && kind!=None && kind!=Melee && kind!=Flame && !Harm(pos[i]))
    {
        b[i].roamUntil=0.0;
        b[i].patrolAt=now+1.45;
        b[i].jumpEnd=0.0;
        Stop(i);
        Label(i,"overwatch");
        return;
    }
    if (Push(i,j,d,visible,kind)) return;
    if (Patrol(i,j,visible,d))
    {
        AirPlay(i,d,b[i].highAt>55.0);
        return;
    }
    if (!visible)
    {
        Move(i,pos[j]);
        Label(i,"pursuit");
        AirPlay(i,d,pos[j][2]-pos[i][2]>55.0);
        return;
    }
    float stand=MinF(Reach(kind)*0.58,670.0);
    if (kind==Melee || kind==None) stand=0.0;
    if (kind==Flame) stand=192.0;
    if (kind==Rifle) stand=1900.0;
    if (kind==Rotary) stand=450.0;
    if (sense[i].equippedItem==45 && kind==Shot) stand=218.0;
    if (sense[i].equippedItem==40 && kind==Flame) stand=136.0;
    if (sense[i].equippedItem==228 && kind==Rocket) stand=533.0;
    if (sense[i].equippedItem==308 && kind==Grenade) stand=585.0;
    if (invuln[i]) stand=MinF(stand,180.0);
    if (d>stand+75.0 || stand==0.0)
    {
        Move(i,pos[j],stand*0.75);
        Label(i,"close");
    }
    else if (d<stand*0.64 && !invuln[i])
    {
        Retreat(i,j,b[i].stride*0.29);
        Label(i,"kite");
    }
    else if (kind==Rifle || kind==Rotary)
    {
        Stop(i);
        Label(i,"hold-firelane");
    }
    else
    {
        Offset(pos[i],Yaw(pos[i],pos[j])+b[i].stride*1.57,180.0,point);
        Steer(i,point);
        Label(i,"strafe");
    }
    if (role[i]==TFClass_Scout && grounded[i] && d<730.0 && now>b[i].lastStomp)
    {
        Jump(i);
        b[i].lastStomp=now+GetRandomFloat(1.1,2.2);
    }
    AirPlay(i,d,pos[j][2]-pos[i][2]>45.0);
}


bool OnBossTeam(int i)
{
    bool ours,opponent;
    for (int j=1;j<=MaxClients;j++)
    {
        if (!alive[j] || !mainBoss[j]) continue;
        if (team[j]==team[i]) ours=true;
        else opponent=true;
    }
    return ours && !opponent;
}
bool Summoned(int i)
{
    if (mainBoss[i] || !alive[i] || minionType[i]==2) return false;
    return minionType[i]==1 || OnBossTeam(i);
}
bool ControlledRole(int i)
{
    if (act[i].summon) return cvMinions.BoolValue && minionType[i]!=2;
    return mainBoss[i] ? g_CvarBossEnable.BoolValue : (g_CvarRedEnable.BoolValue && role[i]!=TFClass_Spy);
}
bool Push(int i,int j,float d,bool visible,Kind kind)
{
    if (!grounded[i] || invuln[i] || d<312.0 || cvRoam.FloatValue<=0.0) return false;
    if (visible && d<Reach(kind)*0.71 && now-act[i].lastDamage<2.35)
    {
        act[i].advanceUntil=0.0;
        return false;
    }
    if (act[i].advanceUntil<=now && now>=act[i].nextAdvance)
    {
        act[i].nextAdvance=now+GetRandomFloat(3.0,5.8);
        if ((visible && d<653.0) || (visible && d<Reach(kind)*0.86 && now-act[i].lastDamage<3.5)) return false;
        if (FiringLane(i,j,LANE_PUSH,act[i].advance))
            act[i].advanceUntil=now+Clamp(D(pos[i],act[i].advance)/220.0+0.8,1.45,5.0);
    }
    if (act[i].advanceUntil<=now) return false;
    if (D(pos[i],act[i].advance)<58.0 || Harm(act[i].advance))
    {
        act[i].advanceUntil=0.0;
        return false;
    }
    Move(i,act[i].advance,27.0);
    Label(i,"push-lane");
    return true;
}
int SummonTarget(int i)
{
    float best=-NEVER;
    int pick;
    for (int j=1;j<=MaxClients;j++)
    {
        if (!alive[j] || team[j]==team[i] || hidden[j] || minionType[j]==2) continue;
        float d=D(pos[i],pos[j]);
        float score=-d*0.83;
        if (Visible(i,j)) score+=515.0;
        if (role[j]==TFClass_Medic) score+=285.0;
        if (role[j]==TFClass_Engineer) score+=175.0;
        if (mainBoss[j]) score+=385.0;
        if (d<165.0) score+=1000.0;
        if (b[i].target==j) score+=120.0;
        if (invuln[j]) score-=1900.0;
        if (b[i].ignore==j && b[i].ignoreUntil>now) score-=1800.0;
        if (score>best) { best=score; pick=j; }
    }
    return pick;
}
void MinionTurn(int i)
{
    int j=SummonTarget(i);
    Target(i,j);
    if (!j) { b[i].controlled=false; return; }
    float d=D(pos[i],pos[j]);
    bool visible=Visible(i,j);
    if (visible && invuln[j] && d<475.0 && !invuln[i])
    {
        Aim(i,eye[j]);
        Retreat(i,j);
        Label(i,"minion-evade");
        return;
    }
    if (AssaultSentry(i,d)) return;
    if (!minionType[i] && d>560.0 && !invuln[i])
    {
        bool low;
        int left=GunSupply(i,low);
        if ((hp[i]<maxHP[i]*0.37 || (low && left<=1)) && Restock(i,j,d,visible)) return;
    }
    Kind kind=Attack(i,j,d,visible,true);
    if (StrafeThreat(i,false)) return;
    if (Push(i,j,d,visible,kind)) return;
    if (!visible || kind==Melee || kind==None || d>MinF(Reach(kind)*0.62,520.0))
    {
        Move(i,pos[j],kind==Melee ? 36.0 : 55.0);
        Label(i,"minion-hunt");
    }
    else
    {
        float p[3];
        Offset(pos[i],Yaw(pos[i],pos[j])+b[i].stride*1.33,158.0,p);
        Steer(i,p);
        Label(i,"minion-fire");
    }
    AirPlay(i,d,pos[j][2]-pos[i][2]>52.0);
}
bool PressingSniper(int i,float d,bool visible)
{
    return !invuln[i] && d<MinF(760.0,cvPerch.FloatValue*0.62) && (visible || d<390.0);
}
bool SniperTurn(int i,int j,float d,bool visible,Kind kind)
{
    float ideal=cvPerch.FloatValue;
    if (ideal<1.0 || invuln[i]) return false;
    if (PressingSniper(i,d,visible))
    {
        act[i].perchUntil=0.0;
        if (kind==Rifle && Cond(i,TFCond_Zoomed) && b[i].lastAlt<now)
        {
            b[i].keys|=IN_ATTACK2;
            b[i].lastAlt=now+0.65;
        }
        if (kind==Rifle && !Cond(i,TFCond_Zoomed)) b[i].keys&=~IN_ATTACK2;
        Retreat(i,j,0.33*b[i].stride);
        Label(i,"sniper-distance");
        return true;
    }
    if (kind!=Rifle && kind!=Bow && visible) return false;
    if (visible && d>=ideal*0.72 && (now-act[i].lastDamage<4.0 || act[i].began==0.0 || act[i].perchUntil<=now))
    {
        Stop(i);
        Label(i,"sniper-watch");
        return true;
    }
    if (act[i].perchNext<=now && act[i].perchUntil<=now)
    {
        act[i].perchNext=now+2.7;
        if (FiringLane(i,j,LANE_SNIPER,act[i].perch))
            act[i].perchUntil=now+Clamp(1.2+D(pos[i],act[i].perch)/185.0,2.0,7.2);
    }
    if (act[i].perchUntil>now && D(pos[i],act[i].perch)>53.0 && !Harm(act[i].perch))
    {
        if (kind==Rifle && !Cond(i,TFCond_Zoomed)) b[i].keys&=~IN_ATTACK2;
        Move(i,act[i].perch,29.0);
        Label(i,"sniper-perch");
        return true;
    }
    act[i].perchUntil=0.0;
    if (visible)
    {
        Stop(i);
        Label(i,"sniper-watch");
        return true;
    }
    return false;
}

// Soldier mobility. Use actual inputs only. A predicted arc is a veto for
// low ceilings and unsafe landings, not an instruction to move the player.
bool BootsOn(int i)
{
    if (!sense[i].wear) return false;
    int w=EntRefToEntIndex(sense[i].wear);
    return Entity(w) && Owner(w,"m_hOwnerEntity")==i && Prop(w,"m_iItemDefinitionIndex")==133;
}
bool RocketLane(int i,float angle,float distance,float goal[3])
{
    float p[3],q[3],last[3];
    Offset(pos[i],angle,distance,p);
    if (!Floor(p,goal,78.0) || LiftOnLine(pos[i],goal)>=0 || Harm(goal)) return false;
    for (int k;k<4;k++)
    {
        Offset(goal,angle+1.570796*float(k),k==0 ? 85.0 : 46.0,p);
        if (!Floor(p,q,52.0) || FloatAbs(q[2]-goal[2])>40.0 || Clearance(q,q,5.0)<0.99) return false;
    }
    last=pos[i];
    for (int k=1;k<=6;k++)
    {
        float t=float(k)/6.0;
        for (int a;a<3;a++) p[a]=pos[i][a]+(goal[a]-pos[i][a])*t;
        p[2]+=4.0*t*(1.0-t)*180.0;
        if (Clearance(last,p,6.0,82.0)<0.99 || Harm(p)) return false;
        last=p;
    }
    return true;
}
void EndRocket(int i,bool failed)
{
    if (failed) sense[i].canceled++;
    sense[i].jumpMode=sense[i].gardening=0;
    sense[i].jumpWait=now+(failed ? 1.85 : 4.5);
    b[i].jumpEnd=0.0;
    b[i].locked=b[i].seeking=0;
    nextPlan[i]=0.0;
}
bool LaunchRoom(int i,int j,bool attack,float d)
{
    if (!RoomAbove(pos[i],140.0) || Harm(pos[i]) || LiftOnLine(pos[i],pos[i])>=0) return false;
    float a=attack ? Yaw(pos[i],pos[j]) : Yaw(pos[j],pos[i]);
    for (int k;k<(attack ? 1 : 10);k++)
    {
        if (k>1 && OutOfTime()) break;
        float yaw=a+float(((k%5)+1)/2)*(k%2 ? -0.56 : 0.56),goal[3];
        float forwardDist=attack ? Clamp(d+38.0,395.0,610.0) : (k>=5 ? 305.0 : 413.0);
        if (!RocketLane(i,yaw,forwardDist,goal)) continue;
        if (!attack && D(goal,pos[j])<d+151.0) continue;
        if (!attack && !Safe(i,goal,goal,175.0)) continue;
        sense[i].goal=goal;
        sense[i].runYaw=yaw;
        return true;
    }
    return false;
}
bool CanRocket(int i,int w)
{
    if (!EquippedBy(i,w) || Magazine(w,Rocket)<1 || WeaponKind(w,0)!=Rocket) return false;
    int def=Prop(w,"m_iItemDefinitionIndex",-1);
    return def==18 || def==127 || def==237 || def==205 || def==228 || def==414 || def==658 || def==513;
}
bool SoldierMove(int i,int j,float d,bool visible)
{
    if (!cvJumpSoldier || cvJumpSoldier.IntValue<1 || mainBoss[i] || act[i].summon || minion[i])
    {
        if (sense[i].jumpMode) EndRocket(i,true);
        return false;
    }
    if (!sense[i].jumpMode)
    {
        trek[i].rjReason=1;
        if (!grounded[i] || !visible || inFlight[i] || invuln[i] || sense[i].jumpWait>now ||
            FloatAbs(pos[i][2]-pos[j][2])>158.0 || d>625.0 || d<82.0 || Cond(i,TFCond_Dazed)) return false;
        trek[i].rjReason=2;
        if (hp[i]<(BootsOn(i) ? 65 : 105)) return false;
        int rocket=GetPlayerWeaponSlot(i,0),shovel=GetPlayerWeaponSlot(i,2);
        trek[i].rjReason=3;
        if (!CanRocket(i,rocket)) { if (Entity(rocket) && Magazine(rocket,Rocket)==0) b[i].keys|=IN_RELOAD; return false; }
        bool attack=d>410.0 && cvJumpSoldier.IntValue>=2 && !invuln[j] && hp[i]>=150 && BootsOn(i) &&
            EquippedBy(i,shovel) && Prop(shovel,"m_iItemDefinitionIndex")==MARKET_GARDENER_DEF &&
            FloatAbs(pos[i][2]-pos[j][2])<=60.0 && D2(speed[j],NULL_VECTOR)<=322.0;
        bool closingFast=Along(speed[j],Yaw(pos[j],pos[i]))>135.0;
        if (!attack && d>410.0 && (!cvExplore || !cvExplore.BoolValue ||
            (d>506.0 && !closingFast && !mainBoss[j]))) return false;
        trek[i].rjTried++;
        sense[i].jumpWait=now+0.29;
        if (!LaunchRoom(i,j,attack,d))
        {
            if (!attack || !LaunchRoom(i,j,false,d))
            {
                trek[i].rjDenied++;
                trek[i].rjReason=4;
                return false;
            }
            attack=false;
        }
        trek[i].rjReason=5;
        sense[i].launcher=EntIndexToEntRef(rocket);
        sense[i].spade=attack ? EntIndexToEntRef(shovel) : 0;
        sense[i].jumpMode=1;
        sense[i].gardening=attack ? j : 0;
        sense[i].jumpUntil=now+1.32;
        sense[i].airborne=0;
        b[i].jumpEnd=b[i].roamUntil=act[i].escapeUntil=act[i].stepAway=0.0;
        if (b[i].supply) ReleaseSupply(i,false);
    }
    int w=EntRefToEntIndex(sense[i].launcher);
    if (!Entity(w) || now>sense[i].jumpUntil || inFlight[i] || Harm(pos[i]))
    {
        EndRocket(i,sense[i].jumpMode!=3);
        return false;
    }
    if (sense[i].jumpMode==1)
    {
        float floorPoint[3],ground[3];
        Offset(pos[i],sense[i].runYaw,-34.0,floorPoint);
        if (!grounded[i] || !CanRocket(i,w) || !Floor(floorPoint,ground,48.0) || FloatAbs(ground[2]-pos[i][2])>19.0 ||
            D2(pos[i],sense[i].goal)<153.0 || (!sense[i].gardening && D(sense[i].goal,pos[j])<d+62.0) ||
            (sense[i].gardening && (j!=sense[i].gardening || !visible || d<245.0 || invuln[j] ||
             D2(pos[j],sense[i].goal)>220.0 || !BootsOn(i))))
        {
            EndRocket(i,true);
            return false;
        }
        Want(i,w);
        Aim(i,ground);
        Drive(i,sense[i].runYaw,0.39);
        Label(i,"rj-aim");
        return true;
    }
    if (sense[i].jumpMode==2)
    {
        if (!grounded[i] && (Cond(i,TFCond_BlastJumping) ||
            (speed[i][2]>235.0 && Magazine(w,Rocket)<sense[i].ammoBefore)))
        {
            trek[i].rjReason=7;
            sense[i].jumpOK++;
            sense[i].jumpMode=3;
            sense[i].jumpUntil=now+2.0;
        }
        else
        {
            Want(i,w);
            Drive(i,sense[i].runYaw);
            Label(i,"rj-launch");
            return true;
        }
    }
    if (grounded[i])
    {
        EndRocket(i,false);
        return false;
    }
    int spade=EntRefToEntIndex(sense[i].spade);
    if (sense[i].gardening && (j!=sense[i].gardening || !visible || invuln[j] || !EquippedBy(i,spade) ||
        Prop(spade,"m_iItemDefinitionIndex")!=MARKET_GARDENER_DEF || D2(pos[j],sense[i].goal)>280.0))
        sense[i].gardening=0;
    if (sense[i].gardening)
    {
        Want(i,spade);
        Aim(i,eye[j]);
        TrackFocus(i,j,Melee,spade);
        if (gun[i]==spade && d<=117.0 && Cond(i,TFCond_BlastJumping) && speed[i][2]<105.0 && !sense[i].airborne)
            b[i].keys|=IN_ATTACK;
        Label(i,"rj-garden");
    }
    else
    {
        if (visible && d>300.0) Attack(i,j,d,true,false);
        Label(i,"rj-escape");
    }
    if (D2(pos[i],sense[i].goal)>45.0) Drive(i,Yaw(pos[i],sense[i].goal));
    else Stop(i);
    return true;
}
bool AttackReady(int e,const char[] key,float t)
{
    return !HasEntProp(e,Prop_Send,key) || GetEntPropFloat(e,Prop_Send,key)<=t;
}
void SoldierInput(int i,float t,int &mask,const float view[3])
{
    if (b[i].boss || act[i].summon || role[i]!=TFClass_Soldier || cvJumpSoldier.IntValue==0 || t>sense[i].jumpUntil)
    {
        mask&=~(IN_ATTACK|IN_JUMP|IN_DUCK);
        return;
    }
    if (sense[i].jumpMode==3)
    {
        if (sense[i].gardening && (mask&IN_ATTACK))
        {
            int spade=EntRefToEntIndex(sense[i].spade);
            if (sense[i].airborne || (GetEntityFlags(i)&FL_ONGROUND) || !Cond(i,TFCond_BlastJumping) ||
                !Entity(spade) || GetEntPropEnt(i,Prop_Send,"m_hActiveWeapon")!=spade ||
                !AttackReady(spade,"m_flNextPrimaryAttack",t) || !AttackReady(i,"m_flNextAttack",t)) mask&=~IN_ATTACK;
            else { sense[i].airborne=1; sense[i].swings++; }
        }
        return;
    }
    mask&=~(IN_ATTACK|IN_ATTACK2|IN_JUMP|IN_RELOAD|IN_DUCK);
    if (sense[i].jumpMode==2)
    {
        if (t-sense[i].jumpAt<0.145) mask|=IN_DUCK;
        return;
    }
    if (view[0]<50.0 || AngleError(view[1],b[i].look[1])>6.0 || AngleError(view[0],b[i].look[0])>5.0 ||
        !(GetEntityFlags(i)&FL_ONGROUND) || !b[i].walk || D2(b[i].move,NULL_VECTOR)<20.0 ||
        Cosine(Yaw(NULL_VECTOR,b[i].move)-sense[i].runYaw)<0.92) return;
    int w=EntRefToEntIndex(sense[i].launcher);
    if (!CanRocket(i,w) || GetEntPropEnt(i,Prop_Send,"m_hActiveWeapon")!=w ||
        !AttackReady(w,"m_flNextPrimaryAttack",t) || !AttackReady(i,"m_flNextAttack",t) ||
        GetClientHealth(i)<(BootsOn(i) ? 65 : 105)) return;
    float p[3],q[3],feet[3];
    GetClientAbsOrigin(i,feet);
    Offset(feet,sense[i].runYaw,-34.0,p);
    if (!Floor(p,q,42.0) || FloatAbs(q[2]-feet[2])>19.0 || D(feet,pos[i])>70.0 || Harm(sense[i].goal)) return;
    trek[i].rjReason=6;
    sense[i].jumpAt=t;
    sense[i].jumpUntil=t+0.48;
    sense[i].ammoBefore=Magazine(w,Rocket);
    sense[i].jumpMode=2;
    sense[i].jumps++;
    mask|=IN_ATTACK|IN_JUMP|IN_DUCK;
}

// Favor the raised walkway when close to its approach. Coordinates only
// align this one narrow run. The risers and headroom are checked live.
bool MineStairs(int i)
{
    if (!mineMap || !grounded[i] || sense[i].jumpMode || cap[i].charging || b[i].defend>now || Harm(pos[i])) return false;
    float x=pos[i][0],y=pos[i][1],z=pos[i][2];
    if (x<1170.0 || x>1262.0 || y>73.0 || y< -414.0 || z<55.0 || z>=350.0 || trek[i].stairRest>now) return false;
    if (!trek[i].stairWatch || z>trek[i].stairRise+19.0)
    {
        trek[i].stairWatch=now;
        trek[i].stairRise=z;
    }
    if (now-trek[i].stairWatch>2.8)
    {
        trek[i].stairWatch=0.0;
        trek[i].stairRest=now+4.5;
        trek[i].trip=-1;
        nextPlan[i]=0.0;
        return false;
    }
    if (role[i]==TFClass_Engineer && !mainBoss[i] && (shop[i].source || b[i].buildUntil>now)) return false;
    int j=b[i].target;
    if (j && alive[j] && D(pos[i],pos[j])<345.0 && Visible(i,j)) return false;
    if (mainBoss[i] && j && alive[j] && pos[j][2]<z-22.0) return false;
    if (!mainBoss[i] && role[i]==TFClass_Medic && b[i].job && y> -115.0) return false;
    float dx=1216.0-x;
    if (FloatAbs(dx)>5.0)
    {
        Drive(i,dx>0.0 ? 0.0 : 3.141593,Clamp(FloatAbs(dx)*0.013,0.044,0.48));
        Label(i,"align-stairs");
    }
    else if (!Tread(i,-1.5707963))
    {
        CentreLane(i,-1.5707963,dx,0.54);
        Label(i,"climb-stairs");
    }
    FaceRoute(i);
    return true;
}
// A single short survey, not an endless search. Use multiple frames so a
// late place in the frame budget does not permanently rule out high ground.
bool SurveyNest(int i,int j,float d,bool visible)
{
    if (!cvHigh.BoolValue || b[i].buildUntil>now || fight[i].builds>=2 || !grounded[i] ||
        tac[i].noHigh>now || b[i].defend>now || (visible && d<510.0) || Harm(pos[i])) return false;
    if (mineMap && MineSurvey(i,j)) return true;
    if (!trek[i].seekUntil)
    {
        trek[i].seekUntil=now+6.7;
        trek[i].seekRetry=now;
        trek[i].scout=pos[i];
    }
    if (now>=trek[i].seekUntil || pos[i][2]-trek[i].spawn[2]>135.0) return false;
    if (now>=trek[i].seekRetry)
    {
        float box[3];
        int ref;
        bool station;
        bool hasAmmo=ClosestPack(i,GET_METAL,box,1720.0,ref,station,false);
        if (SiteHeight(i,j,box,hasAmmo))
        {
            job6[i].project=job6[i].local=0;
            tac[i].topSite=true;
            b[i].siteStarted=now;
            b[i].buildUntil=now+15.0;
            b[i].rotations=b[i].opens=b[i].mode=0;
            b[i].buildType=2;
            b[i].opened=b[i].settle=0.0;
            trek[i].seekUntil=now;
            return false;
        }
        trek[i].seekRetry=now+0.55;
    }
    if (D2(pos[i],trek[i].spawn)>520.0 && D2(pos[i],trek[i].scout)<92.0) return false;
    if (D2(pos[i],trek[i].scout)<73.0 || b[i].blocked>now || Harm(trek[i].scout))
    {
        float best=-NEVER,probe[3],candidate[3];
        int side=(i+rotation)%2 ? 1 : -1;
        for (int k;k<12;k++)
        {
            if (k>3 && OutOfTime()) break;
            float a=Yaw(pos[i],pos[j])+float(side)*(float(k/2)*0.53+0.26)*(k%2 ? -1.0 : 1.0);
            Offset(pos[i],a,k%3 ? 363.0 : 251.0,probe);
            if (!Floor(probe,candidate,90.0) || BuildForbidden(candidate) || !Safe(i,pos[i],candidate,390.0) ||
                LiftOnLine(pos[i],candidate)>=0 || (!LineWalk(pos[i],candidate) && !SlopePath(pos[i],candidate,true))) continue;
            float score=D2(candidate,trek[i].spawn)+2.5*(candidate[2]-pos[i][2])+GetRandomFloat(0.0,98.0);
            if (hadNest[i] && D(candidate,lastNest[i])<420.0) score-=345.0;
            if (score>best) { best=score; trek[i].scout=candidate; }
        }
        if (best==-NEVER)
        {
            // A newly discovered graph may still have only the spawn node.
            if (now+4.9<trek[i].seekUntil && OutOfTime()) { Stop(i); Label(i,"survey-wait"); return true; }
            return false;
        }
    }
    Move(i,trek[i].scout,30.0);
    Label(i,"survey-nest");
    return true;
}
// The two outer turns bypass the low wall and the breakable building.
// Approaches only. No object is ever built by coordinate or through walls.
bool MineSurvey(int i,int j)
{
    if (trek[i].trip<0 || trek[i].spawn[0]>0.0 || now-trek[i].first>17.0) return false;
    static const float way[][3]={
        {705.0,480.0,64.0},{720.0,126.0,64.0},{1216.0,91.0,64.0},{1216.0,46.0,64.0}};
    if (!trek[i].trip)
    {
        if ((rotation+i)%3==0 || pos[i][0]>390.0 || pos[i][2]>120.0)
        {
            trek[i].trip=-1;
            return false;
        }
        trek[i].trip=1;
        trek[i].stuckSince=now;
        trek[i].lastMove=pos[i];
    }
    if (pos[i][2]>340.0 || now-trek[i].stuckSince>3.1 || (D(pos[i],pos[j])<680.0 && Visible(i,j)))
    {
        trek[i].trip=-1;
        return false;
    }
    if (D(pos[i],trek[i].lastMove)>75.0)
    {
        trek[i].stuckSince=now;
        trek[i].lastMove=pos[i];
    }
    int k=trek[i].trip-1;
    if (k<3 && D2(pos[i],way[k])<(k==2 ? 26.0 : 57.0)) { trek[i].trip++; k++; }
    if (Harm(way[k]) || !Safe(i,pos[i],way[k],365.0))
    {
        trek[i].trip=-1;
        return false;
    }
    Move(i,way[k],12.0);
    Label(i,"access-high");
    return true;
}

// Return the first legal preview direction, beginning with the lane
// towards the threat. Engine validation in Place remains authoritative.
bool FloorPitch(int i,int j,const float feet[3],float &yaw)
{
    if (BuildForbidden(feet) || Harm(feet) || !Safe(i,feet,feet,345.0)) return false;
    float start=Yaw(feet,pos[j])+float(mind[i].localPlans%4)*1.57;
    for (int k;k<10;k++)
    {
        float angle=start+float((k+1)/2)*(k%2 ? 0.6283185 : -0.6283185);
        float q[3],landing[3],view[3];
        Offset(feet,angle,75.0,q);
        if (!Floor(q,landing,31.0) || FloatAbs(landing[2]-feet[2])>16.0 ||
            AvoidSite(i,landing,2) || (job6[i].rejectUntil>now && D(landing,job6[i].rejectedAt)<60.0) ||
            Clearance(feet,landing,6.0,72.0)<0.98 || !Safe(i,landing,landing,300.0)) continue;
        view=landing;
        view[2]+=34.0;
        if (!Sight(eye[i],view)) continue;
        yaw=angle;
        return true;
    }
    return false;
}
bool PitchHere(int i,int j,bool high)
{
    float a;
    if (!FloorPitch(i,j,pos[i],a)) return false;
    ClearWorkshopRoute(i);
    b[i].placeYaw=a;
    b[i].buildGoal=pos[i];
    tac[i].topSite=high;
    if (high) { tac[i].highGoal=pos[i];mind[i].surveys++; }
    b[i].buildUntil=now+5.6;
    b[i].siteStarted=now;
    b[i].buildType=2;
    b[i].rotations=b[i].opens=b[i].mode=0;
    b[i].opened=b[i].settle=0.0;
    job6[i].project=0;
    job6[i].local=1;
    mind[i].localPlans++;
    return true;
}
bool SpreadNests(int i,const float goal[3],float radius)
{
    for (int k=1;k<=MaxClients;k++)
    {
        if (i==k || !alive[k] || role[k]!=TFClass_Engineer || team[k]!=team[i] || mainBoss[k]) continue;
        if (b[k].buildUntil>now && b[k].buildType==2 && D(b[k].buildGoal,goal)<radius) return false;
        if (mind[k].relocate>now && D(mind[k].perch,goal)<radius) return false;
        float p[3];
        if (shop[k].source && ObjPos(shop[k].source,p) && D(p,goal)<radius) return false;
    }
    return true;
}
// Prominence above a nearby approach matters even when the spawn itself
// is higher. Only use this after reaching a supported surface.
bool OnOverlook(int i)
{
    if (D2(pos[i],trek[i].spawn)<340.0 || !SpreadNests(i,pos[i],265.0)) return false;
    if (pos[i][2]-trek[i].spawn[2]>85.0) return true;
    float q[3],p[3],view[3];
    for (int k;k<8;k++)
    {
        Offset(pos[i],float(k)*0.7853982,231.0,q);
        if (Floor(q,p,327.0) && pos[i][2]-p[2]>72.0)
        {
            view=p;view[2]+=55.0;
            if (Sight(eye[i],view)) return true;
        }
    }
    return false;
}
// Fallback is a short, walkable relocation rather than another expedition
// towards an unreachable ammo box. Keep the direction until arrival.
bool NewPitch(int i,int j)
{
    if (mind[i].relocate>now && D(pos[i],mind[i].perch)>39.0 &&
        Safe(i,pos[i],mind[i].perch,330.0) && LineWalk(pos[i],mind[i].perch))
    {
        ReadyTool(i);
        Move(i,mind[i].perch,24.0);
        Label(i,"change-plot");
        return true;
    }
    mind[i].relocate=0.0;
    bool rejectedHere=mind[i].localPlans>0 && BadPlot(i,pos[i]) && job6[i].rejectUntil>now;
    if (!rejectedHere && PitchHere(i,j,false)) return false;
    float best=-NEVER;
    for (int k;k<12;k++)
    {
        if (k>=4 && OutOfTime()) break;
        float p[3],q[3],dir=float(k)*2.399963+float(mind[i].shifts)*1.4;
        Offset(pos[i],dir,k%2 ? 176.0 : 292.0,p);
        if (!Floor(p,q,52.0) || AvoidSite(i,q,2) || LiftOnLine(pos[i],q)>=0 ||
            !Safe(i,pos[i],q,330.0) || !LineWalk(pos[i],q)) continue;
        float value=D2(q,trek[i].spawn)*0.35+2.7*(q[2]-pos[i][2]);
        if (BadPlot(i,q)) value-=320.0;
        if (!SpreadNests(i,q,235.0)) value-=550.0;
        if (value>best) { best=value;mind[i].perch=q; }
    }
    if (best==-NEVER)
    {
        if (rejectedHere) PitchHere(i,j,false);
        return false;
    }
    mind[i].shifts++;
    mind[i].relocate=now+1.9;
    ClearWorkshopRoute(i);
    ReadyTool(i);
    Move(i,mind[i].perch,22.0);
    Label(i,"change-plot");
    return true;
}
bool LaunchWorkshop(int i,int j,float d,bool visible)
{
    if (!grounded[i] || b[i].buildUntil>0.0) return false;
    if (!mind[i].started) mind[i].started=now;
    float elapsed=now-mind[i].started;
    if (mind[i].relocate>now) return NewPitch(i,j);
    bool repeat=hadNest[i] && D(pos[i],lastNest[i])<265.0;
    if (cvHigh.BoolValue && !mind[i].localPlans && !repeat && OnOverlook(i) && PitchHere(i,j,true)) return false;
    bool balcony=creviceMap && pos[i][1]>1791.0 && pos[i][1]<1920.0 && pos[i][0]<-255.0 &&
        pos[i][0]>-546.0 && FloatAbs(pos[i][2]-96.0)<17.0;
    bool shared=balcony && !SpreadNests(i,pos[i],285.0);
    if (balcony && !mind[i].shifts && (shared || repeat))
    {
        mind[i].shifts++;
        if (RockDrop(i,-1.5707963)) return WalkTurn(i);
    }
    if (balcony && cvHigh.BoolValue && !mind[i].localPlans && !shared && PitchHere(i,j,true)) return false;
    if (elapsed<8.0 && fight[i].builds<2 && !mind[i].localPlans)
    {
        if (SurveyNest(i,j,d,visible)) return true;
        if (b[i].buildUntil>now) { mind[i].surveys++;return false; }
    }
    return NewPitch(i,j);
}

// A base is defined by an allied dispenser, a sentry under construction,
// or an engineer before the first build. Prefer one stable reference.
int TeamBase(int i,float destination[3],int &owner)
{
    float best=NEVER;
    int ref;
    owner=0;
    for (int k;k<dispensers+sentries;k++)
    {
        int r=k<dispensers ? disp[k] : sentry[k-dispensers],e=EntRefToEntIndex(r);
        float p[3];
        if (!ObjPos(r,p,team[i]) || Prop(e,"m_bHasSapper") || Prop(e,"m_bDisabled") || Harm(p)) continue;
        float d=D(pos[i],p);
        if (d>MaxF(2400.0,g_CvarHeavyDispenserRange.FloatValue+1050.0)) continue;
        float score=d+FloatAbs(pos[i][2]-p[2])*0.7+(k>=dispensers ? 425.0 : 0.0);
        if (r==sense[i].station) score-=165.0;
        if (Prop(e,"m_bBuilding")) score+=125.0;
        if (score>=best) continue;
        best=score;
        ref=r;
        destination=p;
        int c=Owner(e,"m_hBuilder");
        owner=(c>0 && c<=MaxClients && alive[c] && team[c]==team[i]) ? c : 0;
    }
    if (!ref)
    {
        for (int c=1;c<=MaxClients;c++)
        {
            if (!alive[c] || team[c]!=team[i] || role[c]!=TFClass_Engineer || mainBoss[c] || minion[c]) continue;
            float dist=D(pos[i],pos[c]);
            if (dist>2150.0 || dist>=best) continue;
            best=dist;
            owner=c;
            destination=pos[c];
        }
    }
    return ref;
}
bool AnchorHeavy(int i,int j,float d,bool visible)
{
    if (!cvAnchor || !cvAnchor.BoolValue || invuln[i] || sense[i].formationRetry>now) return false;
    int eng;
    float home[3];
    int ref=TeamBase(i,home,eng);
    if (!ref && !eng) return false;
    int e=ref ? EntRefToEntIndex(ref) : -1;
    bool dispenser=Operational(e) && Prop(e,"m_iObjectType",-1)==0;
    float gap=D(pos[i],home);
    if (gap>300.0 && (hp[i]<maxHP[i]*0.34 || !Safe(i,home,home,300.0))) return false;
    if (!dispenser && hp[i]<maxHP[i]*0.39) return false;
    int primary=GetPlayerWeaponSlot(i,0);
    if (!dispenser && Entity(primary) && WeaponKind(primary,0)==Rotary && Reserve(i,primary,0)<18) return false;
    if (sense[i].station!=ref || sense[i].anchor!=eng || !sense[i].stationAt || gap<sense[i].stationBest-55.0 || gap<(dispenser ? 78.0 : (ref ? 152.0 : 230.0)))
    {
        sense[i].stationAt=now;
        sense[i].stationBest=gap;
        sense[i].supportBy=0.0;
    }
    sense[i].station=ref;
    sense[i].anchor=eng;
    if (now-sense[i].stationAt>4.5 && gap>(dispenser ? 79.0 : (ref ? 152.0 : 230.0)))
    {
        sense[i].formationRetry=now+2.7;
        sense[i].stationAt=0.0;
        sense[i].supportBy=0.0;
        return false;
    }
    sense[i].supportUntil=now+0.33;
    act[i].escapeUntil=act[i].stepAway=b[i].roamUntil=0.0;
    if (b[i].supply) ReleaseSupply(i,false);
    Kind kind=Attack(i,j,d,visible,false);
    if (kind==Rotary && visible && d<1120.0 && gap<120.0 && gun[i]==GetPlayerWeaponSlot(i,0))
        b[i].keys|=IN_ATTACK2;
    if (visible && d<310.0)
    {
        Retreat(i,j,0.53*b[i].stride);
        Label(i,"guard-kite");
        return true;
    }
    if (ref && d>585.0 && Ridge(i,j,false,true,home))
    {
        sense[i].stationAt=now;
        // Allow the Heavy to run while climbing instead of holding spin.
        if (D(pos[i],fight[i].ridge)>56.0) b[i].keys&=~(IN_ATTACK|IN_ATTACK2);
        return true;
    }
    float limit=dispenser ? 75.0 : (ref ? 148.0 : 225.0);
    if (gap<=limit && FloatAbs(home[2]-pos[i][2])<45.0) Stop(i);
    else if (ref)
    {
        if (sense[i].supportBy<now || Harm(sense[i].supportGoal) || D(sense[i].supportGoal,home)>165.0)
        {
            float best=-NEVER,angle=Yaw(home,pos[i]);
            sense[i].supportBy=0.0;
            for (int k;k<10;k++)
            {
                float p[3],q[3],v[3];
                Offset(home,angle+0.62832*float(k),dispenser ? 64.0 : 116.0,p);
                if (!Floor(p,q,48.0) || FloatAbs(q[2]-home[2])>29.0 || Clearance(q,q,4.0)<0.99 ||
                    LiftOnLine(q,q)>=0 || !Safe(i,q,q,246.0)) continue;
                v=q; v[2]+=62.0;
                float score=-D(pos[i],q)+(Sight(v,eye[j]) ? 75.0 : 0.0);
                if (eng && D(pos[eng],q)<76.0) score-=155.0;
                if (score>best) { best=score; sense[i].supportGoal=q; sense[i].supportBy=now+1.65; }
            }
        }
        if (sense[i].supportBy>now) Move(i,sense[i].supportGoal,7.0);
        else if (gap<138.0) Stop(i);
        else Move(i,home,110.0);
    }
    else Move(i,home,175.0);
    Label(i,dispenser ? "guard-dispenser" : "guard-engineer");
    return true;
}
bool BaseThreat(int i,int j)
{
    if (!cvAnchor || !cvAnchor.BoolValue) return false;
    float home[3];
    int eng;
    int ref=TeamBase(i,home,eng);
    if ((!ref && !eng) || D(pos[i],home)>680.0 || D(pos[i],pos[j])>915.0) return false;
    float at[3];
    at=pos[j];
    for (int axis;axis<2;axis++) at[axis]+=Clamp(speed[j][axis]*0.42,-210.0,210.0);
    if (eng && D(pos[eng],home)<505.0 && SegmentDist(pos[eng],pos[j],at)<266.0 && Visible(j,eng)) return true;
    for (int k;k<sentries;k++)
    {
        float p[3];
        if (!ObjPos(sentry[k],p,team[i]) || D(p,home)>480.0) continue;
        int e=EntRefToEntIndex(sentry[k]);
        float r=Prop(e,"m_iHealth")<95 || !Operational(e) ? 383.0 : 282.0;
        p[2]+=38.0;
        if (SegmentDist(p,pos[j],at)<r && Sight(eye[j],p,e)) return true;
    }
    return false;
}
void MedCover(int i,int j)
{
    // Stay on the safe side of the formation, and leave a second way out.
    if (sense[i].medicFallBack<=now)
    {
        sense[i].withdrawals++;
        sense[i].medicFallBack=now+1.1;
        float best=-NEVER;
        sense[i].supportBy=0.0;
        for (int k;k<11;k++)
        {
            float a=Yaw(pos[j],pos[i])+float((k+1)/2)*(k%2 ? 0.42 : -0.42),p[3],q[3],v[3];
            Offset(pos[i],a,248.0,p);
            if (LiftOnLine(pos[i],p)>=0 || !Floor(p,q,57.0) || !LineWalk(pos[i],q)) continue;
            if (SegmentDist(pos[j],pos[i],q)<D(pos[i],pos[j])-18.0) continue;
            v=q;v[2]+=61.0;
            float score=D(q,pos[j])+(Sight(eye[j],v) ? 0.0 : 158.0);
            if (score>best) { best=score; sense[i].supportBy=now+1.1; sense[i].supportGoal=q; }
        }
    }
    if (sense[i].supportBy>now && D(pos[i],sense[i].supportGoal)>35.0 &&
        D(sense[i].supportGoal,pos[j])>D(pos[i],pos[j]) && LineWalk(pos[i],sense[i].supportGoal))
        Drive(i,Yaw(pos[i],sense[i].supportGoal));
    else Retreat(i,j,0.38*b[i].stride);
    Label(i,"medic-escape");
}

// ---- Decision scheduler and user commands --------------------------------
public void OnGameFrame()
{
    if (configured && pending>served && running && ready && g_CvarEnable.BoolValue)
    {
        now=GetGameTime();
        RunBatch(GetEngineTime());
    }
    else if (configured && mapLive && ready && running && pending && g_CvarEnable.BoolValue &&
        !fileNodes && cvLearn.BoolValue && cvExplore.BoolValue && GetGameTime()>=nextGrowth &&
        nodes<MAX_GROWTH)
    {
        // Do not starve discovery on 12-bot rounds that spend every
        // decision slice on combat. Limit the spare-frame work separately.
        now=GetGameTime();
        nextGrowth=now+0.066;
        float start=GetEngineTime();
        deadline=start+MinF(0.00078,cvFrame.FloatValue*0.001);
        traceBase=nTraces;
        sliceExpired=false;
        SampleAtlas();
        if (!OutOfTime()) Grow();
        deadline=0.0;
        maxSlice=MaxF(maxSlice,(GetEngineTime()-start)*1000.0);
    }
}
public Action Think(Handle timer)
{
    if (!configured || !mapLive || timer!=clock) return Plugin_Continue;
    if (served<pending) { frame=order[served]-1; deferred+=pending-served; }
    served=pending=0;
    now=GetGameTime();
    if (now>=checkOrder) { CheckAPI(); checkOrder=now+5.0; }
    if (now>=nextGuard)
    {
        SyncSpawnGuard(true);
        nextGuard=now+0.7;
    }
    RoundState round=GameRules_GetRoundState();
    bool wasRunning=running;
    running=ready && g_CvarEnable.BoolValue && (round==RoundState_RoundRunning || round==RoundState_Stalemate)
        && FF2R_GetGamemodeType()==2;
    if (!running)
    {
        if (wasRunning) { CancelOrders(); Journal("round-end"); }
        return Plugin_Continue;
    }
    float startTime=GetEngineTime();
    nTraces=plans=expanded=traceBase=0;
    deadline=startTime+cvFrame.FloatValue*0.001;
    sliceExpired=false;
    Snapshot();
    if (!allBoss)
    {
        bool activeSummons;
        for (int c=1;c<=MaxClients;c++)
            if (alive[c] && minionType[c]==1) { activeSummons=true; break; }
        if (!activeSummons) { if (wasRunning) CancelOrders(); running=false; deadline=0.0; return Plugin_Continue; }
    }
    if (RoundLimit()) { deadline=0.0; return Plugin_Continue; }
    if (now>=nextEntities) MapSites();
    Geometry();
    walkLimit=cvDrop.FloatValue;
    if (!wasRunning || now>=heartbeat)
    {
        Journal(wasRunning ? "active" : "round-start");
        heartbeat=now+20.0;
    }
    int total;
    for (int k; k<MaxClients; k++)
    {
        int i=1+(frame+k)%MaxClients;
        if (!alive[i]) { b[i].controlled=false; continue; }
        Observe(i);
        act[i].summon=Summoned(i);
        // Some clone abilities put an ordinary player on the boss team
        // with FF2R priority 0. Expose that enemy to the mercenaries too.
        if (act[i].summon) minion[i]=true;
        if (!IsFakeClient(i) || IsClientSourceTV(i) || IsClientReplay(i) || !ControlledRole(i))
        {
            b[i].controlled=false;
            continue;
        }
        ticket[i]=lifeId[i];
        order[total++]=i;
    }
    frame=total ? order[0]%MaxClients : (frame+1)%MaxClients;
    activeCount=pending=total;
    cycleMs=0.0;
    if (OutOfTime() && total>0)
    {
        cycleMs=(GetEngineTime()-startTime)*1000.0;
        maxSlice=MaxF(maxSlice,cycleMs);
        deadline=0.0;
    }
    else RunBatch(startTime);
    return Plugin_Continue;
}
void RunBatch(float startTime)
{
    deadline=startTime+cvFrame.FloatValue*0.001;
    sliceExpired=false;
    traceBase=nTraces;
    slices++;
    int first=served;
    while (served<pending)
    {
        // Heavy 12-bot rounds used to do three expensive searches back to back.
        if (served>first && (served-first>=(pending>=8 ? 2 : 3) || nTraces-traceBase>=172 || OutOfTime())) break;
        int i=order[served++];
        if (!LiveOrder(i)) { b[i].controlled=false; invalidated++; continue; }
        gun[i]=GetEntPropEnt(i,Prop_Send,"m_hActiveWeapon");
        GetClientAbsOrigin(i,pos[i]);
        GetClientEyePosition(i,eye[i]);
        GetEntPropVector(i,Prop_Data,"m_vecAbsVelocity",speed[i]);
        grounded[i]=(GetEntityFlags(i)&FL_ONGROUND)!=0;
        if (guardBoss[i]) Restore(i);
        if (role[i]==TFClass_Medic && !mainBoss[i] && !act[i].summon) EquipMedic(i);
        if (!LiveOrder(i)) { invalidated++; continue; }
        EquipSet(i);
        if (!LiveOrder(i)) { invalidated++; continue; }
        if (mainBoss[i] && Entity(gun[i]))
        {
            int current=EntIndexToEntRef(gun[i]);
            int bullets=Magazine(gun[i],WeaponKind(gun[i],-1));
            if (job6[i].tracked==current && bullets>=0 && job6[i].previous>bullets && !ShieldMeter(i,gun[i]))
            {
                job6[i].fired+=job6[i].previous-bullets;
                job6[i].lastShot=now;
            }
            job6[i].tracked=current;
            job6[i].previous=bullets;
        }
        WatchStock(i);
        Progress(i);
        act[i].focus=0;
        act[i].checkAim=0.0;
        b[i].controlled=false;
        b[i].walk=b[i].aim=false;
        b[i].move=NULL_VECTOR;
        b[i].keys=b[i].weapon=b[i].locked=0;
        b[i].state[0]=0;
        b[i].team=team[i];
        b[i].boss=mainBoss[i];
        if (GetEntityMoveType(i)!=MOVETYPE_WALK || Cond(i,TFCond_Taunting)) continue;
        if (grounded[i]) { b[i].airAt=now; b[i].airPress=0; }
        if (b[i].changeSide<now)
        {
            b[i].stride=-b[i].stride;
            b[i].changeSide=now+GetRandomFloat(0.46,1.25);
        }
        b[i].valid=now+MaxF(0.31,g_CvarTick.FloatValue*2.4);
        b[i].controlled=true;
        bool special=false;
        if (sense[i].jumpMode && (role[i]!=TFClass_Soldier || now>sense[i].jumpUntil || mainBoss[i] || act[i].summon))
            EndRocket(i,true);
        if (cvExplore.BoolValue)
        {
            if (!trek[i].first)
            {
                trek[i].first=now;
                trek[i].spawn=pos[i];
            }
            if (mainBoss[i] && now>=cap[i].refresh)
            {
                BossData currentBoss=FF2R_GetBossData(i);
                if (currentBoss) Analyse(i,currentBoss);
            }
            if (!grounded[i]) LiftAir(i);
            special=DoorDuty(i) || StairGuide(i) || DeskPass(i) || ExitPit(i) || SpawnRoute(i) || MineStairs(i);
        }
        bool exiting=special || (!mind[i].by && !sense[i].jumpMode && (act[i].escapeUntil>now || act[i].stepAway>now) && BreakLoop(i));
        if (!exiting && act[i].summon) MinionTurn(i);
        else if (!exiting && mainBoss[i])
        {
            BossData boss=FF2R_GetBossData(i);
            if (boss) BossTurn(i,boss);
            else b[i].controlled=false;
        }
        else if (!exiting)
        {
            int j=EnemyBoss(i);
            if (j) Merc(i,j);
            else b[i].controlled=false;
        }
        if (b[i].controlled && LiveOrder(i))
        {
            if (!special && cvExplore.BoolValue && !sense[i].jumpMode && grounded[i] && b[i].walk &&
                b[i].blocked>now && !shop[i].wrenchAim && b[i].buildUntil<=now && !(b[i].keys&IN_ATTACK) &&
                trek[i].stairBy<=now && fight[i].blastUntil<=now && !exiting)
            {
                // An intact wall may hide every enemy. Probe in the blocked
                // direction even if the bot has no target yet.
                if (trek[i].probeUntil>now) special=Breach(i,trek[i].probeYaw,119.0);
                else if (b[i].target && alive[b[i].target] && !Visible(i,b[i].target))
                    special=Breach(i,Yaw(pos[i],pos[b[i].target]),119.0);
            }
            if (special || trek[i].stairBy>now) continue;
            if (cvExplore.BoolValue && CourseChange(i)) exiting=true;
            else if (!exiting && !sense[i].jumpMode) exiting=BreakLoop(i);
            if (sense[i].jumpMode==1 || sense[i].jumpMode==2)
            {
                // Do not let unrelated edge or flank logic cancel a tested
                // launch sequence. Real hazards and ledges still take priority.
                if (Harm(pos[i])) { EndRocket(i,true); Brake(i); }
                continue;
            }
            if (!exiting && fight[i].clearBy<=now && fight[i].blastUntil<=now && !RouteRecovery(i)) ResolveEdge(i);
            if (role[i]==TFClass_Engineer) BypassLift(i);
            FinishRun(i);
            Brake(i);
            if (cvExplore.BoolValue) AirCourse(i);
        }
        if (g_CvarDebug.BoolValue && b[i].controlled && b[i].nextDebug<now)
        {
            LogMessage("[Brain] #%d %N %s target=%d job=%d route=%d keys=%d stuck=%d",i,i,b[i].state,b[i].target,b[i].job,remain[i],b[i].keys,b[i].failures);
            b[i].nextDebug=now+4.0;
        }
    }
    if (cvLearn.BoolValue && served==pending && pending && nTraces<650 && !OutOfTime() && now>=nextGrowth)
    {
        if (cvExplore.BoolValue) SampleAtlas();
        if (!OutOfTime()) Grow();
        nextGrowth=now+0.075;
    }
    float ms=(GetEngineTime()-startTime)*1000.0;
    maxSlice=MaxF(maxSlice,ms);
    cycleMs+=ms;
    deadline=0.0;
    completed=served;
    if (served<pending) return;
    lastPlans=plans;
    lastExpanded=expanded;
    lastTraces=nTraces;
    lastMs=cycleMs;
    peakMs=MaxF(lastMs,peakMs);
}

void Project(float yaw, float x, float y, float &ahead, float &right)
{
    ahead=Cosine(yaw)*x+Sine(yaw)*y;
    right=Sine(yaw)*x-Cosine(yaw)*y;
}
public Action OnPlayerRunCmd(int i, int &buttons, int &impulse, float vel[3], float angles[3],
    int &weapon, int &subtype, int &cmdnum, int &tickcount, int &seed, int mouse[2])
{
    if (!running || !ready || !b[i].controlled || !g_CvarEnable.BoolValue || !IsClientInGame(i) || !IsFakeClient(i)
        || !IsPlayerAlive(i) || b[i].team!=GetClientTeam(i) || (act[i].summon ? !cvMinions.BoolValue : (b[i].boss ? !g_CvarBossEnable.BoolValue : !g_CvarRedEnable.BoolValue)))
        return Plugin_Continue;
    float t=GetGameTime();
    if (b[i].valid<t || GetEntityMoveType(i)!=MOVETYPE_WALK) return Plugin_Continue;
    int mask=b[i].keys;
    if (b[i].aim) angles=b[i].look;
    if (b[i].jumpEnd>t) mask|=IN_JUMP;
    if (mind[i].desk && mind[i].phase>=2 && t<mind[i].expires && cvExplore.BoolValue)
    {
        float current[3],velocity[3];
        GetClientAbsOrigin(i,current);
        GetEntPropVector(i,Prop_Data,"m_vecAbsVelocity",velocity);
        BookSteer(i,current,velocity,mask);
    }
    if (b[i].walk && grounded[i] && b[i].checkLedge<=t && !inFlight[i] && (!b[i].boss || !cap[i].charging))
        CheckLedge(i,t,mask);
    bool customView=b[i].boss && cap[i].charging && t<cap[i].until;
    if (customView)
    {
        ReleaseInput(i,t,mask,angles);
        if (cap[i].charging && t<cap[i].release && b[i].aim)
        {
            int noFire;
            TurnView(i,t,noFire,angles);
        }
        else pilot[i].lastTurn=0.0;
    }
    if (b[i].boss) RuleInput(i,t,mask,angles);
    if (!customView && (mask&IN_ATTACK) && shop[i].wrenchAim) TrackWrench(i,t,angles);
    if (!customView) ViewCommand(i,t,mask,angles);
    if (!customView) AlignEyes(i,t,mask,angles);
    if (sense[i].jumpMode) SoldierInput(i,t,mask,angles);
    if (trek[i].frag && (mask&IN_ATTACK) && StrEqual(b[i].state,"breach") &&
        ObstacleHP(EntRefToEntIndex(trek[i].frag))<1) mask&=~IN_ATTACK;
    buttons&=~(IN_ATTACK|IN_ATTACK2|IN_ATTACK3|IN_RELOAD|IN_JUMP|IN_DUCK);
    weapon=0;
    if (b[i].weapon)
    {
        int desired=EntRefToEntIndex(b[i].weapon);
        if (EquippedBy(i,desired))
        {
            if (GetEntPropEnt(i,Prop_Send,"m_hActiveWeapon")!=desired)
            {
                if (!HasEntProp(desired,Prop_Send,"m_iBuildState")) weapon=desired;
                subtype=0;
                mask&=~IN_ATTACK;
            }
        }
        else mask&=~IN_ATTACK;
    }
    if (!b[i].boss && !act[i].summon && role[i]==TFClass_Pyro && (mask&IN_ATTACK2) &&
        act[i].focusKind==view_as<int>(Flame) && fight[i].blastUntil>t)
    {
        if (pilot[i].turnLeft>17.0 || act[i].focus<1) mask&=~IN_ATTACK2;
        else
        {
            fight[i].blasts++;
            fight[i].blastUntil=t+1.16;
            b[i].keys&=~IN_ATTACK2;
        }
    }
    if (fight[i].trackArc && !StrEqual(b[i].state,"sticky-detonate") && !StrEqual(b[i].state,"sticky-charge")) ClearTrap(i);
    if (fight[i].trackArc) TrapInput(i,t,mask);
    buttons|=mask;
    if (b[i].walk)
    {
        Project(DegToRad(angles[1]),b[i].move[0],b[i].move[1],vel[0],vel[1]);
        vel[2]=0.0;
        buttons&=~(IN_FORWARD|IN_BACK|IN_MOVELEFT|IN_MOVERIGHT|IN_SPEED|IN_WALK);
        if (vel[0]>5.0) buttons|=IN_FORWARD;
        else if (vel[0]<-5.0) buttons|=IN_BACK;
        if (vel[1]>5.0) buttons|=IN_MOVERIGHT;
        else if (vel[1]<-5.0) buttons|=IN_MOVELEFT;
    }
    cmdCount[i]++;
    if (mask&IN_ATTACK) fired[i]++;
    return Plugin_Changed;
}
public Action Status(int i, int args)
{
    CheckAPI();
    ReplyToCommand(i,"[Brain %s] API=%d mode=%d round=%d active=%d enabled=%d defaultFirst=%d",PLUGIN_VERSION,ready,ready ? FF2R_GetGamemodeType() : -1,GameRules_GetRoundState(),running,g_CvarEnable.BoolValue,defaultFirst);
    ReplyToCommand(i,"[Brain] %s nodes=%d edges=%d pads=%d links=%d danger=%d rules=%d last traces=%d plans=%d expanded=%d",navState,nodes,edges,nPads,padsLearned,harms,rules,lastTraces,lastPlans,lastExpanded);
    ReplyToCommand(i,"[Brain] decision ms last=%.2f peak=%.2f (since map load) no-build=%d",lastMs,peakMs,noBuild);
    ReplyToCommand(i,"[Brain] slicePeak=%.2fms budgetHits=%d hurtVolumes=%d/%d moving=%d learnedSpots=%d teleporters=%d",maxSlice,overBudget,harms,hazardCount,sweeps,scarCount,teleporters);
    ReplyToCommand(i,"[Tactics] turn=%.0f reaction=%.2f support=%d sets=%d bootsAPI=%d rj=%d markerFilters=%d",
        cvTurn.FloatValue,cvReaction.FloatValue,cvAnchor.BoolValue,cvProfiles.BoolValue,attachBoots,cvJumpSoldier.IntValue,markerFilters);
    int robots,exploders,live;
    for (int c=1;c<=MaxClients;c++)
    {
        if (!alive[c]) continue;
        if (robot[c]) robots++;
        if (buster[c]) exploders++;
        if (primed[c]) live++;
    }
    ReplyToCommand(i,"[Squad] medicsHuman=%d medicsAssigned=%d cap=%d robots=%d busters=%d primed=%d view=%d tactics=%d",
        medicHumans,medicBots,cvMedics.IntValue,robots,exploders,live,cvEye.BoolValue,cvTactics.BoolValue);
    ReplyToCommand(i,"[Zones] func_nobuild=%d respawn=%d",noBuild-spawnZones,spawnZones);
    ReplyToCommand(i,"[Brain] sentries=%d dispensers=%d markers=%d ammo=%d kits=%d",sentries,dispensers,revives,boxes,kits);
    ReplyToCommand(i,"[Roles] roster=%d corrections=%d minions=%d tf2items=%d crossbow=%d loop=%.1f",
        cvRoster.IntValue,rosterChanges,cvMinions.BoolValue,itemAPI,cvCrossbow.BoolValue,cvLoopTime.FloatValue);
    if (ready)
    {
        for (int c=1; c<=MaxClients; c++)
        {
            if (!IsClientInGame(c)) continue;
            BossData boss=FF2R_GetBossData(c);
            if (!boss || FF2R_GetClientMinion(c)!=0) continue;
            AbilityData m=boss.GetAbility("special_mobility");
            ReplyToCommand(i,"[Boss] #%d %N bot=%d target=%d %s RAGE=%.1f/%.1f used=%d AMS=%d menu=%d casts=%d dan=%d",
                c,c,IsFakeClient(c),b[c].target,b[c].state,boss.GetCharge(0),boss.RageMin,rageCount[c],cap[c].ams,cap[c].menu,castCount[c],cap[c].charges);
            if (IsFakeClient(c)) ReplyToCommand(i,"[Brain] radius=%.0f anchor=%d down=%d shield=%d wall=%d jump=%d rules=%d",cap[c].radius,cap[c].anchor,cap[c].down,cap[c].demo,cap[c].wall,cap[c].jumps,enabledRules[c]);
            if (m) ReplyToCommand(i,"[Mobility] options=%d key=%d charge=%.2f cd=%d delayfor=%.2f time=%.2f attempts=%d",
                m.GetInt("options",1),m.GetInt("button",11),m.GetFloat("charge",1.5),m.GetBool("incooldown",true),m.GetFloat("delayfor"),GetGameTime(),mobCount[c]);
        }
    }
    return Plugin_Handled;
}
public Action BotList(int i, int args)
{
    for (int j=1; j<=MaxClients; j++)
    {
        if (!IsClientInGame(j) || !IsFakeClient(j) || !IsPlayerAlive(j)) continue;
        ReplyToCommand(i,"#%d %N control=%d %s target=%d job=%d weapon=%d move=%d path=%d failures=%d cmds=%d attackTicks=%d",
            j,j,running && b[j].controlled,b[j].state,b[j].target,b[j].job,gun[j],b[j].walk,remain[j],b[j].failures,cmdCount[j],fired[j]);
    }
    return Plugin_Handled;
}
public Action Scan(int i, int args)
{
    if (!configured) return Plugin_Handled;
    CancelOrders();
    now=GetGameTime();
    MapSites();
    LoadGraph();
    ReadRules();
    return Status(i,args);
}


// ---- Live diagnostics (server console / admins) ---------------------------
void Record(const char[] fmt,any ...)
{
    char text[156];
    VFormat(text,sizeof(text),fmt,2);
    FormatEx(diagLog[diagSeq%24],sizeof(diagLog[]),"%.2f %s",GetGameTime(),text);
    if (g_CvarDebug.BoolValue) LogMessage("[Brain] %s",diagLog[diagSeq%24]);
    diagSeq++;
}
public void ChangedSide(Event event,const char[] name,bool silent)
{
    int uid=event.GetInt("userid"), i=GetClientOfUserId(uid);
    if (i && IsClientInGame(i) && IsFakeClient(i))
    {
        lifeId[i]++;
        b[i].controlled=alive[i]=false;
        Record("team uid=%d %d->%d auto=%d disconnect=%d",uid,event.GetInt("oldteam"),event.GetInt("team"),event.GetBool("autoteam"),event.GetBool("disconnect"));
    }
}
public void Departed(Event event,const char[] name,bool silent)
{
    int uid=event.GetInt("userid"),i=GetClientOfUserId(uid);
    char reason[88];
    event.GetString("reason",reason,sizeof(reason));
    if (i && IsClientConnected(i) && IsFakeClient(i)) Record("bot-left uid=%d reason=%s",uid,reason);
    else if (StrContains(reason,"timed out",false)>=0)
    {
        Record("timeout uid=%d last=%.2f slicePeak=%.2f",uid,lastMs,maxSlice);
        Journal("timeout");
    }
}
public void Built(Event event,const char[] name,bool silent)
{
    nextEntities=0.0;
    int i=GetClientOfUserId(event.GetInt("userid"));
    if (!i || !IsClientInGame(i) || !IsFakeClient(i)) return;
    if (event.GetInt("object")==2)
    {
        GetClientAbsOrigin(i,shop[i].stand);
        shop[i].savedAt=GetGameTime();
        shop[i].progressRef=0;
    }
    if (event.GetInt("object")==2)
    {
        lastNest[i]=shop[i].stand;
        hadNest[i]=true;
    }
    b[i].placed++;
    job6[i].project=job6[i].local=0;
    job6[i].defer=job6[i].rejectUntil=0.0;
    job6[i].rejected=0;
    act[i].workGrace=GetGameTime()+1.25;
    act[i].planSince=0.0;
    tac[i].topSite=false;
    tac[i].nextMetal=0.0;
    b[i].buildUntil=b[i].opened=b[i].settle=0.0;
    b[i].locked=b[i].weapon=0;
    b[i].keys&=~IN_ATTACK;
    b[i].tryBuild=GetGameTime()+0.6;
    Record("built uid=%d type=%d ent=%d",event.GetInt("userid"),event.GetInt("object"),event.GetInt("index"));
}
public void Upgraded(Event event,const char[] name,bool silent)
{
    int i=GetClientOfUserId(event.GetInt("userid"));
    if (i && IsClientInGame(i) && IsFakeClient(i) && event.GetInt("object")==2)
        shop[i].wrenchHits++;
    if (i && IsClientInGame(i) && IsFakeClient(i))
        Record("upgrade uid=%d ent=%d type=%d",event.GetInt("userid"),event.GetInt("index"),event.GetInt("object"));
}
public Action Diagnostics(int i,int args)
{
    static const char vars[][]={"tf_bot_quota_mode","tf_bot_quota","tf_bot_auto_vacate","tf_bot_join_after_player",
        "mp_autoteambalance","mp_teams_unbalance_limit","tf_arena_use_queue","tf_bot_keep_class_after_death",
        "tf_bot_reevaluate_class_in_spawnroom","tf_bot_melee_only","tf_bot_force_class","ff2_aggressive_noswap",
        "mp_stalemate_meleeonly","tf_bot_fire_weapon_allowed","revivemarkers_version","revivemarkers_disable","revivemarkers_no_markers_without_medic",
        "revivemarkers_admin_only","revivemarkers_drop_for_one_team","revivemarkers_max_revives","revivemarkers_decay_time"};
    char val[64];
    for (int z; z<sizeof(vars); z++)
    {
        ConVar cv=FindConVar(vars[z]);
        if (!cv) continue;
        cv.GetString(val,sizeof(val));
        ReplyToCommand(i,"[CVar] %s=%s",vars[z],val);
    }
    int humans,bots,red,blue;
    for (int j=1; j<=MaxClients; j++)
    {
        if (!IsClientInGame(j) || IsClientSourceTV(j) || IsClientReplay(j) || GetClientTeam(j)<2) continue;
        if (GetClientTeam(j)==2) red++; else blue++;
        if (!IsFakeClient(j)) { humans++; continue; }
        bots++;
        int w=GetEntPropEnt(j,Prop_Send,"m_hActiveWeapon");
        char cls[54]="none";
        if (Entity(w)) GetEntityClassname(w,cls,sizeof(cls));
        ReplyToCommand(i,"[Bot] uid=%d %N alive=%d team=%d %s gun=%s(%d) want=%d suppressed=%d fireProgress=%d",
            GetClientUserId(j),j,IsPlayerAlive(j),GetClientTeam(j),b[j].state,cls,w,b[j].weapon ? EntRefToEntIndex(b[j].weapon) : -1,b[j].switches,b[j].shots);
        if (!IsPlayerAlive(j)) continue;
        ReplyToCommand(i," [Role] class=%d assigned=%d boss=%d summon=%d ffMinion=%d control=%d",
            TF2_GetPlayerClass(j),roster[j],mainBoss[j],act[j].summon,minionType[j],running && b[j].controlled);
        ReplyToCommand(i," [Watch] target=%d focus=%d yawPitchError=%.0f corrected=%d loops=%d detours=%d travel=%.0f net=%.0f lastDamage=%.1f",
            b[j].target,act[j].focus,act[j].deviation,act[j].corrections,act[j].stalls,act[j].recoveries,act[j].travelled,
            act[j].began ? D(pos[j],act[j].home) : 0.0,act[j].lastDamage ? now-act[j].lastDamage : -1.0);
        ReplyToCommand(i," [Facing] drift32=%d blocked=%d lostStalls=%d shelfDrops=%d roofVeto=%d addLocks=%d",
            fight[j].facingFix,fight[j].wrongSide,fight[j].noContact,fight[j].shelfDrops,fight[j].roofStops,fight[j].intercepts);
        if (role[j]==TFClass_DemoMan || role[j]==TFClass_Pyro)
            ReplyToCommand(i," [Combat] arc=%d rejected=%d release=%d tracked=%d detCmd=%d shield=%d rush=%d swing=%d blastCmd=%d",
                fight[j].arcSolve,fight[j].arcStop,fight[j].stickyIssued,fight[j].stickySeen,fight[j].stickyBoom,
                fight[j].shield ? EntRefToEntIndex(fight[j].shield) : -1,fight[j].shieldRush,fight[j].cuts,fight[j].blasts);
        if (role[j]==TFClass_Medic)
            ReplyToCommand(i," [Revival] claims=%d beamGainSamples=%d",fight[j].rescues,fight[j].rescueSuccess);
        if (role[j]==TFClass_Engineer)
            ReplyToCommand(i," [Base] heightChecks=%d plotsClosed=%d pivots=%d retreatLeft=%.1f",
                fight[j].heightChecks,fight[j].builds,fight[j].pivots,MaxF(0.0,fight[j].brokenUntil-now));
        ReplyToCommand(i," [Sense] held=%d searches=%d confirmed=%d jam=%d rush=%.1f bypass=%d markers=%d",
            sense[j].heldShots,sense[j].searches,sense[j].confirmed,sense[j].misfires,MaxF(0.0,sense[j].forcedRush-now),
            sense[j].exits,sense[j].markerMoves);
        if (!mainBoss[j] && !act[j].summon)
        {
            ReplyToCommand(i," [Kit] profile=%d changed=%d skipped=%d item=%d guard=%d station=%d retreats=%d",
                sense[j].profile,sense[j].equips,sense[j].skipped,sense[j].equippedItem,sense[j].anchor,
                sense[j].station ? EntRefToEntIndex(sense[j].station) : -1,sense[j].withdrawals);
            if (role[j]==TFClass_Soldier)
                ReplyToCommand(i," [RJ] boots=%d state=%d attempts=%d launched=%d swings=%d aborted=%d",
                    BootsOn(j),sense[j].jumpMode,sense[j].jumps,sense[j].jumpOK,sense[j].swings,sense[j].canceled);
        }
        ReplyToCommand(i," [Motion] rampSteps=%d rampProbes=%d turnLeft=%.1f held=%d",pilot[j].slopes,pilot[j].slopeBrakes,pilot[j].turnLeft,pilot[j].delayed);
        ReplyToCommand(i," HP=%d/%d clip=%d reserve1=%d reserve2=%d metal=%d supply=%d edgeStops=%d probesStopped=%d",
            GetClientHealth(j),maxHP[j],Entity(w) ? Prop(w,"m_iClip1",-1) : -1,Ammo(j,1),Ammo(j,2),Ammo(j,3),b[j].supplyType,b[j].edgeStops,b[j].pulseStops);
        if (!mainBoss[j] && !act[j].summon && role[j]==TFClass_Engineer) ReplyToCommand(i," build=%d/%d state=%d requests=%d placed=%d angle=%d siteLeft=%.1f",
            b[j].buildType,b[j].mode,b[j].lastBuildState,b[j].attempts,b[j].placed,b[j].rotations,MaxF(0.0,b[j].buildUntil-now));
        if (!mainBoss[j] && !act[j].summon && role[j]==TFClass_Medic) ReplyToCommand(i," markersChecked=%d jobs=%d beamSamples=%d linked=%d markerHP=%d",
            b[j].resChecks,b[j].resAttempts,b[j].beamTicks,Entity(w) ? Owner(w,"m_hHealingTarget") : -1,b[j].markerHP);
        ReplyToCommand(i," ledgeHits=%d detours=%d vaults=%d",tac[j].bounces,tac[j].reroutes,tac[j].vaults);
        float dest[3];
        bool hasGoal=b[j].supply && ObjPos(b[j].supply,dest);
        ReplyToCommand(i," [Supply] kitTrips=%d hpGain=%d ammoTrips=%d ammoGain=%d tried=%d ref=%d dist=%.0f why=%d unavailable=%d side=%d",
            job6[j].medTrips,job6[j].healGain,job6[j].gunTrips,job6[j].ammoGain,job6[j].seeks,
            hasGoal ? EntRefToEntIndex(b[j].supply) : -1,hasGoal ? D(pos[j],dest) : -1.0,job6[j].lastReason,job6[j].noItem,job6[j].routeNode);
        int enemy=b[j].target;
        if (enemy>0 && enemy<=MaxClients && alive[enemy])
            ReplyToCommand(i," [Floors] xy=%.0f dz=%.0f sight=%d shortSteps=%d",D2(pos[j],pos[enemy]),pos[enemy][2]-pos[j][2],Visible(j,enemy),job6[j].lateral);
        if (mainBoss[j])
        {
            ReplyToCommand(i," [Gear] active=%d shield=%d skipped=%d usable=%d spent=%d sinceShot=%.1f slots=%d/%d/%d lastCast=%d",
                Entity(w) ? Prop(w,"m_iItemDefinitionIndex",-1) : -1,ShieldMeter(j,w),job6[j].skips,GunLeft(j),job6[j].fired,
                job6[j].lastShot ? now-job6[j].lastShot : -1.0,job6[j].backup,job6[j].dodge,job6[j].disarm,job6[j].lastCast);
            ReplyToCommand(i," [Climb] attempts=%d nearWall=%d peak=%.0f reached=%d",job6[j].climbs,job6[j].rebounds,job6[j].climbPeak,job6[j].climbsOK);
            ReplyToCommand(i," [Run] charging=%d lane=%d speed=%.0f min=%.0f releases=%d takeoffs=%d aborted=%d",
                cap[j].charging,tac[j].runway,tac[j].launchSpeed,cvRun.FloatValue,tac[j].releases,tac[j].takeoffs,tac[j].missed);
        }
        else if (!act[j].summon && role[j]==TFClass_Engineer)
        {
            int tower=OwnBuilding(j,true),station=OwnBuilding(j,false);
            ReplyToCommand(i," [Nest] high=%d rise=%.0f sentry=%d level=%d invested=%d disp=%d stock=%d exit=%d entrance=%d",
                tac[j].topSite,tac[j].topSite ? tac[j].highGoal[2]-pos[j][2] : 0.0,tower,
                tower>0 ? Prop(tower,"m_iUpgradeLevel") : 0,tower>0 ? Prop(tower,"m_iUpgradeMetal") : 0,
                station,station>0 ? Prop(station,"m_iAmmoMetal",-1) : -1,OwnedPad(j,1),OwnedPad(j,0));
            float towerAt[3],dispAt[3];
            if (tower>0) GetEntPropVector(tower,Prop_Send,"m_vecOrigin",towerAt);
            if (station>0) GetEntPropVector(station,Prop_Send,"m_vecOrigin",dispAt);
            ReplyToCommand(i," [Return] botZ=%.0f towerDist=%.0f towerDZ=%.0f dispDist=%.0f service=%d lastSwing=%.1f stuck=%d detours=%d changes=%d",
                pos[j][2],tower>0 ? D(pos[j],towerAt) : -1.0,tower>0 ? towerAt[2]-pos[j][2] : 0.0,station>0 ? D(pos[j],dispAt) : -1.0,
                b[j].service ? EntRefToEntIndex(b[j].service) : -1,shop[j].lastService ? now-shop[j].lastService : -1.0,shop[j].stuck,shop[j].alternate,shop[j].progressCount);
            ReplyToCommand(i," [Workshop] drops=%d landed=%d abort=%d padAvoid=%d evasions=%d invalid=%d packGain=%d dispGain=%d upgrades=%d",
                shop[j].drops,shop[j].landings,shop[j].cancelled,shop[j].padSkips,shop[j].evasions,shop[j].invalid,
                shop[j].collected,shop[j].provided,shop[j].wrenchHits);
            ReplyToCommand(i," [Support] around=%d outward=%d noExit=%d gainEvents=%d lastSource=%d sentryDelta=%d",
                pilot[j].around,pilot[j].overlap,pilot[j].deadEnds,pilot[j].gainEvents,pilot[j].supplyEntity,pilot[j].deposits);
            ReplyToCommand(i," [Tower] shells=%d rockets=%d fillSamples=%d investedSamples=%d toolTimeouts=%d",
                TowerShells(tower),TowerRockets(tower),job6[j].fills,job6[j].resupplies,job6[j].noService);
            ReplyToCommand(i," [Site] close=%d rejected=%d remaining=%.1f distance=%.0f retryIn=%.1f",
                job6[j].quick,job6[j].deniedTotal,b[j].buildUntil>now ? MaxF(0.0,job6[j].deadline-now) : 0.0,
                b[j].buildUntil>now ? D(pos[j],b[j].buildGoal) : -1.0,MaxF(job6[j].defer-now,0.0));
            int ref=b[j].supply;
            float p[3];
            ReplyToCommand(i," [Metal] boxTrips=%d destination=%d distance=%.0f failedRoutes=%d approaches=%d nestTime=%.1f",
                act[j].boxTrips,ref ? EntRefToEntIndex(ref) : -1,ref && ObjPos(ref,p) ? D(pos[j],p) : -1.0,act[j].supplyFailures,
                act[j].approaches,act[j].nestSince ? now-act[j].nestSince : 0.0);
            ReplyToCommand(i," [Work] goalMetal=%d trips=%d gained=%d toolSamples=%d changes=%d retries=%d",
                tac[j].metalGoal,tac[j].metalTrips,tac[j].metalGained,tac[j].wrenchTicks,tac[j].wrenchProgress,tac[j].wrenchMiss);
        }
        else if (!act[j].summon && role[j]==TFClass_Medic)
        {
            int primary=GetPlayerWeaponSlot(j,0);
            ReplyToCommand(i," [Bolt] primary=%d equipAttempts=%d target=%d requests=%d healEvents=%d rescueReplans=%d",
                Entity(primary) ? Prop(primary,"m_iItemDefinitionIndex",-1) : -1,act[j].weaponChanges,
                act[j].boltTarget,act[j].boltShots,act[j].boltHeals,act[j].standChanges);
            static const char why[][]={"engaged","none","unsafe","owner-or-team","busy-or-retry","settling","range","no-safe-route","no-medigun","no-progress"};
            ReplyToCommand(i," [Rescue] reason=%s connections=%d range=%.0f danger=%.0f",why[tac[j].rescueBlock],tac[j].rescues,
                g_CvarMedicReviveRange.FloatValue,g_CvarMedicDanger.FloatValue);
        }
    }
    ReplyToCommand(i,"[Map] spawnGuard=%d writes=%d suicides=%d markersSeen=%d gone=%d hpIncreases=%d lastAge=%.1f",
        cvSpawnGuard.BoolValue,guardWrites,suicideEvents,markerSeen,markerGone,markerProgress,markerAge);
    ReplyToCommand(i,"[Brain] humans=%d bots=%d RED=%d BLU=%d markers=%d tele=%d moving=%d scars=%d slicePeak=%.2fms budgetHits=%d",
        humans,bots,red,blue,revives,teleporters,sweeps,scarCount,maxSlice,overBudget);
    for (int k; k<revives && k<12; k++)
    {
        int e=EntRefToEntIndex(markers[k]);
        if (Entity(e)) ReplyToCommand(i,"[Marker] ent=%d owner=%d team=%d hp=%d/%d",e,Owner(e,"m_hOwner"),Prop(e,"m_iTeamNum"),Prop(e,"m_iHealth"),Prop(e,"m_iMaxHealth"));
    }
    for (int k=(diagSeq>24 ? diagSeq-24 : 0); k<diagSeq; k++) ReplyToCommand(i,"[History] %s",diagLog[k%24]);
    return Plugin_Handled;
}
