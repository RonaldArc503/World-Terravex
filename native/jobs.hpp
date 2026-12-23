#pragma once

// Compile an ordered list of viable jobs from one town's shared ledger.
// No destination is reserved here. The first reachable choice still wins
// in resident order, including after a failed survey or route.
namespace jobs {
using cards::Buffer;
enum Header { Homes, Fields, Depot, Population, Specialty, Grain, Seeds,
              Capacity, Granary, CanReap, SupplyBase, ImportWood, ImportStone,
              WoodLimit, StoneLimit, HeaderSize };
enum House { Stage, Builder, Timber, Rock, BillWood, BillStone,
             NeedWood, NeedStone, Beds, HouseSize };
enum List { Builders, SupplyStone, SupplyWood, StoreWood, StoreStone, Farms, End };
enum Good { Fruit=1, Wood=2, Stone=3 };
constexpr int field_size=2, carrier_size=4;
constexpr int max_length=1<<20;

int64_t choose(void *list) {
    if(cards::formats[cards::list_type].length(list)!=3) return -1;
    Buffer data(list,0,cards::int_type), supplies(list,1,array_type), out(list,2,cards::int_type);
    if(data.len<HeaderSize || supplies.len<=0) return -1;
    const auto *v=cards::ints_in(&data.value,0);
    if(!v) return -1;
    const int n=v[Homes], fields=v[Fields], depot=v[Depot], base=v[SupplyBase];
    if(n<0 || n>max_length || fields<0 || fields>max_length || depot< -1 || depot>=n ||
       base<2 || supplies.len-base!=3*(n+1)) return -1;
    const int offset=HeaderSize+HouseSize*n+field_size*fields;
    if(data.len<offset || (data.len-offset)%carrier_size || out.len!=11+11*n+2*fields) return -1;
    const auto *incoming=read_index(&supplies.value,0);
    auto *orders=cards::ints_out(&out.value,0);
    if(!incoming || !orders) return -1;
    incoming+=base;
    const auto *houses=v+HeaderSize, *plots=houses+HouseSize*n;
    // Two scratch entries per source at the end of the output. Reservations
    // reduce the available stack but do not make space before collection.
    auto *free=orders+out.len-2*n;
    int64_t beds=0, bags=v[Seeds], expected=v[Grain];
    int pos=End+1;
    orders[Builders]=pos;
    for(int i=0;i<n;++i) {
        const auto *h=houses+i*HouseSize;
        beds+=h[Beds];
        free[2*i]=h[Timber];
        free[2*i+1]=h[Rock];
        if(h[Stage]>=0 && h[Stage]<4 && h[Builder]==-1 &&
           h[Timber]>=h[BillWood] && h[Rock]>=h[BillStone]) orders[pos++]=i;
    }
    for(int j=offset;j<data.len;j+=carrier_size) {
        const int task=v[j], index=v[j+1];
        if(task==amber::tasks::Wood || task==amber::tasks::Stone) {
            if(index<0 || index>=n || v[j+2]<0) return -1;
            auto &left=free[2*index+int(task==amber::tasks::Stone)];
            left=left>v[j+2] ? left-v[j+2] : 0;
        }
        if(task>=amber::tasks::Meet) continue;
        if(task==amber::tasks::Seed) --bags;
        if(task==amber::tasks::Reap) {
            if(index<0 || index>=fields) return -1;
            expected+=int64_t(plots[field_size*index+1])-1;
        } else expected+=v[j+3];
    }
    // Deliver stone first, replenish the depot in the opposite order.
    for(int k=1;k>=0;--k) {
        orders[SupplyWood-k]=pos;
        if(depot>=0 && free[2*depot+k]<=0) continue;
        for(int i=0;i<n;++i) {
            const auto *h=houses+i*HouseSize;
            if(h[Stage]<0 || h[Stage]==4 || h[NeedWood+k]<=0) continue;
            double missing=h[NeedWood+k]-incoming[3*(i+1)+1+k];
            if(depot<0 && i==n-1) missing-=v[ImportWood+k];
            if(missing<=0) continue;
            if(depot>=0 && missing>free[2*depot+k]) missing=free[2*depot+k];
            if(!(missing>0 && missing<=2147483647.)) return -1;
            orders[pos++]=i;
            orders[pos++]=int(missing);
        }
    }
    for(int k=0;k<2;++k) {
        orders[StoreWood+k]=pos;
        if(depot<0) continue;
        const double amount=houses[depot*HouseSize+Timber+k]+incoming[3*(depot+1)+1+k]+v[ImportWood+k];
        const double space=v[WoodLimit+k]-amount;
        if(space<=0) continue;
        if(!(space<=2147483647.)) return -1;
        for(int i=0;i<n;++i) {
            if(i==depot || houses[i*HouseSize+Stage]!=4 || free[2*i+k]<=0) continue;
            orders[pos++]=i;
            orders[pos++]=free[2*i+k]<space ? free[2*i+k] : int(space);
        }
        const bool crowded=v[Population]>=24 && v[Population]>beds;
        int target=crowded ? (k ? 14 : 28) : (k ? 10 : 20);
        if(v[Specialty]==Wood+k) target+=k ? 4 : 6;
        if(amount<target) {
            orders[pos++]=-1; // survey after exhausting transfers
            orders[pos++]=int(space);
        }
    }
    orders[Farms]=pos;
    // Preserve index order. The caller rotates at resident.id % field count.
    for(int i=0;i<fields;++i) {
        const int stage=plots[field_size*i], output=plots[field_size*i+1];
        int job;
        switch(stage) {
            case 0:
                if(expected+output>int64_t(v[Capacity])-(v[Specialty]==Fruit ? 18 : 0)) continue;
                job=10; break; // plow
            case 1:
                if(bags<=0) continue;
                job=amber::tasks::Seed; break;
            case 2: job=13; break; // fill
            case 4:
                if(!v[CanReap] || expected+output-1>(v[Granary]<0 ? 12 : v[Capacity])) continue;
                job=amber::tasks::Reap; break;
            default: continue;
        }
        orders[pos++]=i;
        orders[pos++]=job;
    }
    orders[End]=pos;
    out.commit();
    return pos;
}
} // namespace jobs
