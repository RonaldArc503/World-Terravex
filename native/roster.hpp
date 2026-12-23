#pragma once

// One ordered pass over the shared resident page followed by equipment
// distribution in veteran/recruit order. Nothing mutates the simulation
// until the owner has accepted the complete list.
namespace roster {
using namespace residents;
enum Kit { Spear=1, Armor=18, Bow=4, Sword=8, Present=64, Retired=128 };
enum Supply { Spears, Suits, Bows, Swords, Kinds };
enum Header { Retirements, Veterans, Recruits, Changes, Holdings, Start=Holdings+Kinds };
constexpr int masks[Kinds]={Spear,Armor,Bow,Sword};

// The wearable kit also serves as the O(1) membership test for the
// four ordered lists in technology.gd. A replacement removes only a
// spear, which is compacted once after all the choices are made.
struct Arsenal {
    int n, ids;
    unsigned char *kit;
    int32_t *holders;
    const int32_t *total;
    int size[Kinds]{};
    int spear_end=0;
    bool changed=false;

    bool load(int k,const cards::Buffer &src) {
        if(src.len<0 || src.len>n || total[k]<src.len) return false;
        if(!src.len) return true;
        const int32_t *list=cards::ints_in(&src.value,0);
        if(!list) return false;
        for(int j=0;j<src.len;++j) {
            int id=list[j];
            if(id<0 || id>=ids || !(kit[id]&Present) || (kit[id]&masks[k])) return false;
            if(kit[id]&Retired) continue;
            kit[id]|=masks[k];
            holders[k*n+size[k]++]=id;
        }
        if(k==Spears) spear_end=size[k];
        return true;
    }

    void add(int k,int id) {
        changed=true;
        if((k==Bows || k==Swords) && (kit[id]&Spear)) {
            kit[id]&=~Spear;
            --size[Spears];
        }
        kit[id]|=masks[k];
        holders[k*n+(k==Spears ? spear_end++ : size[k])]=id;
        ++size[k];
    }

    int issue(int id,int choice) {
        if(!(kit[id]&Armor) && size[Suits]<total[Suits]) add(Suits,id);
        if(!(kit[id]&(Bow|Sword))) {
            if(choice==0 && size[Bows]<total[Bows]) add(Bows,id);
            else if(choice!=2 && size[Swords]<total[Swords] && (kit[id]&Armor)) add(Swords,id);
            else if(!(kit[id]&Spear) && size[Spears]<total[Spears]) add(Spears,id);
            else if(!(kit[id]&Spear) && size[Bows]<total[Bows]) add(Bows,id);
        }
        return kit[id]&31;
    }
};

inline int specialize(int id,int gear,int rank) {
    if(gear&Bow) return 2;
    if(rank>=3) return rank==4 ? 8 : 7;
    if(gear&Sword) return rank>=2 ? 5 : 1;
    if((gear&16) && id%3==1) return 4;
    if((gear&Spear) && id%3!=2) return 3;
    return 6;
}

int64_t choose(void *list) {
    if(formats[list_type].length(list)!=7) return -1;
    Buffer config(list,0,int_type), facts(list,1,array_type), output(list,2,int_type);
    if(config.len!=11 || facts.len<=0 || facts.len%FactCount) return -1;
    const auto *v=cards::ints_in(&config.value,0);
    const int cap=facts.len/FactCount;
    if(!v || cap>max_people || v[0]<=0 || v[0]>cap || v[1]<v[0] || v[1]>max_people) return -1;
    const int n=v[0], ids=v[1], leader=v[2];
    const bool urgent=v[3]!=0, issue=v[4]!=0;
    if(output.len!=Start+7*n) return -1;
    Columns c{cap,read_index(&facts.value,0),nullptr};
    auto *out=cards::ints_out(&output.value,0);
    // The four holder lists use the tail of the private output in place.
    // Only the membership flags are indexed by regional lifetime IDs.
    cards::Temp memory(2*n*sizeof(int)+ids);
    if(!c.facts || !out || !memory.data) return -1;
    auto *force=static_cast<int *>(memory.data);
    auto *pool=force+n;
    auto *holders=out+Start+3*n;
    auto *kit=reinterpret_cast<unsigned char *>(pool+n);
    for(int i=0;i<ids;++i) kit[i]=0;
    int adults=0, retired=0, veterans=0, candidates=0;
    bool evacuation=false;
    for(int i=0;i<n;++i) {
        const double who=c.field(Id)[i], age=c.field(Age)[i], job=c.field(Task)[i];
        if(!(who>=0 && who<ids)) return -1;
        const int id=int(who);
        if(who!=id || kit[id]) return -1;
        kit[id]=Present;
        const bool serving=c.field(Unit)[i]!=0, alert=c.field(Alert)[i]!=0, booked=c.field(Booked)[i]!=0;
        if(!serving && alert) evacuation=true;
        if(age<18) continue;
        ++adults;
        if(serving) {
            if((age>=63 || id==leader || id==v[9]) && !booked && !alert) {
                // Cancelling a lesson can change the eligibility of a later
                // resident. Preserve the sequential scan in that case.
                if(c.field(Peer)[i]>=0) return -1;
                out[Start+retired++]=id;
                kit[id]|=Retired;
            } else force[veterans++]=i;
        } else if(age<63 && !booked && !alert && !c.field(Cargo)[i] &&
                  c.field(Peer)[i]<0 && id!=leader && id!=v[9] &&
                  (urgent || (!c.field(BridgeWork)[i] && (job==0 || job==9)))) {
            pool[candidates++]=i;
        }
    }
    // Receive the percentage from the same civic rules as the fallback.
    // Returning a negative value requests a script audit for overstrength
    // rosters (which may involve active formations and reserved equipment).
    if(v[10]<0 || v[10]>100) return -1;
    const int goal=int(int64_t(adults)*v[10]/100);
    if(veterans>goal) return -1;
    int recruits=0;
    while(recruits<candidates && veterans+recruits<goal) {
        force[veterans+recruits]=pool[recruits];
        ++recruits;
    }
    // Each holder must be a distinct living member of this town. Even
    // replaced spears cannot overflow n slots: nobody gets one twice.
    Arsenal arm{n,ids,kit,holders,v+5};
    if(issue) for(int k=0;k<Kinds;++k) {
        Buffer src(list,3+k,int_type);
        if(!arm.load(k,src)) return -1;
    }
    int choice=0, changed=0;
    for(int j=0;j<veterans+recruits;++j) {
        int i=force[j], id=int(c.field(Id)[i]);
        if(!(c.field(Gear)[i]>=0 && c.field(Gear)[i]<=31)) return -1;
        const int old=int(c.field(Gear)[i]);
        const bool local=issue && (!evacuation || !old) && !c.field(Booked)[i] && !c.field(Alert)[i];
        int gear=local ? arm.issue(id,choice++%3) : old;
        const double xp=c.field(Xp)[i];
        int rank=xp>=110 ? 4 : (xp>=48 ? 3 : (xp>=22 ? 2 : int(xp>=6)));
        const int unit=specialize(id,gear,rank);
        if(j<veterans && gear==old && c.field(Rank)[i]==rank && c.field(Unit)[i]==unit) continue;
        const int at=Start+n+2*changed++;
        out[at]=id;
        out[at+1]=gear|(rank<<5)|(unit<<8);
    }
    out[Retirements]=retired;
    out[Veterans]=veterans;
    out[Recruits]=recruits;
    out[Changes]=changed;
    int pos=Start+3*n;
    for(int k=0;k<Kinds;++k) {
        out[Holdings+k]=-1;
        if(!arm.changed) continue;
        if(arm.size[k]>n) return -1;
        int begin=pos;
        const int end=k==Spears ? arm.spear_end : arm.size[k];
        for(int j=0;j<end;++j) {
            int id=holders[k*n+j];
            if(kit[id]&masks[k]) out[pos++]=id;
        }
        out[Holdings+k]=pos-begin;
    }
    output.commit();
    return changed;
}
} // namespace roster
