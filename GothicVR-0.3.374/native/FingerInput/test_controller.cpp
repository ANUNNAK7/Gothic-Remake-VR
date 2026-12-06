#include <windows.h>
#include <cstdint>
#include <cstdio>
#include <cstring>
#define XR_NO_PROTOTYPES
#include "../OpenXRControllerActions/sdk/openxr.h"

#if defined(MOCK_LOADER)
static XrResult XRAPI_CALL path(XrInstance,const char* name,XrPath* out) {
    *out=!std::strcmp(name,"/user/hand/left") ? 20 : !std::strcmp(name,"/user/hand/right") ? 21 : 0;
    return *out ? XR_SUCCESS : XR_ERROR_PATH_INVALID;
}
static XrResult XRAPI_CALL state(XrSession session,const XrActionStateGetInfo* in,XrActionStateBoolean* out) {
    if(in->type!=XR_TYPE_ACTION_STATE_GET_INFO || out->type!=XR_TYPE_ACTION_STATE_BOOLEAN ||
       (in->subactionPath!=20 && in->subactionPath!=21))return XR_ERROR_VALIDATION_FAILURE;
    uintptr_t id=reinterpret_cast<uintptr_t>(in->action);
    bool left=in->subactionPath==20;
    out->isActive=!(session==(XrSession)2 && !left);
    out->currentState= (id==1 && left) || (id==2 && !left) || (id==6 && !left);
    return XR_SUCCESS;
}
extern "C" __declspec(dllexport) XrResult XRAPI_CALL xrGetInstanceProcAddr(XrInstance,const char* name,PFN_xrVoidFunction* out){
    *out=!std::strcmp(name,"xrStringToPath") ? (PFN_xrVoidFunction)path :
         !std::strcmp(name,"xrGetActionStateBoolean") ? (PFN_xrVoidFunction)state : nullptr;
    return *out?XR_SUCCESS:XR_ERROR_FUNCTION_UNSUPPORTED;
}
#elif defined(MOCK_LAYER)
extern "C" __declspec(dllexport) bool GothicVRReadControllerActions(void* session,unsigned hand,float* pull,int* touch,float* squeeze){
    if(session!=(void*)4)return false;
    *pull=hand ? 0.5f : 0.0f; *touch=hand ? 0 : 1; *squeeze=hand ? 0.0f : 0.5f;return true;
}
#else
#include "API.h"
static char packet[32],trigger[8];
static UEVR_Engine_TickCb tick;
static uintptr_t activeSession=1;
static bool focused=true;
static bool yes(){return true;}
static bool no(){return false;}
static bool active(){return focused;}
static bool reg(UEVR_Engine_TickCb cb){tick=cb;return true;}
static UEVR_XrInstance instance(){return (UEVR_XrInstance)1;}
static UEVR_XrSession session(){return (UEVR_XrSession)activeSession;}
static UEVR_ActionHandle action(const char* name){
    static const char* names[]={"Trigger","Grip","ThumbrestTouchLeft","AButtonTouchLeft","BButtonTouchLeft",
                               "ThumbrestTouchRight","AButtonTouchRight","BButtonTouchRight"};
    for (unsigned i=0;i<8;i++)if(std::strncmp(name,"/actions/default/in/",20)==0 && !std::strcmp(name+20,names[i]))return (UEVR_ActionHandle)(uintptr_t)(i+1);
    return nullptr;
}
static void emit(const char* key,const char* value){
    if(!std::strcmp(key,"gothicvr_finger_curls"))std::snprintf(packet,sizeof(packet),"%s",value);
    if(!std::strcmp(key,"gothicvr_index_trigger"))std::snprintf(trigger,sizeof(trigger),"%s",value);
}
static int check(const char* label,const char* expected,const char* index){
    tick(nullptr,0.016f);
    printf("%s %s %s\n",label,packet,trigger);
    return std::strcmp(expected,packet)!=0 || std::strcmp(index,trigger)!=0;
}
int wmain(int argc,wchar_t**argv){
    if(argc!=4)return 2;
    HMODULE loader=LoadLibraryW(argv[1]); HMODULE plugin=LoadLibraryW(argv[2]);
    if(!loader||!plugin)return 2;
    auto init=(UEVR_PluginInitializeFn)GetProcAddress(plugin,"uevr_plugin_initialize");
    UEVR_VRData vr{};vr.is_runtime_ready=yes;vr.is_hmd_active=active;vr.is_openvr=no;vr.is_openxr=yes;vr.get_action_handle=action;
    UEVR_OpenXRData xr{};xr.get_xr_instance=instance;xr.get_xr_session=session;
    UEVR_PluginFunctions funcs{};funcs.dispatch_lua_event=emit;
    UEVR_SDKCallbacks cb{};cb.on_pre_engine_tick=reg;
    UEVR_SDKData sdk{};sdk.callbacks=&cb;
    UEVR_PluginInitializeParam host{};host.vr=&vr;host.openxr=&xr;host.functions=&funcs;host.sdk=&sdk;
    if(!init||!init(&host)||!tick)return 2;
    int bad=check("digital","200ff0000002b300ffffff","000");
    activeSession=2;bad+=check("right_inactive","200ff00000000000000000","000");
    focused=false;bad+=check("focus_lost","0000000000000000000000","000");
    if(!LoadLibraryW(argv[3]))return 2;
    activeSession=4;focused=true;bad+=check("analogue","200298080802b394000000","180");
    activeSession=3;bad+=check("layer_unavailable","200ff0000002b300ffffff","000");
    return bad?1:0;
}
#endif

