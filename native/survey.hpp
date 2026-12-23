#pragma once

// A depot's bounded breadth-first survey is independent of the worker.
// Keep all work positions in queue order. The caller scores each position
// against the current villager and checks live claims and yields.
namespace survey {
using cards::Buffer;
using sites::Cell;
int64_t choose(void *list) {
    if(!sites::has || cards::formats[cards::list_type].length(list)!=6) return -1;
    Buffer spec(list,0,cards::int_type), costs(list,1,cards::real_type),
           heights(list,2,cards::real_type), obstacles(list,3,sites::dict_type),
           sources(list,4,sites::dict_type), result(list,5,cards::int_type);
    const int n=costs.len;
    if(spec.len!=7 || n<1 || n>1048576 || heights.len!=n || obstacles.len<0 || sources.len<0) return -1;
    const auto *r=cards::ints_in(&spec.value,0);
    if(!r) return -1;
    for(int i=0;i<7;++i) if(r[i]<-1048576 || r[i]>1048576) return -1;
    const int w=r[2], h=r[3], budget=r[6], sx=r[4]-r[0], sy=r[5]-r[1];
    if(w<1 || h<1 || int64_t(w)*h!=n || budget<1 || budget>4000 ||
       sx<0 || sy<0 || sx>=w || sy>=h || result.len!=4+20*budget) return -1;
    const auto *z=cards::real_in(&heights.value,0);
    const auto *weights=cards::real_in(&costs.value,0);
    auto *out=cards::ints_out(&result.value,0);
    // The first vertex can add four neighbours. Every other vertex has
    // a visited parent. The whole queue can never exceed the map area.
    const int capacity=n<4*budget+1 ? n : 4*budget+1;
    cards::Temp scratch(capacity*sizeof(int)+n);
    if(!out || !z || !weights || !scratch.data) return -1;
    auto *queue=static_cast<int *>(scratch.data);
    auto *seen=reinterpret_cast<unsigned char *>(queue+capacity);
    for(int i=0;i<n;++i) seen[i]=0;
    int end=1, size=4;
    queue[0]=sy*w+sx;
    seen[queue[0]]=1;
    out[0]=out[2]=r[4];
    out[1]=out[3]=r[5];
    for(int i=0;i<end && i<budget;++i) {
        const int a=queue[i], x=a%w, y=a/w;
        const Cell p{x+r[0],y+r[1]};
        if(p.x<out[0]) out[0]=p.x;
        if(p.y<out[1]) out[1]=p.y;
        if(p.x>out[2]) out[2]=p.x;
        if(p.y>out[3]) out[3]=p.y;
        auto scan=[&](int b,Cell c) {
            if(seen[b]) return;
            sites::Key key(c);
            if(weights[b]>0.f && (!obstacles.len || !key.present(&obstacles.value))) {
                queue[end++]=b;
                seen[b]=1;
                return;
            }
            if(__builtin_fabs(double(z[b])-z[a])>1.1 || !key.present(&sources.value)) return;
            out[size++]=c.x; out[size++]=c.y;
            out[size++]=p.x; out[size++]=p.y;
            out[size++]=i+1;
        };
        if(x>0) scan(a-1,{p.x-1,p.y});
        if(x+1<w) scan(a+1,{p.x+1,p.y});
        if(y>0) scan(a-w,{p.x,p.y-1});
        if(y+1<h) scan(a+w,{p.x,p.y+1});
    }
    result.commit();
    return size;
}
} // namespace survey

