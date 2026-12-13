#include <windows.h>
#include <stdint.h>
#include <cmath>
#include <cstring>
#include "API.h"
#define OPENVR_API_NODLL
#undef __WIN32
#include "openvr_capi.h"

#include "controller_actions.hpp"

static ControllerActions xr;
static const UEVR_PluginInitializeParam* host;
static VR_IVRInput_FnTable* input;
static VR_IVRSystem_FnTable* systemApi;
static VR_IVRRenderModels_FnTable* renderModels;
static VRInputValueHandle_t triggerOrigin, triggerDevice;
static char triggerModel[128];
static ULONGLONG triggerLookupDue;
static VRActionHandle_t hands[2];
static VRInputValueHandle_t origins[2];
static char fidelity[2];
static char previous[23];
static char previousTrigger[4];
static ULONGLONG lastSend, retry;
static const char digits[] = "0123456789abcdef";

// Read the action set already owned and updated by UEVR.
static bool connect() {
    auto module = GetModuleHandleW(L"openvr_api.dll");
    if (!module) return false;
    using Getter = intptr_t (__cdecl *)(const char*, EVRInitError*);
    auto get = reinterpret_cast<Getter>(GetProcAddress(module, "VR_GetGenericInterface"));
    EVRInitError error{};
    if (!get) return false;
    input = reinterpret_cast<VR_IVRInput_FnTable*>(get("FnTable:IVRInput_010", &error));
    if (!input || error) return false;
    systemApi = reinterpret_cast<VR_IVRSystem_FnTable*>(get("FnTable:IVRSystem_022", &error));
    renderModels = reinterpret_cast<VR_IVRRenderModels_FnTable*>(get("FnTable:IVRRenderModels_006", &error));
    return true;
}

// Steam Link reports Touch Plus with a 0..15 degree X rotation of its trigger mesh.
// Use the render-model transform (not the component-local attachment orientation).
// Other controllers retain their original skeletal curls.
static void sampleTrigger(VRInputValueHandle_t origin, ULONGLONG now, char* out) {
    if (!systemApi || !renderModels || !origin) return;
    if (triggerOrigin != origin || (!triggerDevice && now >= triggerLookupDue)) {
        triggerOrigin = origin;
        triggerDevice = 0;
        triggerLookupDue = now + 3000;
        InputOriginInfo_t info{};
        if (input->GetOriginTrackedDeviceInfo(origin, &info, sizeof(info))) return;
        ETrackedPropertyError error{};
        systemApi->GetStringTrackedDeviceProperty(info.trackedDeviceIndex,
            ETrackedDeviceProperty_Prop_RenderModelName_String, triggerModel, sizeof(triggerModel), &error);
        if (error || std::strcmp(triggerModel, "oculus_quest_plus_controller_right") != 0) return;
        triggerDevice = info.devicePath;
    }
    if (!triggerDevice) return;
    static char component[] = "trigger";
    RenderModel_ControllerMode_State_t mode{};
    RenderModel_ComponentState_t state{};
    if (!renderModels->GetComponentStateForDevicePath(triggerModel, component, triggerDevice, &mode, &state)) return;
    const auto& m = state.mTrackingToComponentRenderModel.m;
    const float rotation = std::atan2(std::fabs(m[2][1]), m[1][1]);
    if (!std::isfinite(rotation) || rotation > 0.35f || std::fabs(m[0][0] - 1.0f) > 0.02f) return;
    const float travel = std::fmin(1.0f, rotation / 0.26179939f);
    unsigned value = static_cast<unsigned>(travel * 255 + 0.5f);
    out[0] = (state.uProperties & EVRComponentProperty_VRComponentProperty_IsTouched) ? '2' : '1';
    out[1] = digits[value >> 4];
    out[2] = digits[value & 15];
}

static void sample(int side, char* out, ULONGLONG now, char* trigger) {
    static char paths[][40] = {"/actions/default/in/SkeletonLeftHand", "/actions/default/in/SkeletonRightHand"};
    auto& hand = hands[side];
    if (!hand && input->GetActionHandle(paths[side], &hand)) return;
    InputSkeletalActionData_t active{};
    VRSkeletalSummaryData_t summary{};
    if (input->GetSkeletalActionData(hand, &active, sizeof(active))) { hand = 0; return; }
    if (!active.bActive) { fidelity[side] = 0; return; }
    if (input->GetSkeletalSummaryData(hand, EVRSummaryType_VRSummaryType_FromDevice, &summary)) return;
    if (!fidelity[side] || origins[side] != active.activeOrigin) {
        origins[side] = active.activeOrigin;
        EVRSkeletalTrackingLevel level{};
        fidelity[side] = '1';
        if (input->GetSkeletalTrackingLevel && !input->GetSkeletalTrackingLevel(hand, &level) && level >= 0 && level <= 2)
            fidelity[side] = static_cast<char>('2' + level);
    }
    for (int i = 0; i < 5; ++i) {
        float curl = summary.flFingerCurl[i];
        if (!std::isfinite(curl) || curl < 0 || curl > 1) return;
        unsigned value = static_cast<unsigned>(curl * 255 + 0.5f);
        out[1 + 2*i] = digits[value >> 4];
        out[2 + 2*i] = digits[value & 15];
    }
    out[0] = fidelity[side];
    if (side == 1 && fidelity[side] == '2') sampleTrigger(active.activeOrigin, now, trigger);
}

static void tick(UEVR_UGameEngineHandle, float) {

    auto now = GetTickCount64();
    const bool ready = host->vr->is_runtime_ready() && host->vr->is_hmd_active();
    bool openvr = ready && host->vr->is_openvr();
    bool openxr = ready && !openvr && host->vr->is_openxr && host->vr->is_openxr();
    char data[23] = "0000000000000000000000";
    char trigger[4] = "000";
    if (!openxr) xr = {};
    if (!openvr) {
        input=nullptr; hands[0]=hands[1]=0; fidelity[0]=fidelity[1]=0;
        triggerOrigin=triggerDevice=0;
        retry=0;
        if (openxr) xr.update(host,now,data,trigger);
    } else {
        if (!input && now>=retry) {
            retry=now+1000;
            if (!connect()) input=nullptr;
        }
        if (input) { sample(0,data,now,trigger); sample(1,data+11,now,trigger); }
    }
    if (!ready && previous[0] && std::strcmp(previous,data)==0 && std::strcmp(previousTrigger,trigger)==0) return;
    bool refresh = now - lastSend >= 100;
    if (std::memcmp(trigger, previousTrigger, sizeof(trigger)) || refresh) {
        host->functions->dispatch_lua_event("gothicvr_index_trigger", trigger);
        std::memcpy(previousTrigger, trigger, sizeof(trigger));
    }
    if (std::memcmp(data, previous, sizeof(data)) || refresh) {
        host->functions->dispatch_lua_event("gothicvr_finger_curls", data);
        std::memcpy(previous, data, sizeof(data));
    }
    if (refresh) lastSend = now;
}

extern "C" __declspec(dllexport) void uevr_plugin_required_version(UEVR_PluginVersion* out) {
    *out = {UEVR_PLUGIN_VERSION_MAJOR, UEVR_PLUGIN_VERSION_MINOR, UEVR_PLUGIN_VERSION_PATCH};
}
extern "C" __declspec(dllexport) bool uevr_plugin_initialize(const UEVR_PluginInitializeParam* params) {
    host = params;
    return host->sdk->callbacks->on_pre_engine_tick(tick);
}


