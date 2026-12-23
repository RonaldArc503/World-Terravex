#pragma once

namespace amber {
namespace motion {
constexpr int header = 14, sample = 7, horizon = 10;
// Values from settlement.gd. Only the cost of travelling to the job
// changes here. Work and rest at the destination still run on arrival.
constexpr int build = 5, rest = 8;
inline double mix(double a, double b, double w) { return a + (b - a) * w; }
inline double capped(double x) { return x < 1.0 ? x : 1.0; }
} // namespace motion

// One edge per resident. The initial sample has no spatial coordinates.
// Its three spare slots hold worker count, safe sample prefix and job.
inline void forecast(double *r) {
    using namespace motion;
    const float x = float(r[0]), z = float(r[1]);
    const float dx = float(r[2]) - x, dz = float(r[3]) - z;
    const double distance = __builtin_sqrt(double(dx*dx + dz*dz));
    double &interior = r[header+2];
    interior = 0;
    if (!(distance > 0)) return;
    double speed = r[4];
    if (r[5] != 0.0) speed *= 1.25;
    speed *= r[6];
    if (r[7] != 0.0) speed *= .78;
    const double dt = speed * .1 / distance;
    const double rate = r[8];
    const double hunger = rate * .00118 * (r[7] == 2 ? .65 : 1.);
    const double task = r[header+3];
    const double effort = rate * (task == build ? .00119 : .00084);
    double *prev = r + header;
    bool independent = true;
    for (int i = 0; i < horizon; ++i) {
        double *out = prev + sample;
        const double travel = prev[0] + dt;
        out[0] = travel;
        out[4] = capped(prev[4] + hunger);
        out[5] = capped(prev[5] + rate * .00148);
        const double energy = prev[6] - effort;
        out[6] = task == rest ? prev[6] : (energy > 0 ? energy : 0);
        if (travel >= 1.0) break;
        // Vector2.lerp uses real_t (float) even though the VM stores the
        // fraction in a double. Edited surface heights interpolate in double.
        const float px = x + dx * float(travel);
        const float pz = z + dz * float(travel);
        out[1] = px;
        out[3] = pz;
        const double u = px - (dx < 0 ? r[2] : r[0]);
        const double v = pz - (dz < 0 ? r[3] : r[1]);
        if (r[9] == 1 && u >= 0 && v >= 0 && u < 1 && v < 1) {
            out[2] = mix(mix(r[10],r[11],u),mix(r[12],r[13],u),v);
        } else if (r[9] == 2) {
            out[2] = float(r[10]) + (float(r[11]) - float(r[10])) * float(travel);
        } else {
            // A procedural bank needs the owner's height generator and cache.
            out[2] = __builtin_huge_val();
            independent = false;
        }
        if (independent) interior = (i+1) * sample;
        prev = out;
    }
}
} // namespace amber
