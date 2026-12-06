// Read the action set attached and synchronized by UEVR. Never create or sync a session here.
#define XR_NO_PROTOTYPES
#include "../OpenXRControllerActions/sdk/openxr.h"

struct ControllerActions {
    XrInstance instance{};
    XrSession session{};
    XrPath paths[2]{};
    XrAction trigger{}, grip{}, thumb[2][3]{};
    PFN_xrGetActionStateBoolean read{};
    ULONGLONG retryAt{}, layerRetry{};
    using ReadController = bool (__cdecl *)(void*,unsigned,float*,int*,float*);
    ReadController layer{};
    HMODULE layerModule{};

    static bool validAxis(float value) { return std::isfinite(value) && value>=0 && value<=1; }
    static void encode(char* out,float value) {
        static constexpr char hex[]="0123456789abcdef";
        unsigned n=static_cast<unsigned>(value*255+0.5f);
        out[0]=hex[n>>4];out[1]=hex[n&15];
    }

    void update(const UEVR_PluginInitializeParam* host, ULONGLONG now, char* packet,char* triggerPacket) {
        if (!host->openxr || !host->openxr->get_xr_instance || !host->openxr->get_xr_session ||
            !host->vr->get_action_handle) return;
        auto current = reinterpret_cast<XrInstance>(host->openxr->get_xr_instance());
        auto active = reinterpret_cast<XrSession>(host->openxr->get_xr_session());
        if (current != instance || active != session) {
            *this = {};
            instance = current;
            session = active;
        }
        if (!instance || !session) return;
        if (!layerModule && now>=layerRetry) {
            layerRetry=now+1000;
            layerModule=GetModuleHandleW(L"GothicVRControllerActions.dll");
            if (layerModule) layer=reinterpret_cast<ReadController>(
                GetProcAddress(layerModule,"GothicVRReadControllerActions"));
        }
        if (!read && now>=retryAt) {
            resolve(host,now);
        }
        for (int h=0;h<2;++h) {
            bool pressed=false, squeezed=false, touching=false;
            bool hasTrigger=button(trigger,h,pressed);
            bool hasGrip=button(grip,h,squeezed);
            float pull=-1, squeeze=-1;
            int contact=-1;
            if (!layer || !layer(session,h,&pull,&contact,&squeeze)) {pull=squeeze=-1;contact=-1;}
            const bool analog=validAxis(pull);
            const bool gripAnalog=validAxis(squeeze);
            if (h==1 && analog) {
                triggerPacket[0]=contact==1 ? '2' : '1';
                encode(triggerPacket+1,pull);
            }
            if ((!hasTrigger && !analog && contact<0) || (!hasGrip && !gripAnalog)) continue;
            for (auto action : thumb[h]) {
                bool touched=false;
                if (button(action,h,touched)) touching |= touched;
            }
            // Estimated controller pose. One grip supplies all three lower fingers.
            // UEVR itself publishes digital trigger/grip; the optional layer supplies analogue travel.
            char* hand=packet+11*h;
            hand[0]='2';
            std::memcpy(hand+1,touching ? "b3" : "00",2);
            float triggerValue=analog ? pull : (pressed ? 1.0f : 0.0f);
            float index=(contact==1 || triggerValue>0) ? 0.16f+0.84f*triggerValue : 0.0f;
            encode(hand+3,index);
            float lower=gripAnalog ? squeeze : (squeezed ? 1.0f : 0.0f);
            for (int i=0;i<3;++i) encode(hand+5+i*2,lower);
        }
    }

    void resolve(const UEVR_PluginInitializeParam* host, ULONGLONG now) {
        retryAt = now + 1000;
        auto loader = GetModuleHandleW(L"openxr_loader.dll");
        if (!loader) return;
        auto get = reinterpret_cast<PFN_xrGetInstanceProcAddr>(GetProcAddress(loader, "xrGetInstanceProcAddr"));
        PFN_xrVoidFunction toPath{}, state{};
        if (!get || XR_FAILED(get(instance,"xrStringToPath",&toPath)) || !toPath ||
            XR_FAILED(get(instance,"xrGetActionStateBoolean",&state)) || !state) return;
        auto path = reinterpret_cast<PFN_xrStringToPath>(toPath);
        if (XR_FAILED(path(instance,"/user/hand/left",&paths[0])) ||
            XR_FAILED(path(instance,"/user/hand/right",&paths[1]))) return;
        auto action = [host](const char* name) {
            return reinterpret_cast<XrAction>(host->vr->get_action_handle(name));
        };
        trigger = action("/actions/default/in/Trigger");
        grip = action("/actions/default/in/Grip");
        if (!trigger || !grip) return;
        const char* names[2][3] = {
            {"/actions/default/in/ThumbrestTouchLeft","/actions/default/in/AButtonTouchLeft","/actions/default/in/BButtonTouchLeft"},
            {"/actions/default/in/ThumbrestTouchRight","/actions/default/in/AButtonTouchRight","/actions/default/in/BButtonTouchRight"}
        };
        for (int h=0;h<2;++h)
            for (int i=0;i<3;++i) thumb[h][i]=action(names[h][i]);
        read = reinterpret_cast<PFN_xrGetActionStateBoolean>(state);
    }

    bool button(XrAction action,int side,bool& value) {
        if (!action || !read) return false;
        XrActionStateGetInfo info{XR_TYPE_ACTION_STATE_GET_INFO};
        info.action=action;
        info.subactionPath=paths[side];
        XrActionStateBoolean result{XR_TYPE_ACTION_STATE_BOOLEAN};
        auto status=read(session,&info,&result);
        if (status==XR_ERROR_HANDLE_INVALID || status==XR_ERROR_SESSION_LOST ||
            status==XR_ERROR_INSTANCE_LOST) read=nullptr;
        if (status!=XR_SUCCESS || !result.isActive) return false;
        value=result.currentState==XR_TRUE;
        return true;
    }
};




