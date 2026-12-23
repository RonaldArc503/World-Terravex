#pragma once

// Prepare the next edge once the owner has committed each arrival, in
// order. Only read Godot dictionaries here. Worker threads see the same
// flat forecast records used by the scalar and mixed-age paths.
namespace arrivals {
using namespace residents;
constexpr auto byte_type=GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY;
GDExtensionInterfacePackedByteArrayOperatorIndexConst bytes;
GDExtensionTypeFromVariantConstructorFunc number;
void init() {
    cards::formats[byte_type].init(byte_type);
    bytes=api<GDExtensionInterfacePackedByteArrayOperatorIndexConst>("packed_byte_array_operator_index_const");
    number=api<GDExtensionInterfaceGetVariantToTypeConstructor>("get_variant_to_type_constructor")(GDEXTENSION_VARIANT_TYPE_FLOAT);
}

// Missing patches use the usual procedural height generator at the point
// of consumption, just like a forecast built by Motion.push.
bool patch(void *map,sites::Cell cell,double *out) {
    sites::Key key(cell);
    if(!key.present(map)) return false;
    const auto *v=sites::lookup(map,key.data);
    if(!v || type_of(v)!=array_type) return false;
    Array data;
    auto &fmt=formats[array_type];
    fmt.read(&data,const_cast<void *>(v));
    const double *values=fmt.length(&data)==4 ? read_index(&data,0) : nullptr;
    if(values) for(int i=0;i<4;++i) out[i]=values[i];
    fmt.release(&data);
    return values!=nullptr;
}

int64_t choose(void *list) {
    if(formats[list_type].length(list)!=10 || !bytes || !number) return -1;
    Buffer spec(list,0,int_type), facts(list,1,array_type), live(list,2,array_type),
           bank(list,3,byte_type), heights(list,4,cards::real_type),
           paved(list,5,sites::dict_type), slow(list,6,sites::dict_type),
           patches(list,7,sites::dict_type), records(list,8,array_type), slots(list,9,int_type);
    if(spec.len!=6 || facts.len<=0 || facts.len%FactCount || live.len<=0 ||
       heights.len<=0 || heights.len!=bank.len || paved.len<0 || slow.len<0 || patches.len<0 ||
       records.len<=0 || records.len%stride || slots.len<=0 || slots.len%4) return -1;
    const auto *meta=cards::ints_in(&spec.value,0);
    const int cap=facts.len/FactCount;
    if(!meta || cap>max_people || live.len!=cap*HotCount || meta[0]<-1000000 || meta[0]>1000000 ||
       meta[1]<-1000000 || meta[1]>1000000 || meta[2]<1 || meta[3]<1 ||
       int64_t(meta[2])*meta[3]!=heights.len || meta[4]<1 || meta[4]>slots.len/4 ||
       meta[4]>cap || records.len/stride>max_people) return -1;
    const auto *jobs=cards::ints_in(&slots.value,0);
    const auto *surface=bytes(&bank.value,0);
    const auto *levels=cards::real_in(&heights.value,0);
    const auto *attrs=read_index(&facts.value,0);
    const auto *values=read_index(&live.value,0);
    auto *out=write_index(&records.value,0);
    if(!jobs || !surface || !levels || !attrs || !values || !out) return -1;
    auto index=[&](sites::Cell cell) {
        int64_t x=int64_t(cell.x)-meta[0], y=int64_t(cell.y)-meta[1];
        return x>=0 && y>=0 && x<meta[2] && y<meta[3] ? int(y*meta[2]+x) : -1;
    };
    for(int j=0;j<meta[4];++j,jobs+=4) {
        const int i=jobs[0], base=jobs[1];
        if(i<0 || i>=cap || base<0 || base%stride || base>records.len-stride) return -1;
        const auto f=[&](Facts k) {return attrs[cap*k+i];};
        const auto hot=[&](Hot k) {return values[cap*k+i];};
        // A later order may have released a previously staged walk.
        if(f(Record)!=base || f(EdgeTick)!=meta[5]) continue;
        if(!(f(CellX)>=-1000000 && f(CellX)<=1000000 && f(CellY)>=-1000000 && f(CellY)<=1000000)) return -1;
        sites::Cell a{int(f(CellX)),int(f(CellY))}, b{jobs[2],jobs[3]};
        const int from=index(a), to=index(b);
        if(from<0 || to<0) return -1;
        auto *r=out+base;
        r[0]=a.x; r[1]=a.y; r[2]=b.x; r[3]=b.y;
        r[4]=f(Pace);
        sites::Key dest(b);
        r[5]=dest.present(&paved.value) ? 1. : 0.;
        r[6]=1.;
        if(slow.len && dest.present(&slow.value)) {
            const auto *v=sites::lookup(&slow.value,dest.data);
            if(v && type_of(v)==GDEXTENSION_VARIANT_TYPE_FLOAT) number(r+6,const_cast<void *>(v));
        }
        r[7]=f(Age)>=60 ? 1. : 0.;
        r[8]=f(Rate);
        if(surface[from]==0 || surface[to]==0) {
            r[9]=2.; r[10]=levels[from]; r[11]=levels[to];
        } else if(patches.len && patch(&patches.value,{a.x<b.x?a.x:b.x,a.y<b.y?a.y:b.y},r+10)) {
            r[9]=1.;
        }
        r[header]=hot(Travel);
        r[header+3]=f(Task);
        r[header+4]=hot(Appetite);
        r[header+5]=hot(Thirst);
        r[header+6]=hot(Energy);
    }
    calculate(&records.value);
    records.commit();
    return meta[4];
}
} // namespace arrivals
