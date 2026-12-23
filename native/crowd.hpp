// Godot owns every buffer. A request is an Array containing typed packed
// arrays. Work on private copies and publish results only on success.
namespace cards {
constexpr auto list_type=GDEXTENSION_VARIANT_TYPE_ARRAY;
constexpr auto real_type=GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY;
constexpr auto vec_type=GDEXTENSION_VARIANT_TYPE_PACKED_VECTOR3_ARRAY;
constexpr auto int_type=GDEXTENSION_VARIANT_TYPE_PACKED_INT32_ARRAY;
struct Format {
    GDExtensionTypeFromVariantConstructorFunc read;
    GDExtensionVariantFromTypeConstructorFunc write;
    GDExtensionPtrDestructor release;
    GDExtensionPtrBuiltInMethod size;
    void init(GDExtensionVariantType type) {
        LocalName name("size");
        read=api<GDExtensionInterfaceGetVariantToTypeConstructor>("get_variant_to_type_constructor")(type);
        write=api<GDExtensionInterfaceGetVariantFromTypeConstructor>("get_variant_from_type_constructor")(type);
        release=api<GDExtensionInterfaceVariantGetPtrDestructor>("variant_get_ptr_destructor")(type);
        size=api<GDExtensionInterfaceVariantGetPtrBuiltinMethod>("variant_get_ptr_builtin_method")(type,&name,3173160232LL);
    }
    int length(void *a) const {
        int64_t n=0;
        size(a,nullptr,&n,0);
        return int(n);
    }
};
Format formats[GDEXTENSION_VARIANT_TYPE_VARIANT_MAX];
GDExtensionInterfaceArrayOperatorIndex item;
GDExtensionInterfacePackedVector3ArrayOperatorIndex vec_out;
GDExtensionInterfacePackedVector3ArrayOperatorIndexConst vec_in;
GDExtensionInterfacePackedInt32ArrayOperatorIndex ints_out;
GDExtensionInterfacePackedInt32ArrayOperatorIndexConst ints_in;
GDExtensionInterfacePackedFloat32ArrayOperatorIndex real_out;
GDExtensionInterfacePackedFloat32ArrayOperatorIndexConst real_in;
GDExtensionInterfaceMemAlloc2 allocate;
GDExtensionInterfaceMemFree2 release;
void init() {
    formats[list_type].init(list_type);
    formats[real_type].init(real_type);
    formats[vec_type].init(vec_type);
    formats[int_type].init(int_type);
    formats[array_type].init(array_type);
    item=api<GDExtensionInterfaceArrayOperatorIndex>("array_operator_index");
    vec_out=api<GDExtensionInterfacePackedVector3ArrayOperatorIndex>("packed_vector3_array_operator_index");
    vec_in=api<GDExtensionInterfacePackedVector3ArrayOperatorIndexConst>("packed_vector3_array_operator_index_const");
    ints_out=api<GDExtensionInterfacePackedInt32ArrayOperatorIndex>("packed_int32_array_operator_index");
    ints_in=api<GDExtensionInterfacePackedInt32ArrayOperatorIndexConst>("packed_int32_array_operator_index_const");
    real_out=api<GDExtensionInterfacePackedFloat32ArrayOperatorIndex>("packed_float32_array_operator_index");
    real_in=api<GDExtensionInterfacePackedFloat32ArrayOperatorIndexConst>("packed_float32_array_operator_index_const");
    allocate=api<GDExtensionInterfaceMemAlloc2>("mem_alloc2");
    release=api<GDExtensionInterfaceMemFree2>("mem_free2");
}
struct Buffer {
    Array value;
    void *slot;
    Format *format;
    int len;
    Buffer(void *list, int index, GDExtensionVariantType type) :
            slot(item(list,index)), format(&formats[type]), len(-1) {
        if (slot && type_of(slot)==type) {
            format->read(&value,slot);
            len=format->length(&value);
        }
    }
    void commit() {
        destroy_variant(slot);
        format->write(slot,&value);
    }
    ~Buffer(){ if (len>=0) format->release(&value); }
};
struct Temp {
    void *data;
    explicit Temp(size_t bytes) : data(allocate(bytes,false)) {}
    ~Temp(){ if(data) release(data,false); }
};
struct Vec {
    float x,y,z;
    Vec operator+(Vec b) const {return {x+b.x,y+b.y,z+b.z};}
    Vec operator-(Vec b) const {return {x-b.x,y-b.y,z-b.z};}
    Vec scale(float k) const {return {x*k,y*k,z*k};}
    float dot(Vec b) const {return x*b.x+y*b.y+z*b.z;}
};
static_assert(sizeof(Vec)==12);
struct Seat {int x,y,count;};
inline int reserve(Seat *seats,int mask,int x,int y) {
    int j=int((uint32_t(x)*73856093u ^ uint32_t(y)*19349663u) & unsigned(mask));
    while (seats[j].count && (seats[j].x!=x || seats[j].y!=y)) j=(j+1)&mask;
    seats[j].x=x; seats[j].y=y;
    return seats[j].count++;
}
// Input records contain two world positions, direction and ID, then
// cell and pose flags. Preserve the incoming order for sharing a cell.
int project(void *list) {
    if (formats[list_type].length(list)!=11) return -1;
    Buffer params(list,0,array_type), rows(list,1,vec_type), ends(list,2,vec_type),
           moves(list,3,vec_type), seen(list,4,int_type), centers(list,5,vec_type),
           info(list,6,int_type), matrices(list,7,real_type), seats(list,8,int_type),
           offsets(list,9,vec_type), palette(list,10,int_type);
    const int n=rows.len/4;
    const int capacity=ends.len;
    if (params.len!=17 || n<=0 || n>1000000 || rows.len!=n*4 || capacity<=0 ||
        moves.len!=capacity || seen.len!=capacity || centers.len<n || info.len<2*n || palette.len<1+3*n ||
        matrices.len<n*16 || seats.len<capacity || offsets.len<n+1) return -1;
    const auto *v=read_index(&params.value,0);
    if (!(v[0]>=0 && v[0]<2147483648. && v[1]>=-1 && v[1]<2147483648. &&
          v[2]>=0 && v[2]<=1 && v[3]>=0 && v[3]<128)) return -1;
    const int tick=int(v[0]), last=int(v[1]), era=int(v[3]);
    const float blend=float(v[2]), back=float(1.-v[2]);
    const Vec axis_x{float(v[4]),float(v[5]),float(v[6])};
    const Vec axis_y{float(v[7]),float(v[8]),float(v[9])};
    const auto *src=static_cast<const Vec *>(vec_in(&rows.value,0));
    const auto *spread=static_cast<const Vec *>(vec_in(&offsets.value,0));
    auto *end=static_cast<Vec *>(vec_out(&ends.value,0));
    auto *delta=static_cast<Vec *>(vec_out(&moves.value,0));
    int32_t *observed=ints_out(&seen.value,0);
    auto *at=static_cast<Vec *>(vec_out(&centers.value,0));
    auto *indices=ints_out(&info.value,0);
    auto *lookup=ints_out(&palette.value,0);
    auto *dst=real_out(&matrices.value,0);
    auto *standing=ints_out(&seats.value,0);
    int buckets=4;
    while (buckets<2*n) buckets*=2;
    Temp memory(sizeof(Seat)*buckets);
    if (!lookup || !memory.data || !src || !spread || !end || !delta || !observed || !at || !indices || !dst || !standing) return -1;
    auto *table=static_cast<Seat *>(memory.data);
    for(int i=0;i<buckets;++i) table[i].count=0;
    const bool join=v[2]==0. && last>0 && tick-last>=2 && tick-last<=3;
    // [uniform][stationary task][hair + 6*tunic][walk frame].
    // Equipped guards use their own ID. Zero denotes civilian clothing.
    constexpr int per_pose=36*5;
    int shared[8*4*per_pose]{};
    int count=0, unique=0;
    for(int i=0;i<n;++i,src+=4) {
        const Vec a=src[0], b=src[1], face=src[2], cell=src[3];
        if (!(face.z>=0 && face.z<capacity && cell.z>=0 && cell.z<16777216. &&
              cell.x>=-16777216. && cell.x<=16777216. && cell.y>=-16777216. && cell.y<=16777216.)) return -1;
        const int id=int(face.z), flags=int(cell.z);
        Vec d=b-a;
        Vec pos=a+d.scale(blend);
        if (!(flags&4) && (__builtin_fabsf(axis_x.dot(pos)+float(v[10]))>v[12] ||
                           __builtin_fabsf(axis_y.dot(pos)+float(v[11]))>v[13])) continue;
        const int seat=(flags&1) ? reserve(table,buckets-1,int(cell.x),int(cell.y)) : 0;
        if (flags&2) { standing[id]=seat; continue; }
        if (flags&8) pos=pos+Vec{-.57f,0.f,.63f};
        if (flags&16) pos.z+=.22f;
        if (seat) pos=pos+spread[seat];
        const int age=(flags>>6)&127;
        double h=1.55+.05*(id%3);
        if(age<3) h=.87;
        else if(age<18) h=.87+age*.036;
        else if(age>=60) h-=.11;
        const float height=float(h);
        const bool flip=face.x*float(v[14])+face.y*float(v[15])<0.f;
        const bool resting=d.dot(d)<.000025;
        const Vec finish=pos+d.scale(back);
        Vec start=pos-d.scale(blend);
        const Vec gap=end[id]-finish;
        if(!resting && join && observed[id]==last && gap.dot(gap)<2.25f) {
            pos=start=end[id];
            d=finish-start;
        }
        int key=id, slot=-1;
        if (flags&32) {
            const Vec step=b-a;
            const double speed=double(step.x)*step.x+double(step.z)*step.z;
            int frame=speed>.000025 ? int(((int64_t(tick)+2LL*id)/(speed>.052 ? 1 : 2))%4) : 4;
            const int style=(flags>>13)&7;
            if (style>=6) return -1;
            const int job=(flags>>16)&31;
            const int uniform=flags>>21;
            const int pose=frame!=4 ? 0 : (job==6 ? 1 : (job==7 ? 2 : (job==16 ? 3 : 0)));
            if (pose) frame=int(((int64_t(tick)+2LL*id)/2)%4);
            const int tile=frame+5*(style+6*(id%6));
            const int variant=pose+4*uniform;
            key=-1-tile-per_pose*(era+128*variant);
            int &first=shared[variant*per_pose+tile];
            if (first) slot=first-1;
            else first=unique+1;
        }
        if (slot<0) {
            slot=unique++;
            lookup[1+slot*3]=id;
            lookup[2+slot*3]=key;
            lookup[3+slot*3]=0;
        }
        observed[id]=tick;
        end[id]=finish;
        delta[id]=d;
        at[count]=pos+Vec{0.f,height*.52f,0.f};
        indices[2*count]=id;
        indices[2*count+1]=slot;
        ++lookup[3+slot*3];
        auto *m=dst+16*count++;
        m[0]=height; m[1]=0; m[2]=0; m[3]=start.x;
        m[4]=0; m[5]=height; m[6]=0; m[7]=start.y;
        m[8]=0; m[9]=0; m[10]=height; m[11]=start.z;
        const double phase=resting ? __builtin_fmod(id*2.4,v[16]) : -1.;
        m[12]=float(flip ? -(phase+2.) : phase+2.);
        m[13]=d.x; m[14]=d.y; m[15]=d.z;
    }
    lookup[0]=unique;
    palette.commit();
    ends.commit(); moves.commit(); seen.commit(); centers.commit();
    info.commit(); matrices.commit(); seats.commit();
    return count;
}

// Scatter the contiguous stream into sprite-specific MultiMesh buffers.
// Nodes, textures and the actual upload stay on the owning render thread.
struct Target {
    Array ids,data;
    int32_t *id;
    float *transform;
    int cursor,limit;
};
int scatter(void *list) {
    const int length=formats[list_type].length(list);
    if (length<6 || length>2000004 || (length&1)) return -1;
    const int groups=(length-4)/2;
    Buffer info(list,0,int_type), transforms(list,1,real_type), groups_for(list,2,int_type), offsets(list,3,int_type);
    const int n=info.len/2;
    if(n<=0 || n>1000000 || groups_for.len<=0 || groups_for.len>n || transforms.len<16*n || offsets.len!=groups) return -1;
    const auto *ids=ints_in(&info.value,0);
    const auto *src=real_in(&transforms.value,0);
    const auto *index=ints_in(&groups_for.value,0);
    const auto *base=ints_in(&offsets.value,0);
    Temp allocation(groups*sizeof(Target));
    if (!allocation.data || !ids || !src || !index || !base) return -1;
    auto *out=static_cast<Target *>(allocation.data);
    bool ok=true;
    int ready=0;
    for(int i=0;i<groups;++i){
        auto &t=out[i];
        void *a=item(list,4+2*i), *b=item(list,5+2*i);
        if(type_of(a)!=int_type || type_of(b)!=real_type) {ok=false;break;}
        formats[int_type].read(&t.ids,a);
        formats[real_type].read(&t.data,b);
        ++ready;
        t.cursor=base[i];
        t.limit=formats[int_type].length(&t.ids);
        if(t.cursor<0 || t.limit<=t.cursor || formats[real_type].length(&t.data)/16!=t.limit) {ok=false;break;}
        t.id=ints_out(&t.ids,0);
        t.transform=real_out(&t.data,0);
        if(!t.id || !t.transform){ok=false;break;}
    }
    for(int i=0;ok && i<n;++i) {
        const int slot=ids[2*i+1];
        if(slot<0 || slot>=groups_for.len || index[slot]<0 || index[slot]>=groups) {ok=false;break;}
        auto &t=out[index[slot]];
        if(t.cursor>=t.limit){ok=false;break;}
        t.id[t.cursor]=ids[2*i];
        auto *m=t.transform+16*t.cursor++;
        for(int j=0;j<16;++j) m[j]=src[i*16+j];
    }
    for(int i=0;i<ready;++i){
        auto &t=out[i];
        if(ok) {
            auto *a=item(list,4+2*i), *b=item(list,5+2*i);
            destroy_variant(a); formats[int_type].write(a,&t.ids);
            destroy_variant(b); formats[real_type].write(b,&t.data);
        }
        formats[int_type].release(&t.ids);
        formats[real_type].release(&t.data);
    }
    return ok ? n : -1;
}
} // namespace cards
