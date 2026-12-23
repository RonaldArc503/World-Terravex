#pragma once

// Snapshot planner for the two large, non-coalition wings in skirmish.gd.
// Each worker reads the same grid and writes only its own fighter rows.
// Resolve morale, movement, contacts, casualties and RNG later in combat order.
namespace contingents {
using cards::Vec;
using cards::Buffer;
enum Header { Split, Time, Field, People, HeaderSize };
enum Fighter { Id, Status, Unit, Target, Reach, Width };
enum Result { Winner, Friends, Enemies, Inspiration, ResultSize };
constexpr int squire=4, block=256;

struct Cell { int x,z,wing,first,last,count; };
struct Grid {
    int *slots, *next, mask;
    Cell *cells;
    int size;

    int slot(int x,int z,int wing) const {
        int k=int((uint32_t(x)*73856093u ^ uint32_t(z)*19349663u ^ uint32_t(wing)*83492791u) & unsigned(mask));
        while(slots[k]>=0) {
            const Cell &c=cells[slots[k]];
            if(c.x==x && c.z==z && c.wing==wing) break;
            k=(k+1)&mask;
        }
        return k;
    }
    void add(int x,int z,int wing,int i) {
        const int k=slot(x,z,wing);
        if(slots[k]<0) {
            slots[k]=size;
            cells[size++]={x,z,wing,i,i,0};
        }
        Cell &c=cells[slots[k]];
        if(c.count++) next[c.last]=i;
        c.last=i;
        next[i]=-1;
    }
    // Preserve Dictionary insertion order inside cells and XZ scan order
    // across cells. Both affect ties and floating-point vector sums.
    template<class Visit>
    int scan(int x,int z,int wing,int r,bool ring,Visit visit) const {
        int count=0;
        for(int dz=-r;dz<=r;++dz) {
            const int stride=ring && dz!=-r && dz!=r ? 2*r : 1;
            for(int dx=-r;dx<=r;dx+=stride) {
                const int key=slots[slot(x+dx,z+dz,wing)];
                if(key<0) continue;
                const Cell &c=cells[key];
                count+=c.count;
                visit(c);
            }
        }
        return count;
    }
};

struct Plan {
    Grid grid;
    const int *spec, *rows;
    const Vec *positions;
    const unsigned char *members;
    int n, split_cell;
    Vec *push;
    int *orders;

    void decide(int i) const {
        const auto *p=rows+i*Width;
        auto *result=orders+i*ResultSize;
        result[Winner]=-1;
        result[Friends]=result[Enemies]=result[Inspiration]=0;
        push[i]={};
        if(p[Status]<0) return;
        const int wing=i>=spec[Split], enemy=1-wing;
        const int count=wing ? n-spec[Split] : spec[Split];
        const int period=count>=400 ? 6 : 2+count/100;
        const int64_t offset=int64_t(spec[Time])+i-(wing ? spec[Split] : 0);
        const Vec at=positions[i];
        const int x=int(__builtin_floorf(at.x*.5f)), z=int(__builtin_floorf(at.z*.5f));
        if(offset%10==0 && p[Status]>=2) {
            result[Friends]=grid.scan(x,z,wing,2,false,[&](const Cell &c){
                for(int j=c.first;j>=0;j=grid.next[j]) {
                    const int rank=rows[j*Width+Status];
                    if(rank<5) continue;
                    const Vec diff=at-positions[j];
                    if(diff.dot(diff)<49.f && (rank>5 || !result[Inspiration]))
                        result[Inspiration]=rank==5 ? 9 : 15;
                }
            });
            result[Enemies]=grid.scan(x,z,enemy,2,false,[](const Cell &){});
        }
        if(offset%period) return;
        Vec sum{};
        grid.scan(x,z,wing,1,false,[&](const Cell &c){
            for(int j=c.first;j>=0;j=grid.next[j]) {
                if(i==j) continue;
                const Vec diff=at-positions[j];
                const float sq=diff.dot(diff);
                if(sq>=1.12) continue;
                if(sq<.001) sum.x+=rows[j*Width+Id]>p[Id] ? 1.f : -1.f;
                else {
                    const float length=__builtin_sqrtf(sq);
                    sum=sum+Vec{diff.x/length,diff.y/length,diff.z/length};
                }
            }
        });
        push[i]=sum;
        if(!p[Reach]) return; // Rallying or still recovering from an attack.
        double cost=__builtin_inf();
        auto consider=[&](const Cell &c){
            for(int j=c.first;j>=0;j=grid.next[j]) {
                const auto *q=rows+j*Width;
                const Vec diff=at-positions[j];
                const double sq=diff.dot(diff);
                if(sq>(cost+1.18)*(cost+1.18)) continue;
                double d=__builtin_sqrt(sq);
                if(!q[Unit]) d+=.7;
                if(q[Id]==p[Target]) d-=.62;
                if(q[Unit]==squire) d-=.55;
                if(d<cost) { cost=d; result[Winner]=q[Id]; }
            }
        };
        if(grid.scan(x,z,enemy,1,false,consider)) return;
        if(p[Target]>=0 && p[Target]<spec[People] && members[p[Target]]==enemy+1) {
            result[Winner]=p[Target];
            return;
        }
        // Empty inner squares need not be rescanned as the search grows.
        for(int r=2;r<=p[Reach];++r) if(grid.scan(x,z,enemy,r,true,consider)) return;
        if(!spec[Field]) return;
        const Cell *nearest=nullptr;
        int64_t best=0;
        for(int k=enemy ? split_cell : 0;k<(enemy ? grid.size : split_cell);++k) {
            const Cell &c=grid.cells[k];
            const int64_t dx=x-c.x, dz=z-c.z;
            const int64_t sq=dx*dx+dz*dz;
            if(!nearest || sq<best) { nearest=&c; best=sq; }
        }
        if(nearest) consider(*nearest);
    }
};

void plan_chunk(void *ptr,uint32_t index) {
    const Plan &plan=*static_cast<Plan *>(ptr);
    const int first=int(index)*block;
    for(int i=first;i<first+block && i<plan.n;++i) plan.decide(i);
}

int64_t choose(void *list) {
    if(cards::formats[cards::list_type].length(list)!=4) return -1;
    Buffer data(list,0,cards::int_type), positions(list,1,cards::vec_type),
           pushes(list,2,cards::vec_type), orders(list,3,cards::int_type);
    const int n=positions.len;
    if(n<1 || n>65536 || data.len!=HeaderSize+n*Width || pushes.len!=n || orders.len!=n*ResultSize)
        return -1;
    const int *spec=cards::ints_in(&data.value,0);
    if(!spec || spec[Split]<0 || spec[Split]>n || spec[People]<n || spec[People]>2000000) return -1;
    int capacity=2;
    while(capacity<2*n) capacity*=2;
    cards::Temp indices(sizeof(int)*(capacity+n)), cells(sizeof(Cell)*n), roster(spec[People]);
    if(!indices.data || !cells.data || !roster.data) return -1;
    int *slots=static_cast<int *>(indices.data);
    auto *members=static_cast<unsigned char *>(roster.data);
    for(int k=0;k<capacity;++k) slots[k]=-1;
    for(int k=0;k<spec[People];++k) members[k]=0;
    Plan plan{{slots,slots+capacity,capacity-1,static_cast<Cell *>(cells.data),0},
              spec,spec+HeaderSize,static_cast<const Vec *>(cards::vec_in(&positions.value,0)),
              members,n,0,static_cast<Vec *>(cards::vec_out(&pushes.value,0)),cards::ints_out(&orders.value,0)};
    if(!plan.positions || !plan.push || !plan.orders) return -1;
    for(int i=0;i<n;++i) {
        const auto *p=plan.rows+i*Width;
        const Vec v=plan.positions[i];
        const int wing=i>=spec[Split];
        if(!(v.dot(v)<1.e12f) || p[Id]<0 || p[Id]>=spec[People] || members[p[Id]] ||
           (p[Reach]!=0 && p[Reach]!=2 && p[Reach]!=4)) return -1;
        members[p[Id]]=p[Status]>=2 ? wing+1 : 3;
        if(p[Status]>=2) plan.grid.add(int(__builtin_floorf(v.x*.5f)),int(__builtin_floorf(v.z*.5f)),wing,i);
        if(!wing) plan.split_cell=plan.grid.size;
    }
    const int blocks=(n+block-1)/block;
    int64_t group=-1;
    if(blocks>=3 && pool && wait_group)
        group=schedule(pool,plan_chunk,&plan,blocks,blocks<4 ? blocks : 4,true,&description);
    if(group>=0) {
        const void *args[]{&group};
        invoke(wait_group,pool,args,nullptr);
    } else for(int k=0;k<blocks;++k) plan_chunk(&plan,k);
    pushes.commit();
    orders.commit();
    return n;
}
} // namespace contingents
