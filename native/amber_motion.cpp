// Win64, standard single-precision Godot 4.6. No engine objects are touched
// by the group tasks. The incoming packed array is copied on first write.
#include "gdextension_interface.h"
#include "decision.hpp"
#include "population.hpp"
#include "stride.hpp"

namespace {
constexpr auto array_type = GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT64_ARRAY;
constexpr auto name_type = GDEXTENSION_VARIANT_TYPE_STRING_NAME;
constexpr auto string_type = GDEXTENSION_VARIANT_TYPE_STRING;
constexpr int header = 14, sample = 7, horizon = 10;
constexpr int stride = header + sample * (1 + horizon);
constexpr int chunk_size = 48;

struct Group {
    double *data;
    int count;
};

void work(void *ptr, uint32_t task) {
    const Group &group = *static_cast<Group *>(ptr);
    const int first = int(task) * chunk_size;
    int end = first + chunk_size;
    if (end > group.count) end = group.count;
    for (int i = first; i < end; ++i) amber::forecast(group.data + i * stride);
}

// C ABI glue. These sizes come from Godot --dump-extension-api, float_64.
struct alignas(8) Name { unsigned char bytes[8]; };
struct alignas(8) String { unsigned char bytes[8]; };
struct alignas(8) Array { unsigned char bytes[16]; };
GDExtensionClassLibraryPtr library;
GDExtensionInterfaceGetProcAddress resolve;
GDExtensionInterfaceStringNameNewWithLatin1Chars name_init;
GDExtensionInterfacePackedFloat64ArrayOperatorIndex write_index;
GDExtensionInterfaceWorkerThreadPoolAddNativeGroupTask schedule;
GDExtensionInterfaceObjectMethodBindPtrcall invoke;
GDExtensionInterfaceVariantGetType type_of;
GDExtensionInterfaceVariantDestroy destroy_variant;
GDExtensionPtrDestructor free_name, free_string, free_array;
GDExtensionPtrConstructor copy_array;
enum class Operation { Forecast, Orders, Census, Supplies, Crowd, Scatter, Demography, Residents, Remap, Visible, Sites, Jobs, Arrivals, Roster, Navigation, Contingents, Survey };
Operation ops[]{ Operation::Forecast, Operation::Orders, Operation::Census, Operation::Supplies, Operation::Crowd, Operation::Scatter, Operation::Demography, Operation::Residents, Operation::Remap, Operation::Visible, Operation::Sites, Operation::Jobs, Operation::Arrivals, Operation::Roster, Operation::Navigation, Operation::Contingents, Operation::Survey };
GDExtensionPtrBuiltInMethod array_size, array_resize;
GDExtensionInterfacePackedFloat64ArrayOperatorIndexConst read_index;
GDExtensionVariantFromTypeConstructorFunc pack_int;
GDExtensionTypeFromVariantConstructorFunc unpack;
GDExtensionVariantFromTypeConstructorFunc pack;
GDExtensionObjectPtr pool;
GDExtensionMethodBindPtr wait_group;
String description;
Name class_name;
bool registered;

template<class T> T api(const char *key) { return reinterpret_cast<T>(resolve(key)); }
struct LocalName : Name {
    explicit LocalName(const char *s) { name_init(this, s, false); }
    ~LocalName() { free_name(this); }
};

#include "crowd.hpp"

#include "residents.hpp"
#include "visible.hpp"
#include "sites.hpp"
#include "jobs.hpp"
void calculate(void *array);
#include "arrivals.hpp"
#include "roster.hpp"
#include "navigation.hpp"
#include "contingents.hpp"
#include "survey.hpp"

bool is_list(Operation op) { return op>=Operation::Crowd; }

int64_t run_list(Operation op,void *list) {
    switch(op) {
        case Operation::Crowd: return cards::project(list);
        case Operation::Scatter: return cards::scatter(list);
        case Operation::Demography: return residents::census(list);
        case Operation::Residents: return residents::advance(list);
        case Operation::Remap: return residents::remap(list);
        case Operation::Visible: return visible::gather(list);
        case Operation::Sites: return sites::choose(list);
        case Operation::Jobs: return jobs::choose(list);
        case Operation::Arrivals: return arrivals::choose(list);
        case Operation::Roster: return roster::choose(list);
        case Operation::Navigation: return navigation::choose(list);
        case Operation::Contingents: return contingents::choose(list);
        case Operation::Survey: return survey::choose(list);
        default: return -1;
    }
}

void calculate(void *array) {
    int64_t size = 0;
    array_size(array, nullptr, &size, 0);
    if (size <= 0 || size % stride || size / stride > 1000000) return;
    Group group{write_index(array, 0), int(size / stride)};
    if (!group.data) return;
    int chunks = (group.count + chunk_size - 1) / chunk_size;
    int tasks = 1;
    if (chunks >= 3 && pool && wait_group) {
        tasks = chunks < 4 ? chunks : 4;
        int64_t id = schedule(pool, work, &group, chunks, tasks, true, &description);
        if (id >= 0) {
            const void *args[]{&id};
            invoke(wait_group, pool, args, nullptr);
        } else tasks = 1;
    }
    if (tasks == 1) for (int i = 0; i < chunks; ++i) work(&group, i);
    // Coordinates in the initial sample are not consumed. Use the first
    // unused slot to publish the number of scheduled workers for diagnostics.
    group.data[header+1] = tasks;
}

int64_t evaluate_orders(const void *array) {
    int64_t size=0;
    array_size(const_cast<void *>(array), nullptr, &size, 0);
    return size==amber::order_fields ? amber::orders(read_index(array,0)) : 0;
}

void dispatch(Operation op, void *array) {
    if (op==Operation::Forecast) { calculate(array); return; }
    int64_t size=0;
    array_size(array, nullptr, &size, 0);
    const bool census = op==Operation::Census;
    const int header_size=census ? 4 : 2;
    const int width=census ? 3 : 5;
    if (size<header_size || size>5000000 || (size-header_size)%width) return;
    const auto *input=read_index(array,0);
    if (!(input[0]>=0 && input[0]<=2000000)) return;
    if (census && !(input[1]>=0 && input[1]<30)) return;
    const int count=int((size-header_size)/width);
    const int capacity=int(input[0]);
    const int slot=census ? int(input[1]) : 0;
    const int64_t expanded=size+(census ? capacity : (capacity+1)*3);
    const void *args[]{&expanded};
    int64_t error=0;
    array_resize(array,args,&error,1);
    if (error) return;
    double *output=write_index(array,0);
    if (!output) return;
    if (census) amber::census(output,count,capacity,slot);
    else amber::supplies(output,count,capacity);
}

void call(void *userdata, GDExtensionClassInstancePtr, const GDExtensionConstVariantPtr *args,
          GDExtensionInt count, GDExtensionVariantPtr result, GDExtensionCallError *error) {
    const auto operation=*static_cast<Operation *>(userdata);
    auto type=is_list(operation) ? cards::list_type : array_type;
    if (count != 1 || type_of(args[0]) != type) {
        error->error = count > 1 ? GDEXTENSION_CALL_ERROR_TOO_MANY_ARGUMENTS :
            (count < 1 ? GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS : GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT);
        error->argument = 0;
        error->expected = count == 1 ? int(type) : 1;
        return;
    }
    Array data;
    if (is_list(operation)) {
        auto &format=cards::formats[cards::list_type];
        format.read(&data,const_cast<void *>(args[0]));
        int64_t result_code=run_list(operation,&data);
        format.release(&data);
        destroy_variant(result);
        pack_int(result,&result_code);
        error->error=GDEXTENSION_CALL_OK;
        return;
    }
    unpack(&data, const_cast<void *>(args[0]));
    const auto op=*static_cast<Operation *>(userdata);
    destroy_variant(result);
    if (op==Operation::Orders) {
        int64_t answer=evaluate_orders(&data);
        pack_int(result, &answer);
    } else {
        dispatch(op,&data);
        pack(result,&data);
    }
    free_array(&data);
    error->error = GDEXTENSION_CALL_OK;
}

void ptrcall(void *userdata, GDExtensionClassInstancePtr, const GDExtensionConstTypePtr *args, GDExtensionTypePtr result) {
    const auto op=*static_cast<Operation *>(userdata);
    if (op==Operation::Orders) {
        *static_cast<int64_t *>(result)=evaluate_orders(args[0]);
        return;
    }
    if (is_list(op)) {
        auto *list=const_cast<void *>(args[0]);
        *static_cast<int64_t *>(result)=run_list(op,list);
        return;
    }
    free_array(result);
    copy_array(result, args);
    dispatch(op,result);
}

void initialize(void *, GDExtensionInitializationLevel level) {
    if (level != GDEXTENSION_INITIALIZATION_SCENE) return;
    const auto destruct = api<GDExtensionInterfaceVariantGetPtrDestructor>("variant_get_ptr_destructor");
    free_name = destruct(name_type);
    free_string = destruct(string_type);
    free_array = destruct(array_type);
    copy_array = api<GDExtensionInterfaceVariantGetPtrConstructor>("variant_get_ptr_constructor")(array_type, 1);
    name_init = api<GDExtensionInterfaceStringNameNewWithLatin1Chars>("string_name_new_with_latin1_chars");
    name_init(&class_name, "AmberMotion", false);
    api<GDExtensionInterfaceStringNewWithLatin1Chars>("string_new_with_latin1_chars")(&description, "Trayectorias");
    LocalName parent("RefCounted"), arg("records"), size("size"), resize("resize"), empty("");
    LocalName worker("WorkerThreadPool"), wait("wait_for_group_task_completion");
    pool = api<GDExtensionInterfaceGlobalGetSingleton>("global_get_singleton")(&worker);
    wait_group = api<GDExtensionInterfaceClassdbGetMethodBind>("classdb_get_method_bind")(&worker, &wait, 1286410249);
    schedule = api<GDExtensionInterfaceWorkerThreadPoolAddNativeGroupTask>("worker_thread_pool_add_native_group_task");
    invoke = api<GDExtensionInterfaceObjectMethodBindPtrcall>("object_method_bind_ptrcall");
    type_of = api<GDExtensionInterfaceVariantGetType>("variant_get_type");
    destroy_variant = api<GDExtensionInterfaceVariantDestroy>("variant_destroy");
    write_index = api<GDExtensionInterfacePackedFloat64ArrayOperatorIndex>("packed_float64_array_operator_index");
    pack = api<GDExtensionInterfaceGetVariantFromTypeConstructor>("get_variant_from_type_constructor")(array_type);
    unpack = api<GDExtensionInterfaceGetVariantToTypeConstructor>("get_variant_to_type_constructor")(array_type);
    array_size = api<GDExtensionInterfaceVariantGetPtrBuiltinMethod>("variant_get_ptr_builtin_method")(array_type, &size, 3173160232LL);
    array_resize = api<GDExtensionInterfaceVariantGetPtrBuiltinMethod>("variant_get_ptr_builtin_method")(array_type, &resize, 848867239LL);
    read_index = api<GDExtensionInterfacePackedFloat64ArrayOperatorIndexConst>("packed_float64_array_operator_index_const");
    pack_int = api<GDExtensionInterfaceGetVariantFromTypeConstructor>("get_variant_from_type_constructor")(GDEXTENSION_VARIANT_TYPE_INT);
    GDExtensionClassCreationInfo5 info{};
    info.is_abstract = true;
    info.is_exposed = true;
    api<GDExtensionInterfaceClassdbRegisterExtensionClass5>("classdb_register_extension_class5")(library, &class_name, &parent, &info);
    String hint{};
    GDExtensionPropertyInfo input{array_type, &arg, &empty, 0, &hint, 6};
    GDExtensionPropertyInfo output{array_type, &empty, &empty, 0, &hint, 6};
    GDExtensionClassMethodArgumentMetadata meta = GDEXTENSION_METHOD_ARGUMENT_METADATA_NONE;
    GDExtensionClassMethodInfo entry{};
    entry.call_func = call;
    entry.ptrcall_func = ptrcall;
    entry.method_flags = GDEXTENSION_METHOD_FLAG_STATIC | GDEXTENSION_METHOD_FLAG_NORMAL;
    entry.has_return_value = true;
    entry.return_value_info = &output;
    entry.argument_count = 1;
    entry.arguments_info = &input;
    entry.arguments_metadata = &meta;
    cards::init();
    sites::init();
    arrivals::init();
    navigation::init();
    const char *names[]{"forecast","orders","census","supplies","crowd","scatter","demography","residents","remap_residents","visible_residents","sites","jobs","arrivals","roster","navigation","contingents","survey"};
    static_assert(sizeof(names)/sizeof(*names)==sizeof(ops)/sizeof(*ops));
    for (unsigned i=0; i<sizeof(names)/sizeof(*names); ++i) {
        LocalName method(names[i]);
        entry.name=&method;
        entry.method_userdata=&ops[i];
        input.type=is_list(ops[i]) ? cards::list_type : array_type;
        output.type=(ops[i]==Operation::Orders || is_list(ops[i])) ? GDEXTENSION_VARIANT_TYPE_INT : array_type;
        api<GDExtensionInterfaceClassdbRegisterExtensionClassMethod>("classdb_register_extension_class_method")(library, &class_name, &entry);
    }
    registered = true;
}

void shutdown(void *, GDExtensionInitializationLevel level) {
    if (level != GDEXTENSION_INITIALIZATION_SCENE || !registered) return;
    api<GDExtensionInterfaceClassdbUnregisterExtensionClass>("classdb_unregister_extension_class")(library, &class_name);
    free_string(&description);
    free_name(&class_name);
    registered = false;
}
} // namespace

extern "C" __declspec(dllexport) GDExtensionBool amber_motion_init(
        GDExtensionInterfaceGetProcAddress get, GDExtensionClassLibraryPtr handle,
        GDExtensionInitialization *init) {
    resolve = get;
    library = handle;
    if (!get("classdb_register_extension_class5")) return false;
    init->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE;
    init->initialize = initialize;
    init->deinitialize = shutdown;
    init->userdata = nullptr;
    return true;
}
