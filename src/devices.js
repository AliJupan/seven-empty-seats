// Things in town that do something: the church bell, the police alarm, the
// machines in the factory and the medicine cabinet.
//
// town.devices: { bell, alarm, machines, medicine }
// bell: null, or { wait, left, next } once someone has rung it tonight
// alarm: { state: armed, ringing or off, left, next }
// machines: { on, next }   medicine: doses left
import { DEVICES, SURVIVORS, TILE } from './config.js';
import { gapTo } from './map.js';
import { makeNoise } from './noise.js';

export const createDevices = () => ({
  bell: null,
  alarm: { state: 'armed', left: 0, next: 0 },
  machines: { on: true, next: 0 },
  medicine: DEVICES.medicine.doses,
});

// What E does at a device here: { id, time }, or null. No time means that
// this person can't do it.
export function deviceInReach(town, map) {
  const { player, devices } = town;
  const { radius } = SURVIVORS[player.survivor];
  const id = Object.keys(map.devices).find((key) => gapTo({ w: 1, h: 1, ...map.devices[key] }, player.x, player.y) < radius + DEVICES.reach);
  if (id === 'bell') return devices.bell ? null : { id, time: DEVICES.bell.time };
  if (id === 'alarm') return devices.alarm.state === 'ringing' ? { id, time: DEVICES.alarm.time } : null;
  if (id === 'machines') return devices.machines.on ? { id, time: player.survivor === 'viktor' ? DEVICES.machines.time : null } : null;
  if (id === 'medicine') return devices.medicine > 0 ? { id, time: player.survivor === 'mira' ? DEVICES.medicine.timeMira : DEVICES.medicine.time } : null;
  return null;
}

export function useDevice(town, events, id) {
  const { player, devices } = town;
  if (id === 'bell') {
    // Mr. Petrov ties the rope so that it rings once he is gone.
    const wait = player.survivor === 'petrov' ? DEVICES.bell.delay : 0;
    devices.bell = { wait, left: DEVICES.bell.lasts, next: 0 };
    if (wait) events.push({ type: 'bell-tied' });
  } else if (id === 'alarm') {
    devices.alarm.state = 'off';
    events.push({ type: 'alarm-off' });
  } else if (id === 'machines') {
    devices.machines.on = false;
    events.push({ type: 'machines-off' });
  } else {
    devices.medicine--;
    player.medicine++;
    events.push({ type: 'find', thing: 'medicine' });
  }
}

export function updateDevices(town, map, events, dt) {
  const { bell, alarm, machines } = town.devices;
  const sound = (id, range) => {
    const { x, y } = middle(map.devices[id]);
    makeNoise(town, events, x, y, range, id);
  };

  if (bell?.wait > 0) bell.wait -= dt;
  else if (bell?.left > 0) {
    bell.left -= dt;
    bell.next -= dt;
    if (bell.next <= 0) {
      bell.next += DEVICES.bell.every;
      sound('bell', DEVICES.bell.noise);
    }
  }

  // Whoever opens the station sets it off, except Elena, who knows the code.
  const door = town.doors.find((d) => d.id === 'police');
  if (alarm.state === 'armed' && door.state !== 'locked') {
    const code = town.player.survivor === 'elena' && !town.player.turned;
    Object.assign(alarm, { state: code ? 'off' : 'ringing', left: DEVICES.alarm.lasts, next: 0 });
    events.push({ type: code ? 'alarm-off' : 'alarm-on' });
  }
  if (alarm.state === 'ringing') {
    alarm.left -= dt;
    alarm.next -= dt;
    if (alarm.left <= 0) alarm.state = 'off';
    else if (alarm.next <= 0) {
      alarm.next += DEVICES.alarm.every;
      sound('alarm', DEVICES.alarm.noise);
    }
  }

  // Not worth simulating while nobody is near enough to notice.
  const factory = middle(map.places.find((p) => p.id === 'factory'));
  if (!machines.on || Math.hypot(town.player.x - factory.x, town.player.y - factory.y) > DEVICES.machines.near) return;
  machines.next -= dt;
  if (machines.next > 0) return;
  machines.next += DEVICES.machines.every;
  // A different one each time, so nothing in there stands still for long.
  const list = map.props.filter((p) => p.kind === 'machine');
  const one = list[Math.floor(town.time / DEVICES.machines.every) * 5 % list.length];
  const { x, y } = middle(one);
  makeNoise(town, events, x, y + (one.h * TILE) / 2 + 14, DEVICES.machines.noise, 'machine');
}

const middle = ({ x, y, w = 1, h = 1 }) => ({ x: (x + w / 2) * TILE, y: (y + h / 2) * TILE });

// Medicine slows what comes after a bite, once for each person.
export function takeMedicine(town, events) {
  const { player } = town;
  if (!player.bitten || player.turned || player.grab || player.medicine === 0 || player.medicated) return;
  player.medicine--;
  player.medicated = true;
  player.bitten.left += DEVICES.medicine.adds;
  events.push({ type: 'bandaged', time: DEVICES.medicine.adds });
}
