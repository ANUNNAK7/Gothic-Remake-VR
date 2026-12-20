#include <windows.h>
#include <cstdio>
#include <cstdlib>
#include <algorithm>
#include <array>
#include <chrono>
#include <cstring>
#define XR_NO_PROTOTYPES
#include "openxr.h"
#include "API.h"

static XrInstance inst{};
static XrSession sess{};
static XrAction button[2]{};
static PFN_xrGetInstanceProcAddr get;
static UEVR_Engine_TickCb tick;
static char curls[32],trigger[8];
static int (*evidence)(int);
static void (*control)(int,int);
static bool (*readAxes)(void*,unsigned,float*,int*,float*);
static void verify(bool pass,const char* what){if(!pass){printf("FAIL: %s\n",what);exit(1);}}
static void ok(XrResult r,const char* what){if(XR_FAILED(r)){printf("XR error %d: %s\n",int(r),what);exit(1);}}
template<class F>static F lookup(const char* n){PFN_xrVoidFunction p{};ok(get(inst,n,&p),n);verify(p!=nullptr,n);return (F)p;}
#define XR(x) lookup<PFN_##x>(#x)
static bool yes(){return true;}
static bool no(){return false;}
static UEVR_XrInstance instance(){return (UEVR_XrInstance)inst;}
static UEVR_XrSession session(){return (UEVR_XrSession)sess;}
static UEVR_ActionHandle action(const char*n){return (UEVR_ActionHandle)(strstr(n,"/Trigger")?button[0]:strstr(n,"/Grip")?button[1]:nullptr);}
static bool registerTick(UEVR_Engine_TickCb cb){tick=cb;return true;}
static void emit(const char*n,const char*s){if(!strcmp(n,"gothicvr_finger_curls"))snprintf(curls,sizeof(curls),"%s",s);if(!strcmp(n,"gothicvr_index_trigger"))snprintf(trigger,sizeof(trigger),"%s",s);}
static void initPlugin(HMODULE m){
    static UEVR_VRData vr{};vr.is_runtime_ready=yes;vr.is_openvr=no;vr.is_openxr=yes;vr.is_hmd_active=yes;vr.get_action_handle=action;
    static UEVR_OpenXRData xr{};xr.get_xr_instance=instance;xr.get_xr_session=session;
    static UEVR_SDKCallbacks cb{};cb.on_pre_engine_tick=registerTick;
    static UEVR_SDKData sdk{};sdk.callbacks=&cb;
    static UEVR_PluginFunctions f{};f.dispatch_lua_event=emit;
    static UEVR_PluginInitializeParam host{};host.vr=&vr;host.openxr=&xr;host.functions=&f;host.sdk=&sdk;
    auto init=(UEVR_PluginInitializeFn)GetProcAddress(m,"uevr_plugin_initialize");verify(init&&init(&host)&&tick,"finger plugin entry point");
}
static XrPath path(const char*p){XrPath out;ok(XR(xrStringToPath)(inst,p,&out),p);return out;}
static XrAction make(XrActionSet set,const char*name,const XrPath* hands){
    XrActionCreateInfo a{XR_TYPE_ACTION_CREATE_INFO};a.actionType=!strcmp(name,"haptic")?XR_ACTION_TYPE_VIBRATION_OUTPUT:XR_ACTION_TYPE_BOOLEAN_INPUT;a.subactionPaths=hands;a.countSubactionPaths=2;
    strcpy(a.actionName,name);strcpy(a.localizedActionName,name);XrAction result{};ok(XR(xrCreateAction)(set,&a,&result),"create host action");return result;
}
int wmain(int argc,wchar_t**argv){
    setvbuf(stdout,nullptr,_IONBF,0);setvbuf(stderr,nullptr,_IONBF,0);
    verify(argc==5||argc==6,"loader, layer, plugin, fake runtime JSON");
    SetEnvironmentVariableW(L"XR_RUNTIME_JSON",argv[4]);SetEnvironmentVariableW(L"XR_ENABLE_API_LAYERS",nullptr);SetEnvironmentVariableW(L"XR_API_LAYER_PATH",nullptr);
    bool loaderOnly=!wcscmp(argv[2],L"--loader-only");
    puts("load layer"); HMODULE layer=loaderOnly ? nullptr : LoadLibraryW(argv[2]);verify(loaderOnly||layer!=nullptr,"production layer");
    wchar_t active[256]{};GetEnvironmentVariableW(L"XR_ENABLE_API_LAYERS",active,256);
    bool digitalOnly=argc==6 && !*active && !wcscmp(argv[5],L"--allow-fallback");
    verify(loaderOnly||digitalOnly||!wcscmp(active,L"XR_APILAYER_GOTHICVR_controller_actions"),"production process activation");
    puts("load loader"); auto loader=LoadLibraryW(argv[1]);verify(loader!=nullptr,"installed loader");
    get=(PFN_xrGetInstanceProcAddr)GetProcAddress(loader,"xrGetInstanceProcAddr");verify(get!=nullptr,"loader entry");
    puts("load plugins"); if(!loaderOnly){readAxes=(decltype(readAxes))GetProcAddress(layer,"GothicVRReadControllerActions");verify(readAxes!=nullptr,"layer read entry");
    auto plugin=LoadLibraryW(argv[3]);verify(plugin!=nullptr,"production finger plugin");initPlugin(plugin);}
    uint32_t count=0;ok(XR(xrEnumerateInstanceExtensionProperties)(nullptr,0,&count,nullptr),"runtime selection");
    HMODULE runtime=nullptr;GetModuleHandleExW(0,L"qa_fake_runtime.dll",&runtime);verify(runtime!=nullptr,"selected isolated runtime before creating any XR session");
    evidence=(decltype(evidence))GetProcAddress(runtime,"evidence");control=(decltype(control))GetProcAddress(runtime,"control");
    verify(evidence&&control,"test runtime");
    if(loaderOnly){puts("isolated loader OK");return 0;}
    for(int trial=0;trial<4;trial++){
        XrInstanceCreateInfo ci{XR_TYPE_INSTANCE_CREATE_INFO};strcpy(ci.applicationInfo.applicationName,"UEVR QA");ci.applicationInfo.apiVersion=XR_MAKE_VERSION(1,0,22);
        ok(XR(xrCreateInstance)(&ci,&inst),"instance");
        XrSystemGetInfo sys{XR_TYPE_SYSTEM_GET_INFO};sys.formFactor=XR_FORM_FACTOR_HEAD_MOUNTED_DISPLAY;XrSystemId id;ok(XR(xrGetSystem)(inst,&sys,&id),"system");
        XrSessionCreateInfo sessionInfo{XR_TYPE_SESSION_CREATE_INFO};sessionInfo.systemId=id;
        ok(XR(xrCreateSession)(inst,&sessionInfo,&sess),"headless fake session");
        XrActionSetCreateInfo setInfo{XR_TYPE_ACTION_SET_CREATE_INFO};strcpy(setInfo.actionSetName,"defaultopenxr");strcpy(setInfo.localizedActionSetName,"Default");
        XrActionSet set{};ok(XR(xrCreateActionSet)(inst,&setInfo,&set),"host action set");
        XrPath hands[]={path("/user/hand/left"),path("/user/hand/right")};
        auto haptic=make(set,"haptic",hands);auto original=make(set,"original",hands);button[0]=make(set,"trigger",hands);button[1]=make(set,"grip",hands);
        XrActionSuggestedBinding originalBinding[]={{original,path("/user/hand/right/input/a/click")},
          {button[0],path("/user/hand/left/input/trigger")},{button[0],path("/user/hand/right/input/trigger")},
          {button[1],path("/user/hand/left/input/squeeze")},{button[1],path("/user/hand/right/input/squeeze")}};
        XrInteractionProfileSuggestedBinding suggest{XR_TYPE_INTERACTION_PROFILE_SUGGESTED_BINDING};suggest.interactionProfile=path(trial==2?"/interaction_profiles/htc/vive_controller":"/interaction_profiles/oculus/touch_controller");
        suggest.countSuggestedBindings=5;suggest.suggestedBindings=originalBinding;
        ok(XR(xrSuggestInteractionProfileBindings)(inst,&suggest),"suggest original");
        XrSessionActionSetsAttachInfo attach{XR_TYPE_SESSION_ACTION_SETS_ATTACH_INFO};attach.countActionSets=1;attach.actionSets=&set;
        ok(XR(xrAttachSessionActionSets)(sess,&attach),"attach once");
        XrActiveActionSet enabled{set,XR_NULL_PATH};XrActionsSyncInfo sync{XR_TYPE_ACTIONS_SYNC_INFO};sync.countActiveActionSets=1;sync.activeActionSets=&enabled;
        bool basic=digitalOnly || trial>=2;
        XrHapticActionInfo hi{XR_TYPE_HAPTIC_ACTION_INFO};hi.action=haptic;hi.subactionPath=hands[1];
        XrHapticVibration vibration{XR_TYPE_HAPTIC_VIBRATION};vibration.amplitude=.75f;vibration.duration=XR_MIN_HAPTIC_DURATION;
        ok(XR(xrApplyHapticFeedback)(sess,&hi,(XrHapticBaseHeader*)&vibration),"haptic");
        ok(XR(xrStopHapticFeedback)(sess,&hi),"stop haptic");
        for(int step=0;step<4;step++){
            bool focused=step!=2;control(focused,step==1 ? 1:0);
            XrResult result=XR(xrSyncActions)(sess,&sync);verify(result==(focused?XR_SUCCESS:XR_SESSION_NOT_FOCUSED),"sync result preserved");
            for(unsigned hand=0;hand<2;hand++){
                float pull=-1,squeeze=-1;int touch=-1;bool available=readAxes(sess,hand,&pull,&touch,&squeeze);
                printf("round=%d step=%d side=%u available=%d pull=%.2f touch=%d grip=%.2f\n",trial,step,hand,available,pull,touch,squeeze);
                verify(available==(focused&&!basic),"availability at focus change");
                if(focused&&!basic)verify(pull==(hand?.5f:(step==1?1.0f:0.0f))&&squeeze==(hand?.75f:.25f)&&touch==(hand?0:1),"raw action values");
            }
            tick(nullptr,.016f);
            const char* want= !focused?"0000000000000000000000":step==1?"200ff40404020094bfbfbf":"2002940404020094bfbfbf";
            if(focused&&basic)want="200ff00000020000ffffff";
            printf("lua=%s index=%s\n",curls,trigger);verify(!strcmp(curls,want)&&!strcmp(trigger,focused&&!basic?"180":"000"),"Lua protocol");
        }
        std::array<double,21> windows{};
        auto synchronize=XR(xrSyncActions);
        for(auto& us:windows){
            auto begin=std::chrono::steady_clock::now();
            for(int i=0;i<200;++i){synchronize(sess,&sync);tick(nullptr,.016f);}
            us=std::chrono::duration<double,std::micro>(std::chrono::steady_clock::now()-begin).count()/200;
        }
        std::sort(windows.begin(),windows.end());
        printf("fake_runtime_sync_and_tick_us round=%d median=%.3f p95=%.3f samples=21x200\n",trial,windows[10],windows[19]);
        auto old=sess;ok(XR(xrDestroySession)(sess),"destroy session");sess=nullptr;
        float p=-1,s=-1;int t=-1;verify(!readAxes(old,0,&p,&t,&s),"released session rejected");
        ok(XR(xrDestroyActionSet)(set),"destroy set");ok(XR(xrDestroyInstance)(inst),"destroy instance");inst=nullptr;
        verify(evidence(0)==trial+1&&evidence(1)==trial+1&&evidence(2)==4204*(trial+1)&&evidence(3)==trial+1&&evidence(5)==1&&evidence(7)==trial+1&&evidence(8)==trial+1&&evidence(6)==(trial==3&&!digitalOnly?1:0),"one session, original binding, original sync/attach");
    }
    puts(digitalOnly?"PASS: digital fallback, XR still runs":"PASS: full analogue");return 0;
}






