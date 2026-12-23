#pragma once
#include <stdint.h>

namespace amber {
// Same task IDs as settlement.gd. This table is a snapshot of living order
// taken before family events. Work is applied in that order on the owner.
namespace tasks {
enum : int { Pick=1, Chop=2, Mine=3, Seed=11, Reap=15, Wood=17, Stone=18, Meet=22, Train=30 };
inline bool carrier(int task, int cargo) {
    return cargo || task==Pick || task==Chop || task==Mine || task==Seed ||
           task==Reap || task==Wood || task==Stone;
}
}

// Input [cells, recovery_slot, 0, 0, id, task + 64*cargo + 512*expecting, target, ...].
// Output in the same storage. Each pending event packs the living index
// and two flags. One linear count per destination replaces repeated hashes.
inline void census(double *v, int count, int cells, int recovery) {
    int events = 0, practice = 0, pending = 0;
    double *visits = v + 4 + 3 * count;
    for (int j=0; j<cells; ++j) visits[j]=0;
    for (int i=0; i<count; ++i) {
        const double *r = v + 4 + 3*i;
        const double id = r[0], type = r[1], target = r[2];
        if (!(id >= 0 && id < 2147483648. && type >= 0 && type < 1024)) return;
        const int task = int(type) & 63;
        const int flags = int(tasks::carrier(task, (int(type) >> 6) & 7)) |
                          (int(int(id) % 30 == recovery) << 1);
        if (flags) v[4+events++] = i*4 + flags;
        if (int(type) & 512) ++pending;
        if (task == tasks::Train) ++practice;
        if (target >= 0 && target < cells) visits[int(target)] += 1.;
    }
    v[1] = pending;
    v[2] = events;
    v[3] = practice;
    v[0] = -1;
}

// Reservations headed to the pantry (site -1) and each construction site.
// Inputs [sites, 0, task, cargo, destination, carried, reserved, ...].
// Delivery of a good already in hand takes precedence over gathering it.
inline void supplies(double *v, int count, int sites) {
    double *totals=v+2+count*5;
    for (int i=0; i<(sites+1)*3; ++i) totals[i]=0;
    for (int i=0; i<count; ++i) {
        const double *r=v+2+5*i;
        if (!(r[0]>=0 && r[0]<tasks::Meet && r[2]>=-1 && r[2]<sites)) continue;
        const int task=int(r[0]);
        const int incoming=task==tasks::Wood ? 2 : (task==tasks::Stone ? 3 : task);
        double *site=totals+3*(int(r[2])+1);
        for (int good=1; good<=3; ++good) {
            if (r[1]==good) site[good-1]+=r[3];
            else if (incoming==good) site[good-1]+=r[4];
        }
    }
    v[1]=-1;
}
} // namespace amber
