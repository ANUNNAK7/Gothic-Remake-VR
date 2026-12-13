#define XR_NO_PROTOTYPES
#include "openxr_loader_negotiation.h"
#include <windows.h>
#include <cstdio>
#include <cstring>
#include <string>
#include <vector>
#include <map>
#include <utility>
#include <algorithm>
static std::map<std::string,XrPath> paths;
static std::map<XrAction,std::string> names;
static std::map<std::pair<XrAction,XrPath>,std::string> bindings;
static XrPath path(const std::string& p) {
    auto iter=paths.emplace(p,paths.size()+1);
    return iter.first->second;
}
static std::string name(XrPath p){ for(auto& e:paths)if(e.second==p)return e.first;return {}; }
static uintptr_t next=0x1000;
static int generation=0, focus=1, mode=0, originals=0, syncs=0, destroyed=0, created=0, attached=0,rejections=0,vibrations=0,stops=0;
extern "C" __declspec(dllexport) int evidence(int what){int v[]={generation,originals,syncs,destroyed,created,attached,rejections,vibrations,stops};return v[what];}
extern "C" __declspec(dllexport) void control(int f,int m){focus=f;mode=m;}
static XrResult XRAPI_CALL extensions(const char*,uint32_t,uint32_t* count,XrExtensionProperties*){*count=0;return XR_SUCCESS;}
static XrResult XRAPI_CALL create(const XrInstanceCreateInfo*,XrInstance*out){*out=(XrInstance)++next;generation++;return XR_SUCCESS;}
static XrResult XRAPI_CALL destroy(XrInstance){return XR_SUCCESS;}
static XrResult XRAPI_CALL toPath(XrInstance,const char*s,XrPath*out){*out=path(s);return XR_SUCCESS;}
static XrResult XRAPI_CALL fromPath(XrInstance,XrPath p,uint32_t cap,uint32_t*c,char*out){auto s=name(p);*c=s.size()+1;if(cap>=*c)memcpy(out,s.c_str(),*c);return XR_SUCCESS;}
static XrResult XRAPI_CALL sys(XrInstance,const XrSystemGetInfo*,XrSystemId*s){*s=1;return XR_SUCCESS;}
static XrResult XRAPI_CALL start(XrInstance,const XrSessionCreateInfo*,XrSession*s){*s=(XrSession)++next;return XR_SUCCESS;}
static XrResult XRAPI_CALL stop(XrSession){destroyed++;return XR_SUCCESS;}
static XrResult XRAPI_CALL actionSet(XrInstance,const XrActionSetCreateInfo*,XrActionSet*s){*s=(XrActionSet)++next;return XR_SUCCESS;}
static XrResult XRAPI_CALL freeSet(XrActionSet){return XR_SUCCESS;}
static XrResult XRAPI_CALL action(XrActionSet,const XrActionCreateInfo*i,XrAction*a){*a=(XrAction)++next;names[*a]=i->actionName;created++;return XR_SUCCESS;}
static XrResult XRAPI_CALL freeAction(XrAction){return XR_SUCCESS;}
static XrResult XRAPI_CALL suggest(XrInstance,const XrInteractionProfileSuggestedBinding*i){
    if(generation==4 && i->countSuggestedBindings>5){rejections++;return XR_ERROR_PATH_UNSUPPORTED;}
    bool original=false;
    for(uint32_t j=0;j<i->countSuggestedBindings;j++){
        const auto& b=i->suggestedBindings[j];auto p=name(b.binding);auto end=p.find("/input/");
        if(end==std::string::npos)continue;
        if(names[b.action]=="original" && p=="/user/hand/right/input/a/click") original=true;
        bindings[{b.action,path(p.substr(0,end))}]=p.substr(end+7);
    }
    if(original)originals++;
    return XR_SUCCESS;
}
static XrResult XRAPI_CALL attach(XrSession,const XrSessionActionSetsAttachInfo*i){attached=i->countActionSets;return XR_SUCCESS;}
static XrResult XRAPI_CALL sync(XrSession,const XrActionsSyncInfo*){syncs++;return focus?XR_SUCCESS:XR_SESSION_NOT_FOCUSED;}
static XrResult XRAPI_CALL number(XrSession,const XrActionStateGetInfo*i,XrActionStateFloat*o){
    auto p=bindings[{i->action,i->subactionPath}];bool l=i->subactionPath==path("/user/hand/left");
    o->isActive=focus && !p.empty() && (mode!=2 || l);
    o->currentState=p=="squeeze/value" ? (l?0.25f:.75f) : p=="trigger/value" ? (l ? (mode==1?1.0f:0.0f) : .5f) : 0;
    return XR_SUCCESS;
}
static XrResult XRAPI_CALL readBool(XrSession,const XrActionStateGetInfo*i,XrActionStateBoolean*o){
    auto p=bindings[{i->action,i->subactionPath}];bool l=i->subactionPath==path("/user/hand/left");
    o->isActive=focus && !p.empty() && (mode!=2 || l);
    o->currentState=(p=="trigger/touch" && l) || (p=="trigger" && l) || (p=="squeeze" && !l);
    return XR_SUCCESS;
}
static XrResult XRAPI_CALL vibrate(XrSession,const XrHapticActionInfo*i,const XrHapticBaseHeader*h){
    if(names[i->action]!="haptic" || i->subactionPath!=path("/user/hand/right") || h->type!=XR_TYPE_HAPTIC_VIBRATION ||
       ((const XrHapticVibration*)h)->amplitude!=.75f)return XR_ERROR_VALIDATION_FAILURE;
    vibrations++;return XR_SUCCESS;
}
static XrResult XRAPI_CALL stopVibration(XrSession,const XrHapticActionInfo*i){
    if(names[i->action]!="haptic")return XR_ERROR_VALIDATION_FAILURE;
    stops++;return XR_SUCCESS;
}
static XrResult XRAPI_CALL get(XrInstance,const char*n,PFN_xrVoidFunction*out){
#define FN(k,v) if(!strcmp(n,#k)){*out=(PFN_xrVoidFunction)v;return XR_SUCCESS;}
    FN(xrGetInstanceProcAddr,get) FN(xrCreateInstance,create) FN(xrDestroyInstance,destroy)
    FN(xrEnumerateInstanceExtensionProperties,extensions) FN(xrStringToPath,toPath) FN(xrPathToString,fromPath)
    FN(xrGetSystem,sys) FN(xrCreateSession,start) FN(xrDestroySession,stop)
    FN(xrCreateActionSet,actionSet) FN(xrDestroyActionSet,freeSet) FN(xrCreateAction,action) FN(xrDestroyAction,freeAction)
    FN(xrSuggestInteractionProfileBindings,suggest) FN(xrAttachSessionActionSets,attach) FN(xrSyncActions,sync)
    FN(xrApplyHapticFeedback,vibrate) FN(xrStopHapticFeedback,stopVibration)
    FN(xrGetActionStateBoolean,readBool) FN(xrGetActionStateFloat,number)
    *out=nullptr;return XR_ERROR_FUNCTION_UNSUPPORTED;
}
extern "C" __declspec(dllexport) XrResult XRAPI_CALL xrNegotiateLoaderRuntimeInterface(const XrNegotiateLoaderInfo*,XrNegotiateRuntimeRequest*r){
    r->runtimeInterfaceVersion=1;r->runtimeApiVersion=XR_MAKE_VERSION(1,0,22);r->getInstanceProcAddr=get;return XR_SUCCESS;
}



