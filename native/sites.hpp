#pragma once

// Destination queries run synchronously on the settlement owner. Neighbours
// must observe earlier reservations and the exact town RNG stream.
namespace sites {
using cards::Buffer;
constexpr auto dict_type=GDEXTENSION_VARIANT_TYPE_DICTIONARY;
constexpr auto cell_type=GDEXTENSION_VARIANT_TYPE_VECTOR2I;
GDExtensionVariantFromTypeConstructorFunc cell_key;
GDExtensionTypeFromVariantConstructorFunc read_int;
GDExtensionInterfaceDictionaryOperatorIndexConst lookup;
GDExtensionPtrBuiltInMethod distance, has;
GDExtensionInterfaceVariantGetObjectInstanceId instance_id;
GDExtensionInterfaceObjectGetInstanceFromId object;
GDExtensionInterfaceObjectCastTo cast;
GDExtensionMethodBindPtr draw;
void *rng_tag;

void init() {
    cards::formats[dict_type].init(dict_type);
    cell_key=api<GDExtensionInterfaceGetVariantFromTypeConstructor>("get_variant_from_type_constructor")(cell_type);
    read_int=api<GDExtensionInterfaceGetVariantToTypeConstructor>("get_variant_to_type_constructor")(GDEXTENSION_VARIANT_TYPE_INT);
    lookup=api<GDExtensionInterfaceDictionaryOperatorIndexConst>("dictionary_operator_index_const");
    LocalName length("distance_to"), contains("has"), rng("RandomNumberGenerator"), range("randi_range");
    auto builtin=api<GDExtensionInterfaceVariantGetPtrBuiltinMethod>("variant_get_ptr_builtin_method");
    distance=builtin(cell_type,&length,707501214);
    has=builtin(dict_type,&contains,3680194679LL);
    instance_id=api<GDExtensionInterfaceVariantGetObjectInstanceId>("variant_get_object_instance_id");
    object=api<GDExtensionInterfaceObjectGetInstanceFromId>("object_get_instance_from_id");
    cast=api<GDExtensionInterfaceObjectCastTo>("object_cast_to");
    rng_tag=api<GDExtensionInterfaceClassdbGetClassTag>("classdb_get_class_tag")(&rng);
    draw=api<GDExtensionInterfaceClassdbGetMethodBind>("classdb_get_method_bind")(&rng,&range,50157827);
}

struct Cell {int32_t x,y;};
struct Key {
    alignas(8) unsigned char data[24]; // Godot float_64 Variant
    explicit Key(Cell c) {cell_key(data,&c);}
    ~Key() {destroy_variant(data);}
    bool present(void *map) const {
        GDExtensionBool found=0;
        const void *args[]{data};
        has(map,args,&found,1);
        return found!=0;
    }
};
// Use Godot's Vector2i implementation to retain the same precision and ties.
inline double metres(Cell a,Cell b) {
    const void *args[]{&b};
    double result=0;
    distance(&a,args,&result,1);
    return result;
}

enum { Stroll, Meal, Water };
constexpr int invalid=-2, none=-1, header_size=15;
struct Grid {
    int x,y,w,h;
    const int32_t *regions,*occupied;
    const float *costs;
    const double *incoming;
    void *obstacles,*arrivals;
    int region;
    int index(Cell c) const {
        const int u=c.x-x, v=c.y-y;
        return u<0 || v<0 || u>=w || v>=h ? none : v*w+u;
    }
    double busy(int i,const Key &key) const {
        int64_t extra=0;
        if(key.present(arrivals)) {
            auto entry=lookup(arrivals,key.data);
            if(entry && type_of(entry)==GDEXTENSION_VARIANT_TYPE_INT) read_int(&extra,entry);
        }
        return double(occupied[i])+incoming[i]+double(extra);
    }
    bool candidate(Cell c,double &cost) const {
        int i=index(c);
        if(i<0 || regions[i]!=region || costs[i]<=0.f) return false;
        Key key(c);
        if(key.present(obstacles)) return false;
        cost=busy(i,key);
        return true;
    }
    int neighbour(Cell center,int start,Cell &best,double &least) const {
        constexpr Cell ring[]={{-1,0},{0,-1},{1,0},{0,1},{-1,-1},{1,1},{-1,1},{1,-1}};
        int winner=none;
        least=999999;
        for(int j=0;j<8;++j) {
            Cell d=ring[(start+j)&7], c{center.x+d.x,center.y+d.y};
            double score;
            if(!candidate(c,score) || score>=least) continue;
            best=c;
            winner=index(c);
            least=score;
            if(!score) break;
        }
        return winner;
    }
};

inline int offset(void *rng) {
    const int64_t lo=-6, hi=6;
    const void *args[]{&lo,&hi};
    int64_t result=0;
    invoke(draw,rng,args,&result);
    return int(result);
}

// Return a flat navigation index, -1 if no candidate exists, or -2 for
// fallback. Complete validation before consuming any random values.
int64_t choose(void *list) {
    if(!has || !distance || cards::formats[cards::list_type].length(list)!=8) return invalid;
    Buffer request(list,0,cards::int_type), regions(list,1,cards::int_type),
           costs(list,2,cards::real_type), occupied(list,3,cards::int_type),
           incoming(list,4,array_type), obstacles(list,5,dict_type), arrivals(list,6,dict_type);
    if(request.len<header_size || request.len>1000000 || (request.len-header_size)%2 ||
       obstacles.len<0 || arrivals.len<0) return invalid;
    const auto *r=cards::ints_in(&request.value,0);
    if(!r || r[0]<Stroll || r[0]>Water || r[3]<1 || r[4]<1 || r[5]<0 || r[10]<0 || r[10]>=8)
        return invalid;
    const int64_t cells=int64_t(r[3])*r[4];
    if(cells>262144 || cells!=regions.len || cells!=costs.len || cells!=occupied.len ||
       cells+r[5]!=incoming.len) return invalid;
    for(int i=1;i<request.len;++i) if(r[i]<-1000000 || r[i]>1000000) return invalid;
    const auto *arrival_data=read_index(&incoming.value,0);
    if(!arrival_data) return invalid;
    Grid grid{r[1],r[2],r[3],r[4],cards::ints_in(&regions.value,0),cards::ints_in(&occupied.value,0),
              cards::real_in(&costs.value,0),arrival_data+r[5],&obstacles.value,&arrivals.value,0};
    const Cell store{r[6],r[7]}, origin{r[8],r[9]}, focus{r[11],r[12]}, field{r[13],r[14]};
    const int store_index=grid.index(store);
    if(store_index<0 || !grid.regions || !grid.occupied || !grid.costs) return invalid;
    grid.region=grid.regions[store_index];
    Cell best{};
    double load=0;
    if(r[0]==Meal) return grid.neighbour(focus,r[10],best,load);
    double lowest=__builtin_huge_val();
    if(r[0]==Water) {
        int winner=grid.index(focus);
        if(winner<0) return invalid;
        auto score_water=[&](Cell cell,double busy) {
            double score=metres(origin,cell)+5.*busy;
            if(field.x!=999 || field.y!=999) score+=metres(field,cell);
            return score;
        };
        lowest=score_water(focus,grid.busy(winner,Key(focus)));
        for(int j=header_size;j<request.len;j+=2) {
            int i=grid.neighbour({r[j],r[j+1]},r[10],best,load);
            if(i<0) continue;
            const double score=score_water(best,load);
            if(score<lowest) {lowest=score; winner=i;}
        }
        return winner;
    }
    auto arg=cards::item(list,7);
    if(!arg || type_of(arg)!=GDEXTENSION_VARIANT_TYPE_OBJECT || !rng_tag || !draw) return invalid;
    auto rng=object(instance_id(arg));
    if(!rng || !cast(rng,rng_tag)) return invalid;
    int winner=none;
    for(int j=0;j<12;++j) {
        // Both draws are unconditional, including rejected map-edge cells.
        const int dx=offset(rng);
        const int dy=offset(rng);
        Cell c{focus.x+dx,focus.y+dy};
        if(!grid.candidate(c,load)) continue;
        const double penalty=6.-metres(c,store);
        const double score=12.*load+.08*metres(origin,c)+(penalty>0. ? penalty : 0.);
        if(score<lowest) {lowest=score; winner=grid.index(c);}
    }
    return winner;
}
} // namespace sites
