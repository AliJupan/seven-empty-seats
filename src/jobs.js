// What people do for the group. Each job is gone for good with its person.

// Still alive, so the job gets done, also on their own trip.
export const helps = (town, id) => town.survivors[id].status === 'home';

// Alive and not out tonight, for jobs that need them at the school.
export const atSchool = (town, id) => helps(town, id) && !(town.phase === 'night' && town.player.survivor === id);
