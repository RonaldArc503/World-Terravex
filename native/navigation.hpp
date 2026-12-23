#pragma once

// Prepare new grids only. Godot still owns A*, including its diagonal rules,
// heap ordering, and the mutable, directional paths returned to each caller.
namespace navigation {
using cards::Buffer;
using sites::Cell;
struct Rect { int32_t x,y,w,h; };
GDExtensionMethodBindPtr get_region, dirty, set_solid, set_weight;
void *grid_tag;

void init() {
    LocalName grid("AStarGrid2D"), region("get_region"), pending("is_dirty"),
              solid("set_point_solid"), weight("set_point_weight_scale");
    auto bind=api<GDExtensionInterfaceClassdbGetMethodBind>("classdb_get_method_bind");
    grid_tag=api<GDExtensionInterfaceClassdbGetClassTag>("classdb_get_class_tag")(&grid);
    get_region=bind(&grid,&region,410525958);
    dirty=bind(&grid,&pending,36873697);
    set_solid=bind(&grid,&solid,1765703753);
    set_weight=bind(&grid,&weight,2262553149LL);
}

struct Terrain {
    Rect area;
    const float *costs;
    void *obstacles;
    bool blocked(Cell c) const {
        return obstacles && sites::Key(c).present(obstacles);
    }

    // Region numbers follow the order of the first unlabelled cell in each
    // component. Existing labels, including those of historic roads, survive.
    int build(void *list,int first) const {
        Buffer labels(list,3,cards::int_type), sizes(list,4,cards::int_type);
        int w=area.w, n=w*area.h;
        if(labels.len!=n || sizes.len!=n || first<1) return -1;
        auto *ids=cards::ints_out(&labels.value,0), *out=cards::ints_out(&sizes.value,0);
        if(!ids || !out) return -1;
        for(int i=0;i<n;++i) {
            if(ids[i]<0) return -1;
            if(!ids[i] && costs[i]>0.f && !blocked({area.x+i%w,area.y+i/w})) ids[i]=-1;
        }
        int count=0;
        for(int i=0;i<n;++i) {
            if(ids[i]!=-1) continue;
            // Completed components need only one slot each. Their remaining
            // space is always large enough for the next four-way flood.
            auto *queue=out+count;
            int label=first+count, tail=0;
            auto visit=[&](int k) {
                if(ids[k]!=-1) return;
                ids[k]=label;
                queue[tail++]=k;
            };
            visit(i);
            for(int j=0;j<tail;++j) {
                int k=queue[j], x=k%w;
                if(x>0) visit(k-1);
                if(x+1<w) visit(k+1);
                if(k>=w) visit(k-w);
                if(k+w<n) visit(k+w);
            }
            out[count++]=tail;
        }
        labels.commit();
        sizes.commit();
        return count;
    }

    int prepare(void *list) const {
        auto *arg=cards::item(list,3);
        if(!arg || type_of(arg)!=GDEXTENSION_VARIANT_TYPE_OBJECT ||
           !grid_tag || !get_region || !dirty || !set_solid || !set_weight) return -1;
        auto grid=sites::object(sites::instance_id(arg));
        if(!grid || !sites::cast(grid,grid_tag)) return -1;
        Rect r{};
        GDExtensionBool pending=0;
        invoke(dirty,grid,nullptr,&pending);
        invoke(get_region,grid,nullptr,&r);
        if(pending || r.w<1 || r.h<1 || r.x<area.x || r.y<area.y ||
           int64_t(r.x)+r.w>area.x+area.w || int64_t(r.y)+r.h>area.y+area.h) return -1;
        for(int y=r.y;y<r.y+r.h;++y) {
            int i=(y-area.y)*area.w+r.x-area.x;
            for(int x=r.x;x<r.x+r.w;++x,++i) {
                const Cell cell{x,y};
                double cost=costs[i];
                if(cost<=0. || blocked(cell)) {
                    const GDExtensionBool solid=1;
                    const void *args[]{&cell,&solid};
                    invoke(set_solid,grid,args,nullptr);
                }
                // A blocked cell may reopen later without rebuilding the grid.
                if(cost>1.) {
                    const void *args[]{&cell,&cost};
                    invoke(set_weight,grid,args,nullptr);
                }
            }
        }
        return r.w*r.h;
    }
};

// [area, costs, obstacles, new AStarGrid2D] or
// [area + first free id, costs, obstacles, labels, component sizes].
int64_t choose(void *list) {
    int len=cards::formats[cards::list_type].length(list);
    if(!sites::has || (len!=4 && len!=5)) return -1;
    Buffer spec(list,0,cards::int_type), costs(list,1,cards::real_type),
           obstacles(list,2,sites::dict_type);
    if(spec.len!=len || costs.len<1 || costs.len>1048576 || obstacles.len<0) return -1;
    const auto *r=cards::ints_in(&spec.value,0);
    const auto *values=cards::real_in(&costs.value,0);
    if(!r || !values || r[2]<1 || r[3]<1 || int64_t(r[2])*r[3]!=costs.len) return -1;
    for(int i=0;i<len;++i) if(r[i]<-1048576 || r[i]>1048576) return -1;
    Terrain map{{r[0],r[1],r[2],r[3]},values,obstacles.len ? &obstacles.value : nullptr};
    return len==4 ? map.prepare(list) : map.build(list,r[4]);
}
} // namespace navigation
