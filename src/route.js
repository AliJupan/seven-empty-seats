// The way someone went tonight, for the map in the morning.
//
// town.route: { points: [x, y, x, y, ...], marks: [{ kind, part, at, x, y }] }
// kind: took, bite, turned or delivered. at: how many points came before it.
import { ROUTE } from './config.js';
import { helps } from './jobs.js';

const MARKS = ['took', 'bite', 'turned', 'delivered'];
const place = ({ x, y }) => [Math.round(x), Math.round(y)];

export const createRoute = (player) => ({ points: place(player), marks: [] });

export function followRoute(town, events) {
  const { route, player } = town;
  if (!route) return;
  const [x, y] = route.points.slice(-2);
  const marks = events.filter((e) => MARKS.includes(e.type));
  const over = events.some((e) => e.type === 'night-over');
  if (marks.length || over || Math.hypot(player.x - x, player.y - y) >= ROUTE.every) route.points.push(...place(player));
  for (const { type, part } of marks) {
    // The same part, picked up again after putting it down, is no news.
    if (type === 'took' && route.marks.some((m) => m.kind === 'took' && m.part === part)) continue;
    const [mx, my] = place(player);
    route.marks.push({ kind: type, part: part ?? null, at: route.points.length / 2, x: mx, y: my });
  }
}

// Whoever comes to the gate can tell the others. For anyone else, only Ana
// heard on the radio where they went.
export function routeKnown(town) {
  const { report, route } = town;
  if (!route || !report || town.escape || route.points.length < 4) return false;
  return ['home', 'handed'].includes(report.outcome) || helps(town, 'ana');
}
