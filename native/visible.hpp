#pragma once

// Read the published resident columns directly. No object calls, transforms
// or rendering APIs here. The same projection code clips each sprite using
// the actual camera when the frame is presented.
namespace visible {
using namespace residents;
enum Job { Idle=0, Eat=6, Drink=7, Roam=9, Fill=13, Grain=16, Meet=22,
           March=26, Withdraw=27, Sail=28, Train=30, Grind=32, Bake=33 };

struct Block { int x,y,head,tail; };
struct Link { int next,block; };

int gather(void *list) {
    if(formats[list_type].length(list)!=7) return -1;
    Buffer params(list,0,array_type), facts(list,1,array_type), current(list,2,vec_type),
           previous(list,3,vec_type), meshes(list,4,int_type),
           records(list,5,vec_type), individual(list,6,int_type);
    const int cap=current.len;
    if(params.len!=5 || cap<=0 || cap>max_people || previous.len!=cap ||
       facts.len!=cap*FactCount || meshes.len<0) return -1;
    const auto *v=read_index(&params.value,0);
    if(!v || !(v[0]>0 && v[0]<=cap && v[1]>=0 && v[1]<2147483648. &&
               v[2]>=v[0] && v[2]<=16777216)) return -1;
    const int n=int(v[0]), ids=int(v[2]);
    if(records.len<4*n || individual.len<n+2 || meshes.len>ids) return -1;
    Columns page{cap,read_index(&facts.value,0),nullptr};
    const auto *now=static_cast<const Vec *>(cards::vec_in(&current.value,0));
    const auto *old=static_cast<const Vec *>(cards::vec_in(&previous.value,0));
    const auto *figures=meshes.len ? cards::ints_in(&meshes.value,0) : nullptr;
    auto *rows=static_cast<Vec *>(cards::vec_out(&records.value,0));
    auto *solo=cards::ints_out(&individual.value,0);
    if(!page.facts || !now || !old || !rows || !solo || (meshes.len && !figures)) return -1;

    // Match Snapshot.build: blocks in first-seen order, residents in
    // register order within each 16x16 block. IDs are global, slots local.
    int buckets=4;
    while(buckets<n*2) buckets*=2;
    cards::Temp memory(buckets*sizeof(Block)+n*sizeof(Link)+(meshes.len ? ids : 0));
    if(!memory.data) return -1;
    auto *blocks=static_cast<Block *>(memory.data);
    auto *links=reinterpret_cast<Link *>(blocks+buckets);
    auto *has_figure=reinterpret_cast<unsigned char *>(links+n);
    if(meshes.len) {
        for(int i=0;i<ids;++i) has_figure[i]=0;
        for(int i=0;i<meshes.len;++i) {
            if(figures[i]<0 || figures[i]>=ids) return -1;
            has_figure[figures[i]]=1;
        }
    }
    for(int i=0;i<buckets;++i) blocks[i].head=-1;
    int used=0;
    for(int i=0;i<n;++i) {
        const double cx=page.field(CellX)[i], cy=page.field(CellY)[i];
        if(!(cx>=-16777216. && cx<=16777216. && cy>=-16777216. && cy<=16777216.)) return -1;
        const int x=int(cx)>>4, y=int(cy)>>4;
        int k=int((uint32_t(x)*73856093u ^ uint32_t(y)*19349663u)&unsigned(buckets-1));
        while(blocks[k].head>=0 && (blocks[k].x!=x || blocks[k].y!=y)) k=(k+1)&(buckets-1);
        auto &block=blocks[k];
        if(block.head<0) {
            links[used++].block=k;
            block={x,y,i,i};
        } else {
            links[block.tail].next=i;
            block.tail=i;
        }
        links[i].next=-1;
    }
    int count=0, singles=0, drinking=0;
    for(int b=0;b<used;++b) for(int i=blocks[links[b].block].head;i>=0;i=links[i].next) {
        const double who=page.field(Id)[i], age=page.field(Age)[i],
                     style=page.field(Style)[i], task=page.field(Task)[i];
        if(!(who>=0 && who<ids && age>=0 && age<128 && style>=0 && style<6 &&
             task>=0 && task<64)) return -1;
        const int id=int(who);
        const bool joined=page.field(Joined)[i]>=0;
        const bool moving=page.field(Walking)[i]!=0;
        const bool forced=joined || task==Sail || v[1]-page.field(Hit)[i]<6;
        const bool military=page.field(Unit)[i]!=0;
        const bool single=forced || (military && !page.ordinary_duty(i)) || page.field(Alert)[i]!=0 ||
                (meshes.len && has_figure[id]) || task==Meet || task==March || task==Withdraw || task==Train;
        if(single) solo[2+singles++]=i;
        const double x=page.field(CellX)[i], y=page.field(CellY)[i];
        if(!moving && (task==Drink || task==Fill) && x==v[3] && y==v[4]) drinking=1;
        if(page.field(Sheltered)[i]) continue;
        int flags=(int(age)<<6)|(int(style)<<13)|(single ? 2 : 0)|(forced ? 4 : 0);
        if(!moving && !joined && task!=Sail && task!=March && task!=Withdraw) {
            flags|=1;
            if(task==Bake) flags|=8;
            if(task==Grind) flags|=16;
        }
        const double uniform=military ? page.field(Army)[i]+1 : 0;
        const bool share=!military || (page.field(Gear)[i]==0 && uniform>=1 && uniform<=7);
        if(share && age>=18 && age<60 && page.field(Trade)[i]<0 && page.field(Cargo)[i]==0) {
            if(task==Idle || task==Roam) flags|=32;
            else if(task==Drink || task==Eat || task==Grain) {
                flags|=32;
                if(flags&1) flags|=int(task)<<16;
            }
            if(flags&32) flags|=int(uniform)<<21;
        }
        auto *r=rows+4*count++;
        r[0]=old[i]; r[1]=now[i];
        r[2]={float(page.field(FaceX)[i]),float(page.field(FaceY)[i]),float(id)};
        r[3]={float(x),float(y),float(flags)};
    }
    solo[0]=singles; solo[1]=drinking;
    records.commit(); individual.commit();
    return count;
}

} // namespace visible
