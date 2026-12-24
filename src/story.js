// The words of the story: the ties between people, what the hidden objects
// say, and what became of everyone.
import { SURVIVORS } from './config.js';
import { TIES, close } from './bonds.js';
import { helps } from './jobs.js';

export const KEEPSAKES = {
  envelope: 'an envelope with Boris\'s name on it',
  file: 'Teo\'s case file',
  parcel: 'a parcel that was never delivered',
  tape: 'a tape from the police radio',
  scarf: 'a scarf that smells of home',
};

// On the choosing screen: before, and after
const TIE_TEXT = {
  envelope: ['Boris and Viktor don\'t speak, so fitting parts takes longer. Viktor left an envelope in his garage.', 'Boris and Viktor work on the bus together.'],
  file: ['Elena won\'t cover Teo at the gate: she arrested him twice. His file is at the police station.', 'Elena covers Teo at the gate.'],
  parcel: ['Dani is quieter as long as Mr. Petrov is alive to tell him. A parcel of his is still at the gas station.', 'Dani stays quiet, whatever happens to Mr. Petrov.'],
  tape: ['Ana keeps something from Elena. It is on a tape in the church.', 'Elena knows how her partner died. She rests a night less.'],
  scarf: ['Mira and Teo are siblings. If one is lost, the other can\'t go out the next night. Their mother\'s scarf is in the apartments.', 'Mira and Teo carry their mother\'s scarf. They will go on, whatever happens.'],
};

// How one person gets along with the others who are still alive
export function tieLines(town, person) {
  return Object.keys(TIES).filter((id) => TIES[id].includes(person) && TIES[id].every((who) => helps(town, who)))
    .filter((id) => id !== 'file' || town.bonds.file !== 'kept')
    .map((id) => ({ done: close(town, id), text: TIE_TEXT[id][close(town, id) ? 1 : 0] }));
}

const SCENES = {
  envelope: {
    title: 'The envelope',
    text: 'It is full of small bills, counted twice, with a list of dates. Viktor had been paying back what he owed, a little each month. Boris reads the list to the end. Then he goes out to the bus and holds the lamp.',
    late: 'It is full of small bills, counted twice, with a list of dates. The debt was almost paid. Nobody is left who needed to know.',
  },
  file: {
    title: 'The case file',
    text: 'On the last page is a letter to the judge. "He is fifteen and he steals food. Let him go." It is signed by Elena. Teo folds it up small and says nothing. That night she stands at the gate until he is back.',
    teo: 'Teo read it alone in the snow. She arrested him twice, and both times she wrote to the judge to let him go. He puts the file on the table in front of Elena. "You could have said."',
    choice: 'Elena knows what is on the last page: her own letter, asking the judge to let Teo go. He has never seen it.',
    late: 'On the last page Elena asks the judge to let the boy go. One of them will never know that the other did.',
  },
  parcel: {
    title: 'The parcel',
    text: 'It is addressed to Mr. Petrov, and it holds a schoolbook, eleven years late. "Sorry. I liked it too much. Dani." Mr. Petrov laughs until he has to sit down. "Then you did learn something."',
    late: 'It holds a schoolbook, eleven years late, and a note: "Sorry. I liked it too much. Dani." It won\'t be delivered now.',
  },
  tape: {
    title: 'The tape',
    text: 'Ana plays it at last. Elena\'s partner is out of breath. "Tell her it wasn\'t her fault. Tell her to get some sleep." Elena listens to it three times, and stays by the radio all the next day.',
    late: 'A man out of breath: "Tell her it wasn\'t her fault." Ana knew for weeks. There is nobody left to tell, or nobody left to forgive her.',
  },
  scarf: {
    title: 'The scarf',
    text: 'Mira promised their mother to keep Teo safe. Teo never knew. They cut the scarf in two, and each of them wears a half.',
    late: 'Mira promised their mother to keep Teo safe. The one who is left holds the scarf until morning.',
  },
  peace: {
    title: 'Boris and Viktor talk',
    text: 'Two nights in the same cold yard were enough. Boris hands Viktor a wrench without being asked. "You should have told me you were short." "You should have asked."',
  },
  late: {
    title: 'What Viktor carried',
    text: 'Boris puts the part down beside the bus and stands there for a long time. Then he picks up Viktor\'s tools. He is slower, but he has watched those hands for twenty years.',
  },
};

// { title, text, choice } for the morning
export function sceneText({ id, finder, late, choice }, town) {
  const { title, text, teo, choice: question, late: tooLate } = SCENES[id];
  if (late) return { title, text: tooLate };
  if (choice) return { title, text: question, choice: true };
  if (id === 'file' && town.bonds.file === 'kept') return { title, text: 'Elena puts it at the bottom of a drawer. Teo asks what it was. "Nothing," she says.' };
  return { title, text: id === 'file' && finder === 'teo' ? teo : text };
}

// A line about each life afterwards
const AFTER = {
  boris: 'opened a small shop by the sea. The cuts are too big and the prices too low.',
  dani: 'still delivers parcels. He has never lost another one.',
  teo: 'went back to school. He still notices every lock.',
  elena: 'never carried a gun again.',
  viktor: 'kept the bus running for eleven more years.',
  mira: 'works nights at a hospital. She says she is used to it.',
  petrov: 'wrote it all down, so that somebody would know.',
  ana: 'keeps a radio by the window, tuned to the old frequency.',
};

export const afterLines = (town) => Object.keys(AFTER).filter((id) => helps(town, id)).map((id) => `${SURVIVORS[id].name} ${AFTER[id]}`);

// Those whose story was uncovered sit together on the bus.
export function seatLines(town) {
  return Object.keys(TIES).filter((id) => close(town, id) && TIES[id].every((who) => helps(town, who)))
    .map((id) => TIES[id].map((who) => SURVIVORS[who].name).join(' and '));
}
