// The main menu: go on, start over, or read how to play. It lies over
// everything else, and the game stands still while it is open.
import { NIGHT, SURVIVORS } from './config.js';
import { button, make } from './elements.js';
import { alive } from './escape.js';

// Whether there is a game to go back to: someone has gone out in it.
export const underway = ({ night, phase }) => night > 1 || phase !== 'choose';

// Where that game stands, in one line
export function progress(town) {
  if (town.phase === 'over') return town.result === 'won' ? 'The bus got out' : 'The town won';
  const living = alive(town).length;
  const home = town.parts.filter((p) => p.where === 'home').length;
  return [
    (town.escape ? 'The last night' : `Night ${town.night} of ${NIGHT.count}`)
      + (town.phase === 'night' ? `, with ${SURVIVORS[town.player.survivor].name} out there` : ''),
    `${home} of ${town.parts.length} parts home`,
    living === Object.keys(SURVIVORS).length ? 'everyone alive' : `${living} alive`,
  ].join(' · ');
}

const RULES = [
  'Bring five parts home to the school in eight nights, then get everyone out on the bus.',
  'One person goes out each night and can carry one part. Be back at the gate before sunrise.',
  'Zombies hunt by sound. Sneak past them, or throw a bottle to send them somewhere else.',
  'After a bite you have three minutes to pass your part through the gate.',
  'Whoever turns stays in town as a tougher zombie, and keeps the part they carried.',
];
const CONTROLS = [
  ['W A S D', 'Move'], ['Mouse', 'Look'], ['Shift', 'Run, which is loud'], ['Space', 'Sneak, which is quiet'],
  ['Click', 'Shove, and break free'], ['R', 'Throw a bottle'], ['E', 'Open, search, pick up'], ['Q', 'Put the part down'],
  ['F', 'Flashlight on or off'], ['1', 'Bandage'], ['2', 'Throw a flare'], ['3', 'Fire Elena\'s gun'],
  ['4', 'Medicine'], ['5', 'Hold to set a trap'], ['M', 'Sound, no music, or off'], ['Esc', 'Pause'],
];

// actions: { resume(), restart(), hints() }
export function createMenu(root, actions) {
  let town = null;
  let page = null; // main, help, or null when closed

  const buttons = () => [...root.querySelectorAll('button')];

  function show(next) {
    page = next;
    root.replaceChildren(PAGES[page]());
    // One choice is lit at a time, by mouse or by keyboard.
    for (const one of buttons()) one.addEventListener('mouseenter', () => one.focus());
    root.scrollTop = 0;
    buttons()[0].focus();
  }

  const PAGES = {
    main() {
      root.classList.remove('reading');
      const panel = make('div', 'menu-page');
      const list = make('nav', 'menu-list');
      if (underway(town)) {
        const go = button(town.phase === 'over' ? 'See the ending' : 'Continue', actions.resume, 'menu-item');
        go.append(make('span', '', progress(town)));
        list.append(go);
      }
      list.append(newGame(), button('How to play', () => show('help'), 'menu-item'));
      panel.append(make('h1', '', 'Seven Empty Seats'), make('p', '', 'Eight people, eight nights, one old bus.'), list);
      return panel;
    },

    help() {
      const panel = make('div', 'menu-page wide');
      const rules = make('ul');
      for (const rule of RULES) rules.append(make('li', '', rule));
      const keys = make('dl');
      for (const [key, does] of CONTROLS) {
        const row = make('div');
        const name = make('dt');
        for (const one of key === 'W A S D' ? key.split(' ') : [key]) name.append(make('kbd', '', one));
        row.append(name, make('dd', '', does));
        keys.append(row);
      }
      const hints = button('Show the hints again', () => {
        actions.hints();
        hints.textContent = 'Hints are back on';
      }, 'quiet');
      root.classList.add('reading');
      panel.append(make('h2', '', 'How to play'), rules, keys, button('Back', () => show('main')), hints);
      return panel;
    },
  };

  // Asks once more if there is a game to lose.
  function newGame() {
    const element = button('New game', () => {
      if (underway(town) && town.phase !== 'over' && !element.dataset.sure) {
        element.dataset.sure = 'yes';
        element.append(make('span', '', 'Your current game will be lost. Choose again to start over'));
        return;
      }
      actions.restart();
    }, 'menu-item');
    return element;
  }

  // Arrow keys or W and S to choose. Enter works on its own.
  function press(code) {
    const list = buttons();
    const at = list.indexOf(document.activeElement);
    const step = { ArrowDown: 1, KeyS: 1, ArrowUp: -1, KeyW: -1 }[code];
    if (step) list[at < 0 ? 0 : (at + step + list.length) % list.length].focus();
    else if (code === 'Space' && at >= 0) list[at].click();
    else if (code === 'Escape' && page === 'help') show('main');
  }

  return {
    press,
    isOpen: () => page !== null,
    open(current) {
      town = current;
      document.body.classList.add('in-menu');
      show('main');
    },
    close() {
      page = null;
      root.replaceChildren();
      document.body.classList.remove('in-menu');
    },
  };
}
