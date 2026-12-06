// Extra read-only controller inputs in UEVR's existing OpenXR action set.
// The runtime owns the bindings, focus, frame pacing and haptics.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#define XR_NO_PROTOTYPES
#include "sdk/openxr.h"
#include "sdk/openxr_loader_negotiation.h"
#include <array>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <memory>
#include <mutex>
#include <type_traits>
#include <unordered_map>
#include <vector>

namespace {
constexpr char layerName[] = "XR_APILAYER_GOTHICVR_controller_actions";
struct Channel { const char* name; const char* label; const char* path; XrActionType type; };
constexpr Channel channels[] = {
    {"gothicvr_trigger", "GothicVR trigger travel", "/input/trigger/value", XR_ACTION_TYPE_FLOAT_INPUT},
    {"gothicvr_touch", "GothicVR trigger contact", "/input/trigger/touch", XR_ACTION_TYPE_BOOLEAN_INPUT},
    {"gothicvr_squeeze", "GothicVR grip travel", "/input/squeeze/value", XR_ACTION_TYPE_FLOAT_INPUT},
};
struct Actions {
    XrActionSet set{};
    XrPath hands[2]{};
    XrAction handles[3]{};
    XrPath sources[2][3]{};
    XrPath profiles[4]{};
};
struct Instance {
    PFN_xrGetInstanceProcAddr next{};
    PFN_xrCreateAction createAction{};
    PFN_xrStringToPath path{};
    PFN_xrCreateActionSet createSet{};
    PFN_xrDestroyActionSet destroySet{};
    PFN_xrSuggestInteractionProfileBindings suggest{};
    PFN_xrCreateSession createSession{};
    PFN_xrDestroySession destroySession{};
    PFN_xrAttachSessionActionSets attach{};
    PFN_xrSyncActions sync{};
    PFN_xrGetActionStateFloat readFloat{};
    PFN_xrGetActionStateBoolean readBool{};
    PFN_xrDestroyInstance destroy{};
    Actions inputs;
};
using InstancePtr = std::shared_ptr<Instance>;
struct HandState { float trigger = -1; int touch = -1; float squeeze = -1; };
struct Session {
    InstancePtr owner;
    bool attached = false;
    ULONGLONG updated = 0;
    std::array<HandState, 2> hands{};
};
std::mutex stateLock;
std::unordered_map<XrInstance,InstancePtr> instances;
std::unordered_map<XrSession,Session> sessions;
std::unordered_map<XrActionSet,InstancePtr> actionSets;

InstancePtr lookup(XrInstance handle) {
    std::lock_guard guard(stateLock);
    auto it = instances.find(handle);
    return it != instances.end() ? it->second : nullptr;
}
InstancePtr owner(XrSession handle) {
    std::lock_guard guard(stateLock);
    auto it = sessions.find(handle);
    return it != sessions.end() ? it->second.owner : nullptr;
}
XrPath makePath(const InstancePtr& api, XrInstance instance, const char* name) {
    XrPath result = XR_NULL_PATH;
    return api->path(instance, name, &result) == XR_SUCCESS ? result : XR_NULL_PATH;
}
Actions createInputs(const InstancePtr& api, XrInstance instance, XrActionSet set) {
    Actions inputs;
    if (!api->path || !api->createAction || !api->readFloat || !api->readBool) return inputs;
    inputs.set = set;
    const char* hands[] = {"/user/hand/left", "/user/hand/right"};
    for (unsigned side = 0; side < 2; ++side) {
        inputs.hands[side] = makePath(api, instance, hands[side]);
        if (!inputs.hands[side]) return {};
        for (unsigned i = 0; i < 3; ++i) {
            char full[96];
            std::snprintf(full, sizeof(full), "%s%s", hands[side], channels[i].path);
            inputs.sources[side][i] = makePath(api, instance, full);
        }
    }
    const char* profiles[] = {"/interaction_profiles/oculus/touch_controller",
        "/interaction_profiles/meta/touch_controller_plus", "/interaction_profiles/facebook/touch_controller_pro",
        "/interaction_profiles/valve/index_controller"};
    for (unsigned i = 0; i < 4; ++i) inputs.profiles[i] = makePath(api, instance, profiles[i]);
    for (unsigned i = 0; i < 3; ++i) {
        XrActionCreateInfo info{XR_TYPE_ACTION_CREATE_INFO};
        info.actionType = channels[i].type;
        std::strcpy(info.actionName, channels[i].name);
        std::strcpy(info.localizedActionName, channels[i].label);
        info.countSubactionPaths = 2;
        info.subactionPaths = inputs.hands;
        XrAction action{};
        if (api->createAction(set, &info, &action) == XR_SUCCESS) inputs.handles[i] = action;
    }
    return inputs;
}
XrResult XRAPI_CALL createSet(XrInstance instance, const XrActionSetCreateInfo* info, XrActionSet* out) {
    auto api = lookup(instance);
    if (!api) return XR_ERROR_HANDLE_INVALID;
    auto result = api->createSet(instance, info, out);
    if (result == XR_SUCCESS) {
        bool target = std::strcmp(info->actionSetName, "defaultopenxr") == 0;
        auto inputs = target ? createInputs(api, instance, *out) : Actions{};
        std::lock_guard guard(stateLock);
        actionSets[*out] = api;
        if (target) api->inputs = inputs;
    }
    return result;
}
XrResult XRAPI_CALL destroySet(XrActionSet set) {
    InstancePtr api;
    {
        std::lock_guard guard(stateLock);
        auto it = actionSets.find(set);
        if (it == actionSets.end()) return XR_ERROR_HANDLE_INVALID;
        api = it->second;
    }
    auto result = api->destroySet(set);
    if (result == XR_SUCCESS) {
        std::lock_guard guard(stateLock);
        actionSets.erase(set);
        if (api->inputs.set == set) {
            api->inputs = {};
            for (auto& entry : sessions) if (entry.second.owner == api) entry.second.attached = false;
        }
    }
    return result;
}
XrResult XRAPI_CALL suggest(XrInstance instance, const XrInteractionProfileSuggestedBinding* info) {
    auto api = lookup(instance);
    if (!api) return XR_ERROR_HANDLE_INVALID;
    Actions inputs;
    { std::lock_guard guard(stateLock); inputs = api->inputs; }
    bool supported = false;
    if (info && info->interactionProfile && inputs.set) {
        for (auto profile : inputs.profiles) supported |= profile == info->interactionProfile;
    }
    if (supported && info->countSuggestedBindings && info->suggestedBindings) {
        std::vector<XrActionSuggestedBinding> bindings(info->suggestedBindings,
            info->suggestedBindings + info->countSuggestedBindings);
        for (auto& hand : inputs.sources) {
            for (unsigned i = 0; i < 3; ++i) {
                if (inputs.handles[i] && hand[i]) bindings.push_back({inputs.handles[i], hand[i]});
            }
        }
        XrInteractionProfileSuggestedBinding extra = *info;
        extra.suggestedBindings = bindings.data();
        extra.countSuggestedBindings = static_cast<uint32_t>(bindings.size());
        if (api->suggest(instance, &extra) == XR_SUCCESS) return XR_SUCCESS;
    }
    // Runtimes may reject extra bindings. Always allow UEVR's original list.
    return api->suggest(instance, info);
}
XrResult XRAPI_CALL createSession(XrInstance instance, const XrSessionCreateInfo* info, XrSession* out) {
    auto api = lookup(instance);
    if (!api) return XR_ERROR_HANDLE_INVALID;
    auto result = api->createSession(instance, info, out);
    if (result == XR_SUCCESS) { std::lock_guard guard(stateLock); sessions[*out] = Session{api}; }
    return result;
}
XrResult XRAPI_CALL destroySession(XrSession session) {
    auto api = owner(session);
    if (!api) return XR_ERROR_HANDLE_INVALID;
    auto result = api->destroySession(session);
    if (result == XR_SUCCESS) { std::lock_guard guard(stateLock); sessions.erase(session); }
    return result;
}
XrResult XRAPI_CALL attach(XrSession session, const XrSessionActionSetsAttachInfo* info) {
    auto api = owner(session);
    if (!api) return XR_ERROR_HANDLE_INVALID;
    auto result = api->attach(session, info);
    if (result == XR_SUCCESS) {
        std::lock_guard guard(stateLock);
        for (uint32_t i = 0; i < info->countActionSets; ++i)
            if (info->actionSets[i] == api->inputs.set) sessions.at(session).attached = true;
    }
    return result;
}
float readAxis(const InstancePtr& api, XrSession session, XrPath hand, XrAction action) {
    if (!action) return -1;
    XrActionStateGetInfo get{XR_TYPE_ACTION_STATE_GET_INFO, nullptr, action, hand};
    XrActionStateFloat value{XR_TYPE_ACTION_STATE_FLOAT};
    return api->readFloat(session, &get, &value) == XR_SUCCESS && value.isActive &&
        std::isfinite(value.currentState) && value.currentState >= 0 && value.currentState <= 1
        ? value.currentState : -1;
}
int readContact(const InstancePtr& api, XrSession session, XrPath hand, XrAction action) {
    if (!action) return -1;
    XrActionStateGetInfo get{XR_TYPE_ACTION_STATE_GET_INFO, nullptr, action, hand};
    XrActionStateBoolean value{XR_TYPE_ACTION_STATE_BOOLEAN};
    if (api->readBool(session, &get, &value) != XR_SUCCESS || !value.isActive) return -1;
    return value.currentState ? 1 : 0;
}
XrResult XRAPI_CALL sync(XrSession session, const XrActionsSyncInfo* info) {
    auto api = owner(session);
    if (!api) return XR_ERROR_HANDLE_INVALID;
    auto result = api->sync(session, info);
    Actions inputs;
    {
        std::lock_guard guard(stateLock);
        auto it = sessions.find(session);
        if (it == sessions.end() || !it->second.attached) return result;
        inputs = api->inputs;
    }
    std::array<HandState,2> samples{};
    if (result == XR_SUCCESS) {
        for (unsigned side = 0; side < 2; ++side) {
            auto hand = inputs.hands[side];
            bool active = false;
            for (uint32_t i = 0; i < info->countActiveActionSets; ++i) {
                const auto& set = info->activeActionSets[i];
                active |= set.actionSet == inputs.set && (!set.subactionPath || set.subactionPath == hand);
            }
            if (active) samples[side] = {readAxis(api, session, hand, inputs.handles[0]),
                readContact(api, session, hand, inputs.handles[1]), readAxis(api, session, hand, inputs.handles[2])};
        }
    }
    std::lock_guard guard(stateLock);
    auto it = sessions.find(session);
    if (it != sessions.end()) {
        it->second.hands = samples;
        it->second.updated = GetTickCount64();
    }
    return result;
}
XrResult XRAPI_CALL destroy(XrInstance instance) {
    auto api = lookup(instance);
    if (!api) return XR_ERROR_HANDLE_INVALID;
    auto result = api->destroy(instance);
    if (result == XR_SUCCESS) {
        std::lock_guard guard(stateLock);
        for (auto it = actionSets.begin(); it != actionSets.end();)
            if (it->second == api) it = actionSets.erase(it); else ++it;
        for (auto it = sessions.begin(); it != sessions.end();)
            if (it->second.owner == api) it = sessions.erase(it); else ++it;
        instances.erase(instance);
    }
    return result;
}
XrResult XRAPI_CALL getProc(XrInstance instance, const char* name, PFN_xrVoidFunction* out) {
    if (!name || !out) return XR_ERROR_VALIDATION_FAILURE;
    if (!std::strcmp(name, "xrGetInstanceProcAddr")) {
        *out = reinterpret_cast<PFN_xrVoidFunction>(getProc);
        return XR_SUCCESS;
    }
    auto api = lookup(instance);
    if (!api) { *out = nullptr; return XR_ERROR_HANDLE_INVALID; }
    auto result = api->next(instance, name, out);
    if (result != XR_SUCCESS || !*out) return result;
#define ROUTE(xrName, fn) if (!std::strcmp(name, #xrName)) *out = reinterpret_cast<PFN_xrVoidFunction>(fn)
    ROUTE(xrCreateActionSet, createSet);
    else ROUTE(xrDestroyActionSet, destroySet);
    else ROUTE(xrSuggestInteractionProfileBindings, suggest);
    else ROUTE(xrCreateSession, createSession);
    else ROUTE(xrDestroySession, destroySession);
    else ROUTE(xrAttachSessionActionSets, attach);
    else ROUTE(xrSyncActions, sync);
    else ROUTE(xrDestroyInstance, destroy);
#undef ROUTE
    return result;
}
XrResult XRAPI_CALL create(const XrInstanceCreateInfo* info, const XrApiLayerCreateInfo* layer, XrInstance* out) {
    if (!info || !out || !layer || !layer->nextInfo) return XR_ERROR_INITIALIZATION_FAILED;
    auto chain = layer->nextInfo;
    auto forward = *layer;
    forward.nextInfo = chain->next;
    if (!chain->nextCreateApiLayerInstance || !chain->nextGetInstanceProcAddr) return XR_ERROR_INITIALIZATION_FAILED;
    auto result = chain->nextCreateApiLayerInstance(info, &forward, out);
    if (result != XR_SUCCESS) return result;
    auto api = std::make_shared<Instance>();
    api->next = chain->nextGetInstanceProcAddr;
    auto resolve = [&](const char* name, auto& slot) {
        PFN_xrVoidFunction fn{};
        api->next(*out, name, &fn);
        slot = reinterpret_cast<std::decay_t<decltype(slot)>>(fn);
    };
    resolve("xrCreateAction", api->createAction);
    resolve("xrStringToPath", api->path);
    resolve("xrCreateActionSet", api->createSet);
    resolve("xrDestroyActionSet", api->destroySet);
    resolve("xrSuggestInteractionProfileBindings", api->suggest);
    resolve("xrCreateSession", api->createSession);
    resolve("xrDestroySession", api->destroySession);
    resolve("xrAttachSessionActionSets", api->attach);
    resolve("xrSyncActions", api->sync);
    resolve("xrGetActionStateFloat", api->readFloat);
    resolve("xrGetActionStateBoolean", api->readBool);
    resolve("xrDestroyInstance", api->destroy);
    std::lock_guard guard(stateLock);
    instances[*out] = api;
    return XR_SUCCESS;
}
}

extern "C" __declspec(dllexport) bool __cdecl GothicVRReadControllerActions(void* handle, unsigned side,
    float* trigger, int* touch, float* squeeze) {
    if (side > 1 || !trigger || !touch || !squeeze) return false;
    *trigger = *squeeze = -1; *touch = -1;
    std::lock_guard guard(stateLock);
    auto it = sessions.find(reinterpret_cast<XrSession>(handle));
    if (it == sessions.end() || !it->second.attached || GetTickCount64() - it->second.updated > 240) return false;
    const auto& hand = it->second.hands[side];
    *trigger = hand.trigger; *touch = hand.touch; *squeeze = hand.squeeze;
    return *trigger >= 0 || *touch >= 0 || *squeeze >= 0;
}

extern "C" __declspec(dllexport) XrResult XRAPI_CALL xrNegotiateLoaderApiLayerInterface(
    const XrNegotiateLoaderInfo* loader, const char* name, XrNegotiateApiLayerRequest* request) {
    if (!loader || !name || std::strcmp(name, layerName) || !request ||
        loader->structType != XR_LOADER_INTERFACE_STRUCT_LOADER_INFO || loader->structVersion != 1 ||
        loader->structSize != sizeof(*loader) || request->structType != XR_LOADER_INTERFACE_STRUCT_API_LAYER_REQUEST ||
        request->structVersion != 1 || request->structSize != sizeof(*request) ||
        loader->minInterfaceVersion > 1 || loader->maxInterfaceVersion < 1 ||
        loader->minApiVersion > XR_MAKE_VERSION(1,0,0) || loader->maxApiVersion < XR_MAKE_VERSION(1,0,0))
        return XR_ERROR_INITIALIZATION_FAILED;
    request->layerInterfaceVersion = 1;
    request->layerApiVersion = XR_MAKE_VERSION(1,0,0);
    request->getInstanceProcAddr = getProc;
    request->createApiLayerInstance = create;
    return XR_SUCCESS;
}
