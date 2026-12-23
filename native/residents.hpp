#pragma once

// Persistent column storage is owned by the town, as standard Godot
// packed arrays. C++ borrows it only for the duration of a joined call.
// No object pointers, resident IDs used as subscripts or global state.
namespace residents {
using cards::Buffer;
using cards::Vec;
using cards::int_type;
using cards::vec_type;
using cards::list_type;
using cards::formats;

enum Facts {
    Id, Task, Cargo, Age, Due, Birthday, Lifespan, Walking, GoalX, GoalY,
    Rate, Pace, Booked, Peer, Unit, Alert, Plot, EdgeTick, Record,
    CellX, CellY, FaceX, FaceY, Trade, Style, Sheltered, Hit, Joined, Army, Gear,
    BridgeWork, Xp, Rank, FactCount
};
enum Hot { Travel, Appetite, Thirst, Energy, Remaining, Sample, HotCount };
constexpr int banks=amber::motion::horizon+1;
constexpr int max_people=1<<20;

struct Columns {
    int capacity;
    const double *facts;
    double *live;
    const double *field(Facts f) const {return facts+capacity*f;}
    double *column(Hot f) const {return live+capacity*f;}
    bool ordinary_duty(int i) const {
        const double task=field(Task)[i];
        return field(Joined)[i]<0 && field(Alert)[i]==0 &&
               (task==9 || task==0 || task==8 || task==7 || task==6 || task==16);
    }
};

// Stable compaction after departures. The read handles pin the old columns.
// Packed-array copy-on-write makes the output independent even when rows
// move both ways in the same operation (e.g. sorted immigration).
int remap(void *list) {
    if(formats[list_type].length(list)!=5) return -1;
    Buffer rows(list,0,int_type), facts(list,1,array_type), live(list,2,array_type),
           current(list,3,vec_type), previous(list,4,vec_type);
    const int cap=current.len;
    if(cap<=0 || cap>max_people || cap!=previous.len || rows.len<=0 || rows.len>cap ||
       facts.len!=cap*FactCount || live.len!=cap*HotCount) return -1;
    const auto *index=cards::ints_in(&rows.value,0);
    if(!index) return -1;
    for(int i=0;i<rows.len;++i) if(index[i]<-1 || index[i]>=cap) return -1;
    Buffer dst_facts(list,1,array_type), dst_live(list,2,array_type),
           dst_current(list,3,vec_type), dst_previous(list,4,vec_type);
    const auto *from=read_index(&facts.value,0), *values=read_index(&live.value,0);
    const auto *pos=static_cast<const Vec *>(cards::vec_in(&current.value,0));
    const auto *old=static_cast<const Vec *>(cards::vec_in(&previous.value,0));
    auto *to=write_index(&dst_facts.value,0), *hot=write_index(&dst_live.value,0);
    auto *now=static_cast<Vec *>(cards::vec_out(&dst_current.value,0));
    auto *before=static_cast<Vec *>(cards::vec_out(&dst_previous.value,0));
    if(!from || !values || !pos || !old || !to || !hot || !now || !before) return -1;
    for(int i=0;i<rows.len;++i) {
        const int src=index[i];
        if(src<0 || src==i) continue; // arrivals will initialise their own slots
        for(int k=0;k<FactCount*cap;k+=cap) to[i+k]=from[src+k];
        for(int k=0;k<HotCount*cap;k+=cap) hot[i+k]=values[src+k];
        now[i]=pos[src];
        before[i]=old[src];
    }
    dst_facts.commit(); dst_live.commit(); dst_current.commit(); dst_previous.commit();
    return rows.len;
}

// Both the family calendar and urban districts need the same living order.
// Return a compact event queue and the grid of reserved destinations.
int census(void *list) {
    if (formats[list_type].length(list)!=3) return -1;
    Buffer config(list,0,array_type), facts(list,1,array_type), out(list,2,array_type);
    if(config.len!=7 || facts.len<=0 || facts.len%FactCount) return -1;
    const auto *v=read_index(&config.value,0);
    const int capacity=facts.len/FactCount;
    if(!v || capacity>max_people || !(v[0]>0 && v[0]<=capacity && v[1]>=0 && v[1]<30 &&
             v[3]>=1 && v[3]<=262144 && v[4]>=1 && v[4]<=262144)) return -1;
    const int n=int(v[0]), recovery=int(v[1]), w=int(v[3]), h=int(v[4]);
    if(int64_t(w)*h>262144 || out.len!=4+n+w*h) return -1;
    Columns c{capacity,read_index(&facts.value,0),nullptr};
    auto *result=write_index(&out.value,0);
    if(!result || !c.facts) return -1;
    double *grid=result+4+n;
    for(int i=0;i<w*h;++i) grid[i]=0.;
    int events=0, practice=0, pending=0;
    for(int i=0;i<n;++i) {
        const double id=c.field(Id)[i], task=c.field(Task)[i], cargo=c.field(Cargo)[i];
        if(!(id>=0 && id<2147483648. && task>=0 && task<64 && cargo>=0 && cargo<8)) return -1;
        const double birthday=c.field(Birthday)[i], due=c.field(Due)[i];
        const bool family=due==v[2] || birthday==v[2] || birthday<0 || c.field(Age)[i]>=c.field(Lifespan)[i];
        const int flags=int(amber::tasks::carrier(int(task),int(cargo))) |
                        (int(int(id)%30==recovery)<<1) | (int(family)<<2);
        if(flags) result[4+events++]=i*8+flags;
        if(task==amber::tasks::Train) ++practice;
        if(due>0) ++pending;
        if(c.field(Walking)[i]!=0) {
            const double x=c.field(GoalX)[i]-v[5], y=c.field(GoalY)[i]-v[6];
            if(!(x>=0 && x<w && y>=0 && y<h)) return -1;
            ++grid[int(y)*w+int(x)];
        }
    }
    result[0]=n+4; result[1]=pending; result[2]=events; result[3]=practice;
    out.commit();
    return events;
}

// A ring of immutable edge predictions. The clock in each resident's
// record prevents an expired edge from following a reused ring entry.
struct Ring {
    Array data[banks];
    const double *values[banks]{};
    int lengths[banks]{};
    int acquired=0;
    bool open(void *list) {
        auto &fmt=formats[array_type];
        for(int b=0;b<banks;++b) {
            auto *slot=cards::item(list,6+b);
            if(!slot || type_of(slot)!=array_type) return false;
            fmt.read(data+b,slot);
            ++acquired;
            lengths[b]=fmt.length(data+b);
            if(lengths[b]>0) values[b]=read_index(data+b,0);
        }
        return true;
    }
    ~Ring() {
        for(int b=0;b<acquired;++b) formats[array_type].release(data+b);
    }
};

struct Step : Columns {
    int n;
    double tick;
    Ring *ring;
    Vec *current,*previous;
    int32_t *pending;
    const float *heights;
    int origin_x,origin_y,width,height;

    // Only private arithmetic runs here. The owner completes reservations
    // and arrivals on the ordered queue, preserving access to shared cells.
    enum Action { Owner, Arrive, Reserve, Interior, Waiting };
    int walk(int i) const {
        const double started=field(EdgeTick)[i];
        if(!(started>=0 && started<tick && started>tick-banks &&
             started<9007199254740992.)) return Owner;
        const int b=int(int64_t(started)%banks);
        const double pos=field(Record)[i], sample_index=column(Sample)[i];
        if(!(pos>=0 && pos<=ring->lengths[b]-stride && sample_index>=pos+header &&
             sample_index<pos+stride-2*sample) || !ring->values[b]) return Owner;
        const auto *r=ring->values[b]+int(pos);
        const auto *s=ring->values[b]+int(sample_index);
        const bool start=column(Travel)[i]==0., arrived=s[sample]>=1.;
        if(start && (arrived || sample_index!=pos+header)) return Owner;
        if((!arrived && sample_index+sample>pos+header+r[header+2]) ||
           field(Task)[i]!=r[header+3] || field(Pace)[i]!=r[4] || field(Rate)[i]!=r[8] ||
           (field(Age)[i]>=60)!=(r[7]==1.) || r[7]==2. ||
           column(Travel)[i]!=s[0] || column(Appetite)[i]!=s[4] ||
           column(Thirst)[i]!=s[5] || column(Energy)[i]!=s[6]) return Owner;
        s+=sample;
        if(!arrived && !__builtin_isfinite(s[2])) return Owner;
        if(arrived) {
            const double x=r[2]-origin_x, y=r[3]-origin_y;
            if(!(x>=0 && x<width && y>=0 && y<height)) return Owner;
            // Complete only this resident's geometry. The owner releases
            // occupied cells and diagonal corners in the original order.
            previous[i]=current[i];
            current[i]={float(r[2]),heights[int(y)*width+int(x)],float(r[3])};
            column(Travel)[i]=0.;
        } else {
            previous[i]=current[i];
            current[i]={float(s[1]),float(s[2]),float(s[3])};
            column(Travel)[i]=s[0];
        }
        column(Appetite)[i]=s[4];
        column(Thirst)[i]=s[5];
        column(Energy)[i]=s[6];
        column(Sample)[i]+=sample;
        return arrived ? Arrive : (start ? Reserve : Interior);
    }

    // While a resident is idle or waiting for the last unit of a simple
    // task there are no reservations, RNG draws or trade bonuses.
    bool wait(int i) const {
        const double task=field(Task)[i], left=column(Remaining)[i];
        if(!(task==0 && left>0) && !(left>1 && field(Walking)[i]==0 && field(Plot)[i]<0 &&
           (task==9 || task==7 || task==6 || task==16))) return false;
        if(column(Travel)[i]!=0) return false;
        const double rate=field(Rate)[i];
        previous[i]=current[i];
        column(Appetite)[i]=amber::motion::capped(column(Appetite)[i]+rate*.00118);
        column(Thirst)[i]=amber::motion::capped(column(Thirst)[i]+rate*.00148);
        const double energy=column(Energy)[i]-rate*.00084;
        column(Energy)[i]=energy>0 ? energy : 0;
        column(Remaining)[i]=left-1;
        return true;
    }
};

constexpr int chunk=1024;
void advance_chunk(void *arg,uint32_t index) {
    const auto &step=*static_cast<const Step *>(arg);
    const int first=int(index)*chunk;
    const int last=first+chunk<step.n ? first+chunk : step.n;
    for(int i=first;i<last;++i) {
        int result=0;
        if(step.field(Age)[i]>=18 && step.field(Cargo)[i]==0 &&
           (step.field(Unit)[i]==0 || step.ordinary_duty(i)) && step.field(Alert)[i]==0 &&
           step.field(Peer)[i]<0 && step.field(Booked)[i]==0) {
            result=step.walk(i);
            if(result==Step::Owner && step.wait(i)) result=Step::Waiting;
        }
        step.pending[i]=result;
    }
}

int advance(void *list) {
    if(formats[list_type].length(list)!=7+banks) return -1;
    Buffer spec(list,0,array_type), facts(list,1,array_type), live(list,2,array_type),
           current(list,3,vec_type), previous(list,4,vec_type), queue(list,5,int_type),
           heights(list,6+banks,cards::real_type);
    const int cap=current.len;
    if(spec.len!=6 || cap<=0 || cap>max_people || cap!=previous.len ||
       facts.len!=cap*FactCount || live.len!=cap*HotCount || queue.len<cap+3) return -1;
    const double *meta=read_index(&spec.value,0);
    if(!meta || !(meta[0]>=1 && meta[0]<=cap &&
       meta[2]>=-1000000 && meta[2]<=1000000 && meta[3]>=-1000000 && meta[3]<=1000000 &&
       meta[4]>=1 && meta[4]<=1000000 && meta[5]>=1 && meta[5]<=1000000 &&
       int64_t(meta[4])*int64_t(meta[5])==heights.len)) return -1;
    Ring ring;
    if(!ring.open(list)) return -1;
    Step step{{cap,read_index(&facts.value,0),write_index(&live.value,0)},int(meta[0]),meta[1],&ring,
              static_cast<Vec *>(cards::vec_out(&current.value,0)),
              static_cast<Vec *>(cards::vec_out(&previous.value,0)),cards::ints_out(&queue.value,0),
              cards::real_in(&heights.value,0),int(meta[2]),int(meta[3]),int(meta[4]),int(meta[5])};
    if(!step.facts || !step.live || !step.current || !step.previous || !step.pending || !step.heights) return -1;
    const int blocks=(step.n+chunk-1)/chunk;
    int tasks=1;
    if(blocks>=3 && pool && wait_group) {
        tasks=blocks<4 ? blocks : 4;
        int64_t group=schedule(pool,advance_chunk,&step,blocks,tasks,true,&description);
        if(group>=0) {
            const void *args[]{&group};
            invoke(wait_group,pool,args,nullptr);
        } else tasks=1;
    }
    if(tasks==1) for(int i=0;i<blocks;++i) advance_chunk(&step,i);
    int pending=0,walked=0,waited=0;
    for(int i=0;i<step.n;++i) {
        const int action=step.pending[i];
        if(action==Step::Interior) ++walked;
        else if(action==Step::Waiting) ++waited;
        else step.pending[pending++]=(i<<2)|action;
    }
    step.pending[cap]=walked;
    step.pending[cap+1]=waited;
    step.pending[cap+2]=tasks;
    live.commit(); current.commit(); previous.commit(); queue.commit();
    return pending;
}
} // namespace residents
