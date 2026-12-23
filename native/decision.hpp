#pragma once
#include <stdint.h>

namespace amber {
// One decision uses the state at that resident's turn, after earlier claims.
// Bit positions and input columns are shared with simulation/decisions.gd.
constexpr int order_fields = 24;
namespace decision {
enum Field {
    Cargo, Booked, Thirst, Appetite, Energy, Fish, Bread, FreeGrain,
    Voyage, FreeFruit, Specialty, MealCycle, Unit, Age, Residents, Home,
    Trips, PriorSeekers, SurveySlot, Unfinished, Rotation, Trade, Pantry, Grain
};
static_assert(Grain + 1 == order_fields);
enum Action : int64_t {
    Sow = 1LL << 0, Water = 1LL << 1, Deliver = 1LL << 2, Meet = 1LL << 3,
    Drink = 1LL << 4, EatFish = 1LL << 5, EatBread = 1LL << 6,
    EatGrain = 1LL << 7, EatFruit = 1LL << 8, Serve = 1LL << 9,
    Rest = 1LL << 10, Child = 1LL << 11, Seeker = 1LL << 12,
    Spread = 1LL << 13, Construction = 1LL << 14, FarmFirst = 1LL << 15,
    BuildFirst = 1LL << 16, StockFirst = 1LL << 17, CheckHousing = 1LL << 18,
    FarmHousing = 1LL << 19, StockHousing = 1LL << 20, PublicWorks = 1LL << 21,
    Mill = 1LL << 22, Specialist = 1LL << 23, Builder = 1LL << 24,
    Wood = 1LL << 25, Stone = 1LL << 26, Haul = 1LL << 27, Gather = 1LL << 28,
    Stroll = 1LL << 29, Teach = 1LL << 30
};

// Incoming fruit is deliberately queried lazily, after the first work attempts.
// Pack exclusive limits for three separate opportunities to claim a resource.
inline int64_t limit(double deficit, int cap, int shift) {
    if (!(deficit > 0)) return 0;
    return int64_t(deficit < cap ? deficit : cap) << shift;
}
} // namespace decision

inline int64_t orders(const double *v) {
    using namespace decision;
    // Settlement enum values for SEED, PAIL and FRUIT.
    if (v[Cargo] != 0) return v[Cargo] == 5 ? Sow : (v[Cargo] == 6 ? Water : Deliver);
    if (v[Booked] != 0) return Meet;

    int64_t plan = 0;
    if (v[Thirst] > .59) plan |= Drink;
    if (v[Appetite] > .53) {
        if (v[Fish] > 0) plan |= EatFish;
        if (v[Bread] > 0) plan |= EatBread;
        const bool fruit_day = v[Specialty] != 0 && v[MealCycle] == 0 && v[FreeFruit] > 0;
        if (!fruit_day && v[FreeGrain] > v[Voyage]) plan |= EatGrain;
        if (v[FreeFruit] > 0) plan |= EatFruit;
    }
    if (v[Unit] != 0) return plan | Serve;
    if (v[Energy] < .23) return plan | Rest;
    if (v[Age] < 18) {
        if (v[Residents] >= 16) plan |= Spread;
        return plan | Child;
    }

    const bool village = v[Residents] >= 12;
    const bool town = v[Residents] >= 24;
    if (town && v[Home] < 0 && v[Trips] == 0) {
        plan |= Seeker;
        // Slot -1 represents an uncrowded cell. In a crowd the slot
        // rotates between villages and allows zero or one survey.
        const double budget = v[SurveySlot] < 0 ? 4 : v[SurveySlot];
        if (v[PriorSeekers] >= budget) plan |= Spread;
    }
    const double rotation = v[Rotation]; // id modulo 6
    const double group = rotation >= 3 ? rotation - 3 : rotation;
    if (town && v[Unfinished] > 0 && (rotation == 0 || rotation == 2 || rotation == 4))
        plan |= Construction;
    if (village && group != 0)
        plan |= BuildFirst | (group == 1 ? FarmFirst : StockFirst);
    if (town) {
        plan |= CheckHousing;
        if (group == 0) plan |= FarmHousing;
        if (group == 1) plan |= StockHousing;
    }

    // Trade values follow simulation/trades.gd.
    const double trade = v[Trade];
    plan |= limit(4 - v[FreeFruit] - v[FreeGrain], 4, 32);
    if (v[Specialty] == 1 && (trade == 4 || v[Pantry] < 8))
        plan |= limit(12 - v[Pantry], 4, 35);
    plan |= limit(10 - v[Pantry] - v[Grain], 5, 38);
    if (v[Energy] >= .42 && v[Appetite] <= .43 && v[Thirst] <= .45) plan |= PublicWorks;
    if (v[Energy] >= .38 && v[Appetite] <= .48 && v[Thirst] <= .52) plan |= Mill;
    if (trade >= 0) {
        plan |= Specialist;
        if (v[Thirst] <= .48 && v[Appetite] <= .44) plan |= Teach;
        if (trade == 1) plan |= Builder;
        else if (trade == 2) plan |= Wood;
        else if (trade == 3) plan |= Stone;
        else if (trade == 4) plan |= Gather;
        else if (trade == 5) plan |= Haul;
    }
    if (village) plan |= Stroll;
    return plan;
}
} // namespace amber
